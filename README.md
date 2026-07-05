# SkyID AR

Point your iPhone at the sky and see what's flying above you — in real time.

SkyID AR is a native iOS augmented reality aircraft tracker that overlays live ADS-B flight data directly onto your camera feed. It is a companion to the [SkyID web app](https://skyid-aircraft-tracker.vercel.app).

## What it does

- Live camera feed with aircraft symbols projected at accurate screen positions
- Real-time ADS-B data from [airplanes.live](https://airplanes.live) — refreshes every 3 seconds, up to 150 nm radius
- Aircraft classified by type: jet, turboprop, light GA, helicopter, military, glider
- Altitude colour coding matching the web app: red (low) → violet (high cruise)
- Symbol size proportional to distance — larger when close, smaller when distant
- Dead reckoning between polls so symbols don't jump
- Tap any symbol to open an info panel with operator, altitude, speed, heading, vertical rate, registration, and a planespotter photo
- "Track on FlightAware" opens inside the app via an in-app browser
- Manual heading calibration (± offset buttons) to correct for local magnetic interference
- Portrait orientation, personal use only

## How it works

| Concern | Technology |
|---|---|
| Camera feed | AVFoundation — `AVCaptureSession` + `AVCaptureVideoPreviewLayer` |
| Device heading | CoreLocation — `CLLocationManager.startUpdatingHeading()` |
| Tilt / elevation | CoreMotion — `CMDeviceMotion` with `.xArbitraryZVertical`, rotation matrix `m33` |
| AR projection | Custom perspective projection via `tan()` from derived H/V FOV |
| Flight data | airplanes.live REST API (`/v2/point/{lat}/{lon}/150`) |
| Aircraft photos | Planespotters API |
| In-app browser | `SFSafariViewController` |

## Requirements

- iPhone with iOS 16 or later
- Xcode 15 or later (for building)
- Apple Developer account (free is fine — re-sign every 7 days)

## Running on your device

1. Clone the repo and open `SkyID-AR/SkyID-AR.xcodeproj` in Xcode.
2. Select your iPhone as the run destination.
3. Set your Apple ID under **Signing & Capabilities → Team**.
4. Hit **⌘R**. Trust the developer certificate on your phone under **Settings → VPN & Device Management**.
5. Keep **Developer Mode** enabled on your iPhone.

> Re-run from Xcode every 7 days (free account) to refresh the signing certificate. App data is preserved across reinstalls.

## Project structure

```
SkyID-AR/SkyID-AR/
├── SkyID_ARApp.swift        — App entry point
├── ContentView.swift        — Root view, HUD, heading calibration
├── CameraController.swift   — AVCaptureSession setup, H/V FOV derivation
├── CameraView.swift         — UIViewRepresentable camera preview
├── MotionManager.swift      — CMDeviceMotion, camera elevation from rotation matrix
├── LocationManager.swift    — GPS + true heading
├── AircraftService.swift    — 3s polling, ADS-B fetch, dead reckoning filter
├── Aircraft.swift           — Data model (ADS-B fields, dead reckoning, altitude enum)
├── AircraftType.swift       — Type classification (jet / heli / military / etc.)
├── ProjectionEngine.swift   — Haversine bearing+distance, perspective projection
├── AROverlayView.swift      — SwiftUI ZStack overlay, symbol placement
├── AircraftSymbolView.swift — 6 distinct aircraft shape types, altitude colour
└── InfoSheet.swift          — Tap-to-inspect panel, photo, FlightAware in-app link
```

## Author

Bhavik Soneji
