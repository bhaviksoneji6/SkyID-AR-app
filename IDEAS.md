# SkyID AR App — Ideas & Decisions

## Concept
Native iOS AR app that overlays aircraft symbols on a live camera feed. Point your phone at the sky and see real-time ADS-B aircraft with type symbols, altitude coloring, and a tap-to-inspect info panel — the AR companion to skyid-aircraft-tracker.

## Tech Stack (Decided)
- **Camera**: `AVFoundation` (`AVCaptureSession`) — no ARKit needed for sky-pointing AR
- **Attitude**: `CoreMotion` (`CMMotionManager`) with `.xTrueNorthZVertical` reference frame — fused magnetometer + gyroscope, true north aligned
- **GPS**: `CoreLocation`
- **UI**: SwiftUI overlay on `UIViewRepresentable` camera view
- **Networking**: `URLSession` — same airplanes.live endpoint as web app, called directly (no CORS issue in native apps)

## Data Source
Same as web app: `https://api.airplanes.live/v2/point/{lat}/{lon}/150`
3s polling, no API key required.

## Core Projection Math
For each aircraft:
1. Compute great-circle **bearing** (azimuth) from user GPS to aircraft GPS
2. Compute **elevation angle**: `atan2(alt_m - user_alt_m, horizontal_dist_m)`
3. **Relative azimuth**: `bearing - deviceHeading` (normalized ±180°)
4. **Relative elevation**: `elevation - devicePitch`
5. FOV: always query `AVCaptureDevice.activeFormat.videoFieldOfView` (diagonal), derive H and V from screen aspect ratio — never hardcode
6. If within camera FOV, map to screen X/Y:
   - `screenX = screenWidth/2 + (relAzimuth / hFOV_half) * (screenWidth/2)`
   - `screenY = screenHeight/2 - (relElev / vFOV_half) * (screenHeight/2)`
7. No minimum elevation cutoff — let the frame be the natural filter

## Finalized Design Decisions (v1 MVP)

### Symbol Overlap
**Symbol always, label only on tap.** Aircraft symbols are always rendered at their projected screen position. The callsign label is only shown for the currently selected (tapped) aircraft. When two symbols overlap, tapping cycles through them.

### Orientation
**Portrait lock for v1.** Landscape orientation is the first planned v2 improvement once the projection engine is verified. Landscape requires swapping H/V FOV axes and recalculating on rotation.

### Ground Aircraft (alt_baro = "ground")
**Excluded in v1 MVP.** Aircraft on the ground (taxiing, stationary) are filtered out at the data layer before projection. Supporting ground aircraft is planned for a future version — it will be useful for viewing airport activity at close range.

### Edge Arrows (off-screen aircraft indicators)
**Skipped for v1.** Computing screen-perimeter intersection points adds complexity before the core projection engine is validated. Planned for v2 alongside landscape support.

### Magnetic Interference
Show a non-blocking in-app toast when `CMDeviceMotion.magneticField.accuracy` drops to `low` or `uncalibrated`: "Move phone in a figure-8 to calibrate compass." Does not block usage.

### No-Position Aircraft
Aircraft returned by airplanes.live with null lat/lon (mode-S only, no position fix) are filtered at the data layer before projection.

### Dead Reckoning
Required — same as the web app. CoreMotion fires at 60Hz but aircraft positions are 3s stale. At 500 knots, a plane moves ~770m per poll cycle. Speed (knots → m/s) × elapsed time → delta lat/lon, applied on every motion update.

### Personal Distribution
Free Apple ID: install via Xcode directly, re-sign every 7 days. Upgrade to Apple Developer Program ($99/yr) if sharing or want annual signing.

## Architecture

```
App
├── LocationManager          (ObservableObject)
│   ├── CLLocationManager    — GPS position
│   └── URLSession timer     — 3s poll → [Aircraft] array (dead reckoning applied)
│
├── MotionManager            (ObservableObject)
│   └── CMMotionManager      — deviceMotion at 60Hz, .xTrueNorthZVertical
│       └── CMAttitude       — roll, pitch, yaw (heading)
│
├── ProjectionEngine         (pure functions, no state)
│   ├── bearingTo(aircraft)  — Haversine great-circle bearing
│   ├── elevationTo(aircraft)— atan2(Δalt_m, horizontal_dist_m)
│   ├── isInFrame(aircraft)  — checks ±hFOV/2 and ±vFOV/2
│   └── screenPoint(aircraft)— returns CGPoint or nil
│
└── ContentView (SwiftUI)
    ├── CameraView           (UIViewRepresentable — AVCaptureSession)
    ├── AROverlayView        — ZStack, iterates in-frame aircraft, .position(x:y:)
    │   └── AircraftSymbolView — rotated symbol, tappable, label only when selected
    └── InfoSheet            — .sheet(item:), live-updating from aircraft array
        └── AsyncImage       — Planespotters photo
```

## Reusable from Web App
- Aircraft type classification logic (translate `getAircraftType()` to Swift)
- 8 aircraft type categories: jet, bizjet, turboprop, light, helicopter, military, glider, unknown
- Altitude HSL color: hue 0°→270° maps 500ft→40,000ft; ≤500ft = gray
- InfoPanel fields: callsign, operator, altitude, speed, heading, vertical rate, description, registration, type code, year, ICAO hex
- "Track on FlightAware": `https://www.flightaware.com/live/flight/{callsign}`
- Aircraft photo: `https://api.planespotters.net/pub/photos/hex/{icao24}`

## Build Phases
1. **Phase 1** — Camera feed + sensor readout (verify heading/pitch values are correct)
2. **Phase 2** — Data layer: Aircraft model, 3s polling, dead reckoning, type classification
3. **Phase 3** — Projection engine: Haversine bearing, elevation angle, screen mapping
4. **Phase 4** — SwiftUI overlay: symbol placement, altitude color, tap selection, label
5. **Phase 5** — Info panel: sheet with all fields, AsyncImage, FlightAware link

## v2 Improvements (Immediate After v1)
- Landscape orientation support (swap H/V FOV on rotation)
- Edge arrows for off-screen aircraft
- Ground aircraft support (taxiing, stationary at airports)

## Future Feature Ideas
- Emergency squawk alerts (7700 / 7600 / 7500 highlighted)
- Type filter chips (jets only, helicopters only, etc.)
- Distance label (nautical miles below each symbol)
- Altitude color legend HUD bar
- Haptic feedback on symbol tap
- Route data (origin/destination) — needs paid data source, same constraint as web app

## Why Native iOS (Not PWA)
- `DeviceOrientationEvent.alpha` on iOS Safari is relative to page load, not magnetic north — symbols drift
- WebXR `immersive-ar` has incomplete iOS Safari support
- `CoreMotion` provides sensor-fused attitude at up to 100Hz — the web has no equivalent
- Web AR ruled out for the same reason WebAudio failed on iPhone for the timegrapher project
