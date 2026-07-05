import AVFoundation
import Combine
import UIKit

class CameraController: ObservableObject {
    let session = AVCaptureSession()

    @Published var hFOV: Double = 0
    @Published var vFOV: Double = 0
    @Published var isAuthorized = false

    func setup() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configure()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                guard granted else { return }
                DispatchQueue.main.async { self?.configure() }
            }
        default:
            break
        }
    }

    private func configure() {
        session.beginConfiguration()
        session.sessionPreset = .high

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            return
        }

        session.addInput(input)
        session.commitConfiguration()

        computeFOV(from: device)
        isAuthorized = true

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.session.startRunning()
        }
    }

    private func computeFOV(from device: AVCaptureDevice) {
        // videoFieldOfView is diagonal FOV in degrees for the active format.
        // Derive H and V components using the screen's aspect ratio.
        let diag = Double(device.activeFormat.videoFieldOfView) * .pi / 180
        let bounds = (UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene)?
            .screen.bounds ?? CGRect(x: 0, y: 0, width: 390, height: 844)
        let w = Double(bounds.width)
        let h = Double(bounds.height)
        let diagPx = (w * w + h * h).squareRoot()
        hFOV = 2 * atan(tan(diag / 2) * w / diagPx) * 180 / .pi
        vFOV = 2 * atan(tan(diag / 2) * h / diagPx) * 180 / .pi
    }
}
