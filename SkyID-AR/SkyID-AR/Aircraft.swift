import Foundation

// alt_baro arrives as either a number (feet) or the string "ground"
enum AltitudeBaro: Codable, Sendable {
    case feet(Double)
    case ground

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let f = try? c.decode(Double.self) { self = .feet(f); return }
        if let s = try? c.decode(String.self), s == "ground" { self = .ground; return }
        throw DecodingError.dataCorruptedError(in: c, debugDescription: "Expected number or 'ground'")
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .feet(let f): try c.encode(f)
        case .ground:      try c.encode("ground")
        }
    }

    var feetValue: Double? { if case .feet(let f) = self { return f } else { return nil } }
    var isGround: Bool    { if case .ground = self { return true } else { return false } }
}

struct Aircraft: Codable, Identifiable, Sendable {
    let hex: String
    let flight: String?
    let lat: Double?
    let lon: Double?
    let altBaro: AltitudeBaro?
    let gs: Double?      // ground speed, knots
    let track: Double?   // heading, degrees
    let baroRate: Int?   // ft/min
    let r: String?       // registration
    let t: String?       // ICAO type code, e.g. B738
    let desc: String?    // e.g. "BOEING 737-800"
    let ownOp: String?   // operator/airline
    let year: String?
    let category: String?

    // Set to Date() on each API refresh — used for dead reckoning
    var lastUpdateTime: Date = Date()

    var id: String { hex }

    var callsign: String { flight?.trimmingCharacters(in: .whitespaces) ?? "N/A" }

    enum CodingKeys: String, CodingKey {
        case hex, flight, lat, lon
        case altBaro  = "alt_baro"
        case gs, track
        case baroRate = "baro_rate"
        case r, t, desc, ownOp, year, category
        // lastUpdateTime excluded — set manually after decode
    }

    // Dead-reckoned position at a given instant.
    // Returns nil if the aircraft has no position or is on the ground.
    // Stops extrapolating after 30s to avoid wildly stale positions.
    func position(at now: Date) -> (lat: Double, lon: Double)? {
        guard let lat, let lon else { return nil }
        guard let altBaro, !altBaro.isGround else { return nil }
        guard let gs, let track else { return (lat, lon) }

        let elapsed = now.timeIntervalSince(lastUpdateTime)
        guard elapsed >= 0, elapsed < 30 else { return (lat, lon) }

        let speedMS   = gs * 0.514444          // knots → m/s
        let distM     = speedMS * elapsed
        let headRad   = track * .pi / 180
        let R         = 6_371_000.0
        let dLat      = (distM * cos(headRad)) / R * (180 / .pi)
        let dLon      = (distM * sin(headRad)) / (R * cos(lat * .pi / 180)) * (180 / .pi)

        return (lat + dLat, lon + dLon)
    }
}

struct AircraftResponse: Codable, Sendable {
    let ac: [Aircraft]
}
