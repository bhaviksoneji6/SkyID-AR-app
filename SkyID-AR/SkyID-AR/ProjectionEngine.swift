import Foundation
import CoreLocation
import CoreMotion

enum ProjectionEngine {

    // MARK: - Geometry

    // Great-circle bearing from user to aircraft, degrees clockwise from true north (0–360).
    static func bearing(fromLat: Double, fromLon: Double, toLat: Double, toLon: Double) -> Double {
        let φ1 = fromLat * .pi / 180
        let φ2 = toLat   * .pi / 180
        let Δλ = (toLon - fromLon) * .pi / 180
        let x  = sin(Δλ) * cos(φ2)
        let y  = cos(φ1) * sin(φ2) - sin(φ1) * cos(φ2) * cos(Δλ)
        return (atan2(x, y) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
    }

    // Haversine distance in metres.
    static func distance(fromLat: Double, fromLon: Double, toLat: Double, toLon: Double) -> Double {
        let R  = 6_371_000.0
        let φ1 = fromLat * .pi / 180
        let φ2 = toLat   * .pi / 180
        let Δφ = (toLat  - fromLat) * .pi / 180
        let Δλ = (toLon  - fromLon) * .pi / 180
        let a  = sin(Δφ/2) * sin(Δφ/2) + cos(φ1) * cos(φ2) * sin(Δλ/2) * sin(Δλ/2)
        return R * 2 * atan2(sqrt(a), sqrt(1 - a))
    }

    // Camera elevation angle in degrees from the rotation matrix.
    // Back camera points in -Z device direction. Its world-frame Z component = -R.m33.
    static func cameraElevationDeg(from R: CMRotationMatrix) -> Double {
        asin(max(-1, min(1, -R.m33))) * 180 / .pi
    }

    // MARK: - Main projection

    // Returns a screen CGPoint for the given aircraft, or nil if outside the camera frustum.
    static func project(
        aircraft: Aircraft,
        userLocation: CLLocation,
        cameraAzimuthDeg: Double,    // CLLocationManager.trueHeading
        cameraElevationDeg: Double,  // from cameraElevationDeg(from:)
        hFOVDeg: Double,
        vFOVDeg: Double,
        screenSize: CGSize,
        now: Date
    ) -> CGPoint? {

        // Dead-reckoned position
        guard let (acLat, acLon) = aircraft.position(at: now) else { return nil }
        guard let altFeet = aircraft.altBaro?.feetValue else { return nil }

        let userLat  = userLocation.coordinate.latitude
        let userLon  = userLocation.coordinate.longitude
        let userAltM = userLocation.altitude          // CLLocation altitude in metres
        let acAltM   = altFeet * 0.3048

        // Bearing and distance to aircraft
        let acBearingDeg  = bearing(fromLat: userLat, fromLon: userLon, toLat: acLat, toLon: acLon)
        let horizDistM    = distance(fromLat: userLat, fromLon: userLon, toLat: acLat, toLon: acLon)
        let altDiffM      = acAltM - userAltM

        // Aircraft elevation angle in degrees
        let acElevationDeg = atan2(altDiffM, horizDistM) * 180 / .pi

        // Angles relative to camera centre
        var relAzimuthDeg  = acBearingDeg - cameraAzimuthDeg
        // Normalise to [-180, 180]
        relAzimuthDeg = (relAzimuthDeg + 180).truncatingRemainder(dividingBy: 360) - 180

        let relElevationDeg = acElevationDeg - cameraElevationDeg

        // Frustum check
        let hHalf = hFOVDeg / 2
        let vHalf = vFOVDeg / 2
        guard abs(relAzimuthDeg) < hHalf, abs(relElevationDeg) < vHalf else { return nil }

        // Perspective projection via tan() — accurate across the full FOV
        let xFrac = tan(relAzimuthDeg  * .pi / 180) / tan(hHalf * .pi / 180)
        let yFrac = tan(relElevationDeg * .pi / 180) / tan(vHalf * .pi / 180)

        let x = screenSize.width  / 2 + CGFloat(xFrac) * (screenSize.width  / 2)
        let y = screenSize.height / 2 - CGFloat(yFrac) * (screenSize.height / 2)

        return CGPoint(x: x, y: y)
    }
}
