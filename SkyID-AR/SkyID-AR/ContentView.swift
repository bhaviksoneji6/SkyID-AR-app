//
//  ContentView.swift
//  SkyID-AR
//
//  Created by Bhavik Soneji on 6/28/26.
//

import SwiftUI
import CoreLocation

struct ContentView: View {
    @StateObject private var camera   = CameraController()
    @StateObject private var motion   = MotionManager()
    @StateObject private var location = LocationManager()
    @StateObject private var service  = AircraftService()

    @State private var selectedIcao: String?
    // Heading calibration: adjust if symbols appear consistently left/right of actual aircraft
    @State private var headingOffset: Double = 24

    private var sheetIsPresented: Binding<Bool> {
        Binding(
            get: { selectedIcao != nil },
            set: { if !$0 { selectedIcao = nil } }
        )
    }

    // Camera azimuth with manual calibration applied
    private var calibratedAzimuth: Double {
        location.trueHeading + headingOffset
    }

    var body: some View {
        ZStack {
            // Layer 1: camera feed
            CameraView(session: camera.session)
                .ignoresSafeArea()

            // Layer 2: AR overlay
            if let loc = location.location, camera.hFOV > 0 {
                AROverlayView(
                    aircraft: service.aircraft,
                    userLocation: loc,
                    cameraAzimuthDeg: calibratedAzimuth,
                    cameraElevationDeg: motion.cameraElevationDeg,
                    hFOVDeg: camera.hFOV,
                    vFOVDeg: camera.vFOV,
                    selectedIcao: $selectedIcao
                )
                .ignoresSafeArea()
            }

            // Layer 3: HUD
            hud
        }
        .sheet(isPresented: sheetIsPresented) {
            if let icao = selectedIcao {
                InfoSheet(icao: icao, aircraft: service.aircraft)
            }
        }
        .onAppear {
            camera.setup()
            motion.start()
            location.requestPermission()
            service.start(locationManager: location)
        }
        .onDisappear {
            motion.stop()
            location.stop()
            service.stop()
        }
    }

    // MARK: - HUD

    private var hud: some View {
        VStack {
            HStack(alignment: .top) {
                Spacer()

                VStack(alignment: .trailing, spacing: 6) {
                    // Aircraft count
                    Text("\(service.aircraft.count) aircraft")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundColor(.white)

                    // Compass accuracy warning
                    if location.headingAccuracy < 0 || location.headingAccuracy > 20 {
                        Text("Compass uncalibrated")
                            .font(.system(size: 11))
                            .foregroundColor(.yellow)
                    }

                    // Heading calibration nudge buttons
                    HStack(spacing: 0) {
                        Button {
                            headingOffset -= 3
                        } label: {
                            Text("◄")
                                .frame(width: 32, height: 28)
                                .foregroundColor(.white)
                        }

                        Text(headingOffset == 0 ? "CAL" : String(format: "%+.0f°", headingOffset))
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundColor(headingOffset == 0 ? .gray : .yellow)
                            .frame(width: 38, height: 28)
                            .onTapGesture { headingOffset = 0 }  // tap centre to reset

                        Button {
                            headingOffset += 3
                        } label: {
                            Text("►")
                                .frame(width: 32, height: 28)
                                .foregroundColor(.white)
                        }
                    }
                    .background(Color.black.opacity(0.5))
                    .cornerRadius(6)
                }
                .padding(8)
                .background(Color.black.opacity(0.5))
                .cornerRadius(8)
                .padding(.top, 12)
                .padding(.trailing, 12)
            }
            Spacer()
        }
    }
}

