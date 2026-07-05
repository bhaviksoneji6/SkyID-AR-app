import Foundation
import Combine
import CoreLocation

@MainActor
class AircraftService: ObservableObject {
    @Published var aircraft: [Aircraft] = []
    @Published var lastFetchError: String?

    private var timer: Timer?
    private weak var locationManager: LocationManager?

    private let urlSession: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 8
        return URLSession(configuration: config)
    }()

    func start(locationManager: LocationManager) {
        self.locationManager = locationManager
        Task { await fetch() }
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { await self.fetch() }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func fetch() async {
        guard let loc = locationManager?.location else { return }
        let lat = loc.coordinate.latitude
        let lon = loc.coordinate.longitude
        guard let url = URL(string: "https://api.airplanes.live/v2/point/\(lat)/\(lon)/150") else { return }

        do {
            let (data, _) = try await urlSession.data(from: url)
            // Decode on main actor — consistent with @MainActor isolation.
            // Decoding 100–200 aircraft records takes <5ms, safe on main thread.
            let decoded = try JSONDecoder().decode(AircraftResponse.self, from: data)
            let valid = decoded.ac.filter { $0.lat != nil && $0.lon != nil && $0.altBaro?.isGround != true }
            aircraft = valid
            lastFetchError = nil
        } catch {
            if (error as NSError).code != NSURLErrorCancelled {
                lastFetchError = error.localizedDescription
            }
        }
    }
}
