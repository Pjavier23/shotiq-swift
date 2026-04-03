import ARKit
import RealityKit
import Combine

typealias JointTransforms = [ARSkeleton.JointName: simd_float4x4]

class ARBodyTracker: NSObject, ObservableObject, ARSessionDelegate {

    // MARK: - Public
    let session: ARSession = ARSession()

    @Published var jointTransforms: JointTransforms = [:]
    @Published var isTracking: Bool = false
    @Published var bodyAnchorTransform: simd_float4x4 = matrix_identity_float4x4

    var onJointsUpdated: ((JointTransforms) -> Void)?

    static var isSupported: Bool {
        ARBodyTrackingConfiguration.isSupported
    }

    // MARK: - Start / Stop

    func start() {
        guard ARBodyTrackingConfiguration.isSupported else {
            print("⚠️ ARBodyTrackingConfiguration not supported on this device")
            return
        }
        let config = ARBodyTrackingConfiguration()
        config.automaticSkeletonScaleEstimationEnabled = true
        session.delegate = self
        session.run(config, options: [.resetTracking, .removeExistingAnchors])
    }

    func stop() {
        session.pause()
        DispatchQueue.main.async {
            self.isTracking = false
            self.jointTransforms = [:]
        }
    }

    // MARK: - ARSessionDelegate

    func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
        for anchor in anchors {
            guard let bodyAnchor = anchor as? ARBodyAnchor else { continue }

            let skeleton = bodyAnchor.skeleton
            var joints: JointTransforms = [:]

            // Collect all joint transforms in body-local space
            for jointName in ARSkeletonDefinition.defaultBody3D.jointNames {
                let jn = ARSkeleton.JointName(rawValue: jointName)
                if let transform = skeleton.modelTransform(for: jn) {
                    joints[jn] = transform
                }
            }

            let anchorTransform = bodyAnchor.transform

            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.jointTransforms = joints
                self.bodyAnchorTransform = anchorTransform
                self.isTracking = true
                self.onJointsUpdated?(joints)
            }
        }
    }

    func session(_ session: ARSession, didRemove anchors: [ARAnchor]) {
        let hasBody = anchors.contains { $0 is ARBodyAnchor }
        if hasBody {
            DispatchQueue.main.async {
                self.isTracking = false
            }
        }
    }

    func session(_ session: ARSession, didFailWithError error: Error) {
        print("ARSession error: \(error.localizedDescription)")
        DispatchQueue.main.async {
            self.isTracking = false
        }
    }

    // MARK: - Helpers

    /// Returns world-space position for a joint name
    func worldPosition(for jointName: ARSkeleton.JointName) -> simd_float3? {
        guard let localTransform = jointTransforms[jointName] else { return nil }
        let worldTransform = bodyAnchorTransform * localTransform
        return simd_float3(worldTransform.columns.3.x,
                           worldTransform.columns.3.y,
                           worldTransform.columns.3.z)
    }

    /// Returns y-component (height) for a joint relative to body anchor
    func jointHeight(for jointName: ARSkeleton.JointName) -> Float? {
        guard let localTransform = jointTransforms[jointName] else { return nil }
        return localTransform.columns.3.y
    }

    /// Angle in degrees between three joints (vertex at middle)
    static func angle(from a: simd_float3, vertex: simd_float3, to b: simd_float3) -> Float {
        let va = normalize(a - vertex)
        let vb = normalize(b - vertex)
        let dot = simd_dot(va, vb)
        return acos(simd_clamp(dot, -1.0, 1.0)) * (180.0 / .pi)
    }
}
