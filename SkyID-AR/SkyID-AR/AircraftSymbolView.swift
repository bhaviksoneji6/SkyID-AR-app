import SwiftUI

// MARK: - Shapes (all drawn nose-up: forward direction points toward top at 0° rotation)

/// Swept-wing jet — jet, bizjet
struct JetSymbol: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        // Fuselage
        p.addRoundedRect(in: CGRect(x: w*0.42, y: 0,      width: w*0.16, height: h*0.82),
                         cornerSize: CGSize(width: w*0.08, height: h*0.08))
        // Swept main wings
        var wing = Path()
        wing.move(to: CGPoint(x: w*0.50, y: h*0.28))
        wing.addLine(to: CGPoint(x: w,    y: h*0.60))
        wing.addLine(to: CGPoint(x: w*0.50, y: h*0.56))
        wing.addLine(to: CGPoint(x: 0,    y: h*0.60))
        wing.closeSubpath()
        p.addPath(wing)
        // Tail fins
        var tail = Path()
        tail.move(to: CGPoint(x: w*0.50, y: h*0.70))
        tail.addLine(to: CGPoint(x: w*0.74, y: h*0.92))
        tail.addLine(to: CGPoint(x: w*0.50, y: h*0.84))
        tail.addLine(to: CGPoint(x: w*0.26, y: h*0.92))
        tail.closeSubpath()
        p.addPath(tail)
        return p
    }
}

/// Straight-wing aircraft — turboprop, light GA
struct StraightWingSymbol: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        // Fuselage
        p.addRoundedRect(in: CGRect(x: w*0.42, y: 0,      width: w*0.16, height: h*0.85),
                         cornerSize: CGSize(width: w*0.08, height: h*0.08))
        // Straight main wings (full width, rectangular)
        p.addRoundedRect(in: CGRect(x: 0,      y: h*0.36, width: w,      height: h*0.14),
                         cornerSize: CGSize(width: w*0.06, height: h*0.04))
        // Tail horizontal stabiliser (narrower)
        p.addRoundedRect(in: CGRect(x: w*0.26, y: h*0.78, width: w*0.48, height: h*0.10),
                         cornerSize: CGSize(width: w*0.05, height: h*0.04))
        return p
    }
}

/// Delta / arrowhead — military
struct MilitarySymbol: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: w*0.50, y: 0))
        p.addLine(to: CGPoint(x: w,    y: h))
        p.addLine(to: CGPoint(x: w*0.50, y: h*0.68))
        p.addLine(to: CGPoint(x: 0,    y: h))
        p.closeSubpath()
        return p
    }
}

/// Long-span sailplane — glider
struct GliderSymbol: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        // Very long thin wings
        p.addRoundedRect(in: CGRect(x: 0,      y: h*0.42, width: w,      height: h*0.10),
                         cornerSize: CGSize(width: w*0.05, height: h*0.03))
        // Slender fuselage
        p.addRoundedRect(in: CGRect(x: w*0.45, y: h*0.08, width: w*0.10, height: h*0.78),
                         cornerSize: CGSize(width: w*0.05, height: h*0.05))
        return p
    }
}

/// Rotor cross — helicopter
struct HelicopterSymbol: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        // Main rotor bar (full width, thin)
        p.addRoundedRect(in: CGRect(x: 0,      y: h*0.20, width: w,      height: h*0.12),
                         cornerSize: CGSize(width: w*0.05, height: h*0.04))
        // Rotor hub + body (ellipse)
        p.addEllipse(in: CGRect(x: w*0.34, y: h*0.14, width: w*0.32, height: h*0.36))
        // Tail boom
        p.addRoundedRect(in: CGRect(x: w*0.44, y: h*0.48, width: w*0.12, height: h*0.38),
                         cornerSize: CGSize(width: w*0.06, height: h*0.04))
        // Tail rotor (small horizontal bar at bottom)
        p.addRoundedRect(in: CGRect(x: w*0.28, y: h*0.80, width: w*0.44, height: h*0.08),
                         cornerSize: CGSize(width: w*0.05, height: h*0.03))
        return p
    }
}

/// Small diamond — unknown / unclassified
struct DiamondSymbol: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Symbol view

struct AircraftSymbolView: View {
    let aircraft: Aircraft
    let cameraAzimuthDeg: Double   // includes heading calibration offset
    let distanceNm: Double
    let isSelected: Bool
    let onTap: () -> Void

    private var type: AircraftType {
        getAircraftType(category: aircraft.category, typeCode: aircraft.t, description: aircraft.desc)
    }

    // Altitude HSL gradient matching the web app:
    // ≤500ft → gray, 500–40000ft → hue 0°(red) → 270°(violet) at 90% saturation/brightness
    private var altColor: Color {
        guard let alt = aircraft.altBaro?.feetValue else { return Color(white: 0.42) }
        if alt <= 500 { return Color(white: 0.42) }
        let fraction = min((alt - 500) / (40_000 - 500), 1.0)
        return Color(hue: fraction * 270 / 360, saturation: 0.9, brightness: 0.9)
    }

    // Symbol is drawn nose-up at 0°; rotate by heading relative to camera azimuth
    private var rotationDeg: Double {
        guard let track = aircraft.track else { return 0 }
        return track - cameraAzimuthDeg
    }

    var body: some View {
        VStack(spacing: 3) {
            symbolShape
                .rotationEffect(.degrees(type == .unknown ? 0 : rotationDeg))

            if isSelected {
                Text(aircraft.callsign)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Color.black.opacity(0.75))
                    .cornerRadius(3)
            }
        }
        // Generous tap target even for small symbols
        .contentShape(Rectangle().size(CGSize(width: 44, height: 44)))
        .onTapGesture(perform: onTap)
    }

    // Distance-bucketed symbol size — unknown always 12px
    private var symbolSize: CGFloat {
        if type == .unknown { return 12 }
        switch distanceNm {
        case ..<10: return 40   // potentially visible with naked eye
        case ..<30: return 28   // terminal area / approach traffic
        case ..<80: return 20   // en route regional traffic
        default:    return 13   // distant cruise — horizon reference
        }
    }

    @ViewBuilder
    private var symbolShape: some View {
        let size    = symbolSize
        let outline = Color.black.opacity(0.45)

        switch type {
        case .jet, .bizjet:
            JetSymbol()
                .fill(altColor)
                .overlay(JetSymbol().stroke(outline, lineWidth: 0.6))
                .frame(width: size, height: size)

        case .turboprop, .light:
            StraightWingSymbol()
                .fill(altColor)
                .overlay(StraightWingSymbol().stroke(outline, lineWidth: 0.6))
                .frame(width: size, height: size)

        case .military:
            MilitarySymbol()
                .fill(altColor)
                .overlay(MilitarySymbol().stroke(outline, lineWidth: 0.6))
                .frame(width: size, height: size)

        case .glider:
            GliderSymbol()
                .fill(altColor)
                .overlay(GliderSymbol().stroke(outline, lineWidth: 0.6))
                .frame(width: size, height: size)

        case .helicopter:
            HelicopterSymbol()
                .fill(altColor)
                .overlay(HelicopterSymbol().stroke(outline, lineWidth: 0.6))
                .frame(width: size, height: size)

        case .unknown:
            DiamondSymbol()
                .fill(altColor)
                .frame(width: size, height: size)
        }
    }
}
