import SwiftUI
import CoreLocation

struct AROverlayView: View {
    let aircraft: [Aircraft]
    let userLocation: CLLocation
    let cameraAzimuthDeg: Double
    let cameraElevationDeg: Double
    let hFOVDeg: Double
    let vFOVDeg: Double
    @Binding var selectedIcao: String?

    var body: some View {
        GeometryReader { geo in
            let size    = geo.size
            let now     = Date()
            let userLat = userLocation.coordinate.latitude
            let userLon = userLocation.coordinate.longitude

            ZStack {
                ForEach(aircraft) { ac in
                    if let pt = ProjectionEngine.project(
                        aircraft: ac,
                        userLocation: userLocation,
                        cameraAzimuthDeg: cameraAzimuthDeg,
                        cameraElevationDeg: cameraElevationDeg,
                        hFOVDeg: hFOVDeg,
                        vFOVDeg: vFOVDeg,
                        screenSize: size,
                        now: now
                    ), let acLat = ac.lat, let acLon = ac.lon {
                        let distNm = ProjectionEngine.distance(
                            fromLat: userLat, fromLon: userLon,
                            toLat: acLat,     toLon: acLon
                        ) / 1852.0

                        AircraftSymbolView(
                            aircraft: ac,
                            cameraAzimuthDeg: cameraAzimuthDeg,
                            distanceNm: distNm,
                            isSelected: selectedIcao == ac.hex
                        ) {
                            selectedIcao = (selectedIcao == ac.hex) ? nil : ac.hex
                        }
                        .position(pt)
                    }
                }
            }
        }
    }
}
