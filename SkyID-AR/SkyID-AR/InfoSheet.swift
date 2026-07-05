import SwiftUI
import SafariServices

// MARK: - Planespotters photo fetch

private struct PlanespottersResponse: Decodable {
    let photos: [Photo]
    struct Photo: Decodable {
        struct Thumbnail: Decodable { let src: String }
        let thumbnailLarge: Thumbnail?
        let thumbnail: Thumbnail?
        enum CodingKeys: String, CodingKey {
            case thumbnailLarge = "thumbnail_large"
            case thumbnail
        }
    }
}

// MARK: - InfoSheet

struct InfoSheet: View {
    let icao: String
    let aircraft: [Aircraft]   // live array — derives current data on every 3s poll

    @State private var photoURL: URL?
    @State private var flightAwareURL: URL?
    @Environment(\.dismiss) private var dismiss

    // Always derived from the live array — same selectedIcao pattern as the web app
    private var ac: Aircraft? {
        aircraft.first { $0.hex == icao }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    photoSection
                    if let ac {
                        infoContent(ac)
                    } else {
                        Text("Aircraft has left range.")
                            .foregroundColor(.secondary)
                            .padding()
                    }
                }
            }
            .navigationTitle(ac?.callsign ?? icao.uppercased())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .sheet(item: $flightAwareURL) { url in
            SafariView(url: url)
                .ignoresSafeArea()
        }
        .task(id: icao) { await fetchPhoto() }
    }

    // MARK: Photo

    @ViewBuilder
    private var photoSection: some View {
        if let url = photoURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let img):
                    img.resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 200)
                        .clipped()
                case .failure:
                    EmptyView()
                case .empty:
                    Rectangle()
                        .fill(Color.secondary.opacity(0.15))
                        .frame(height: 200)
                        .overlay(ProgressView())
                @unknown default:
                    EmptyView()
                }
            }
        }
    }

    // MARK: Info content

    @ViewBuilder
    private func infoContent(_ ac: Aircraft) -> some View {
        VStack(alignment: .leading, spacing: 20) {

            // Operator + description header
            VStack(alignment: .leading, spacing: 4) {
                if let op = ac.ownOp, !op.isEmpty {
                    Text(op)
                        .font(.headline)
                }
                if let desc = ac.desc, !desc.isEmpty {
                    Text(desc)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }

            Divider()

            // Live flight data
            sectionHeader("LIVE DATA")
            VStack(spacing: 8) {
                row("Altitude",      altitudeText(ac))
                row("Speed",         speedText(ac))
                row("Heading",       headingText(ac))
                row("Vertical rate", verticalRateText(ac))
            }

            Divider()

            // Aircraft identity
            sectionHeader("AIRCRAFT")
            VStack(spacing: 8) {
                if let reg = ac.r, !reg.isEmpty {
                    HStack {
                        Text("Registration")
                            .foregroundColor(.secondary)
                            .font(.subheadline)
                        Spacer()
                        Text(reg)
                            .font(.system(.subheadline, design: .monospaced))
                            .foregroundColor(.yellow)
                    }
                }
                if let t = ac.t, !t.isEmpty  { row("Type code", t) }
                if let yr = ac.year, !yr.isEmpty { row("Year built", yr) }
                row("ICAO hex", ac.hex.uppercased())
            }

            // FlightAware link — only when callsign is real
            if ac.callsign != "N/A", !ac.callsign.isEmpty,
               let url = URL(string: "https://www.flightaware.com/live/flight/\(ac.callsign)") {
                Divider()
                Button {
                    flightAwareURL = url
                } label: {
                    HStack {
                        Spacer()
                        Text("Track on FlightAware")
                            .fontWeight(.semibold)
                        Image(systemName: "safari")
                        Spacer()
                    }
                    .padding(.vertical, 14)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
            }
        }
        .padding()
    }

    // MARK: Helpers

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundColor(.secondary)
            .textCase(.uppercase)
            .tracking(1)
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
                .font(.subheadline)
            Spacer()
            Text(value)
                .font(.subheadline)
                .multilineTextAlignment(.trailing)
        }
    }

    private func altitudeText(_ ac: Aircraft) -> String {
        guard let alt = ac.altBaro?.feetValue else { return "—" }
        return String(format: "%.0f ft", alt)
    }

    private func speedText(_ ac: Aircraft) -> String {
        guard let gs = ac.gs else { return "—" }
        return String(format: "%.0f kts", gs)
    }

    private func headingText(_ ac: Aircraft) -> String {
        guard let track = ac.track else { return "—" }
        let dirs = ["N","NNE","NE","ENE","E","ESE","SE","SSE",
                    "S","SSW","SW","WSW","W","WNW","NW","NNW"]
        let dir = dirs[Int((track + 11.25) / 22.5) % 16]
        return String(format: "%.0f° %@", track, dir)
    }

    private func verticalRateText(_ ac: Aircraft) -> String {
        guard let rate = ac.baroRate else { return "—" }
        if abs(rate) < 100 { return "→ Level" }
        let arrow = rate > 0 ? "▲" : "▼"
        return String(format: "%@ %d ft/min", arrow, abs(rate))
    }

    // MARK: Photo fetch

    private func fetchPhoto() async {
        guard let url = URL(string: "https://api.planespotters.net/pub/photos/hex/\(icao)") else { return }
        guard let (data, _) = try? await URLSession.shared.data(from: url) else { return }
        guard let response = try? JSONDecoder().decode(PlanespottersResponse.self, from: data),
              let photo = response.photos.first else { return }
        let src = photo.thumbnailLarge?.src ?? photo.thumbnail?.src
        guard let src, let imgURL = URL(string: src) else { return }
        photoURL = imgURL
    }
}

// MARK: - In-app browser

extension URL: @retroactive Identifiable {
    public var id: String { absoluteString }
}

struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
