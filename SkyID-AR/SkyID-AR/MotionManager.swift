import CoreMotion
import Combine

class MotionManager: ObservableObject {
    private let motionManager = CMMotionManager()

    // Raw Euler angles — debug display only
    @Published var pitch: Double = 0
    @Published var roll: Double = 0

    // Rotation matrix — used by ProjectionEngine (no gimbal lock)
    @Published var rotationMatrix: CMRotationMatrix = CMRotationMatrix()

    // Camera elevation in degrees derived from rotation matrix.
    // Formula: asin(-R.m33)
    //   R.m33 = device +Z axis projected onto world +Z (vertical up)
    //   Camera points in -Z device direction → elevation = asin(-R.m33)
    //   Flat face up → R.m33=1 → -90° (camera points at floor) ✓
    //   Upright at horizon → R.m33=0 → 0° ✓
    //   Tilted to sky → R.m33=-1 → +90° ✓
    @Published var cameraElevationDeg: Double = 0

    var isAvailable: Bool { motionManager.isDeviceMotionAvailable }

    func start() {
        guard motionManager.isDeviceMotionAvailable else { return }
        motionManager.deviceMotionUpdateInterval = 1.0 / 60.0
        motionManager.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: .main) { [weak self] motion, _ in
            guard let motion, let self else { return }
            let att = motion.attitude
            let R   = att.rotationMatrix
            self.pitch            = att.pitch * 180 / .pi
            self.roll             = att.roll  * 180 / .pi
            self.rotationMatrix   = R
            self.cameraElevationDeg = asin(max(-1, min(1, -R.m33))) * 180 / .pi
        }
    }

    func stop() {
        motionManager.stopDeviceMotionUpdates()
    }
}
