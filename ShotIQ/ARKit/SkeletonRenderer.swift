import SwiftUI
import ARKit
import SceneKit

// MARK: - ARView representable that renders the skeleton overlay

struct ARBodyTrackingView: UIViewRepresentable {
    @ObservedObject var tracker: ARBodyTracker

    func makeUIView(context: Context) -> ARSCNView {
        let scnView = ARSCNView()
        scnView.session = tracker.session
        scnView.automaticallyUpdatesLighting = true
        scnView.scene = SCNScene()
        scnView.backgroundColor = .black

        // Skeleton root node
        let skeletonNode = SCNNode()
        skeletonNode.name = "skeleton"
        scnView.scene.rootNode.addChildNode(skeletonNode)

        context.coordinator.scnView = scnView
        return scnView
    }

    func updateUIView(_ uiView: ARSCNView, context: Context) {
        context.coordinator.updateSkeleton(
            joints: tracker.jointTransforms,
            bodyTransform: tracker.bodyAnchorTransform
        )
    }

    func makeCoordinator() -> SkeletonCoordinator {
        SkeletonCoordinator()
    }
}

// MARK: - Skeleton Coordinator

class SkeletonCoordinator {
    weak var scnView: ARSCNView?
    private var jointNodes: [String: SCNNode] = [:]
    private var boneNodes: [String: SCNNode] = [:]

    // Bone connections: (parent joint, child joint)
    static let boneConnections: [(ARSkeleton.JointName, ARSkeleton.JointName)] = [
        // Spine
        (.root, .spine1),
        (.spine1, .spine2),
        (.spine2, .spine3),
        (.spine3, .spine4),
        (.spine4, .spine5),
        (.spine5, .spine6),
        (.spine6, .spine7),
        // Head/Neck
        (.spine7, .neck1),
        (.neck1, .head),
        // Left arm
        (.spine7, .leftShoulder1),
        (.leftShoulder1, .leftArm),
        (.leftArm, .leftForearm),
        (.leftForearm, .leftHand),
        // Right arm
        (.spine7, .rightShoulder1),
        (.rightShoulder1, .rightArm),
        (.rightArm, .rightForearm),
        (.rightForearm, .rightHand),
        // Left leg
        (.root, .leftUpLeg),
        (.leftUpLeg, .leftLeg),
        (.leftLeg, .leftFoot),
        (.leftFoot, .leftToeBase),
        // Right leg
        (.root, .rightUpLeg),
        (.rightUpLeg, .rightLeg),
        (.rightLeg, .rightFoot),
        (.rightFoot, .rightToeBase),
    ]

    func updateSkeleton(joints: JointTransforms, bodyTransform: simd_float4x4) {
        guard let rootNode = scnView?.scene.rootNode.childNode(withName: "skeleton", recursively: false) else { return }

        // Update/create joint nodes
        for (jointName, localTransform) in joints {
            let worldTransform = bodyTransform * localTransform
            let key = jointName.rawValue

            if let node = jointNodes[key] {
                node.simdTransform = worldTransform
            } else {
                let node = makeJointNode()
                node.simdTransform = worldTransform
                rootNode.addChildNode(node)
                jointNodes[key] = node
            }
        }

        // Draw bones
        for (parentJoint, childJoint) in Self.boneConnections {
            guard
                let parentTransform = joints[parentJoint],
                let childTransform = joints[childJoint]
            else { continue }

            let parentWorld = bodyTransform * parentTransform
            let childWorld = bodyTransform * childTransform

            let pPos = simd_float3(parentWorld.columns.3.x,
                                   parentWorld.columns.3.y,
                                   parentWorld.columns.3.z)
            let cPos = simd_float3(childWorld.columns.3.x,
                                   childWorld.columns.3.y,
                                   childWorld.columns.3.z)

            let boneKey = "\(parentJoint.rawValue)_\(childJoint.rawValue)"
            updateBone(key: boneKey, from: pPos, to: cPos, in: rootNode)
        }
    }

    private func makeJointNode() -> SCNNode {
        let sphere = SCNSphere(radius: 0.02)
        sphere.firstMaterial?.diffuse.contents = UIColor(red: 249/255, green: 115/255, blue: 22/255, alpha: 1) // #f97316
        sphere.firstMaterial?.emission.contents = UIColor(red: 249/255, green: 115/255, blue: 22/255, alpha: 0.5)
        let node = SCNNode(geometry: sphere)
        return node
    }

    private func updateBone(key: String, from start: simd_float3, to end: simd_float3, in parent: SCNNode) {
        let length = simd_length(end - start)
        guard length > 0.001 else { return }

        let midpoint = (start + end) / 2

        if let node = boneNodes[key] {
            node.position = SCNVector3(midpoint.x, midpoint.y, midpoint.z)

            let cylinder = node.geometry as? SCNCylinder
            cylinder?.height = CGFloat(length)

            node.look(at: SCNVector3(end.x, end.y, end.z),
                      up: parent.worldUp,
                      localFront: SCNNode.localFront)
            node.eulerAngles.x += .pi / 2
        } else {
            let cylinder = SCNCylinder(radius: 0.008, height: CGFloat(length))
            cylinder.firstMaterial?.diffuse.contents = UIColor.white.withAlphaComponent(0.7)
            cylinder.firstMaterial?.emission.contents = UIColor.white.withAlphaComponent(0.3)

            let node = SCNNode(geometry: cylinder)
            node.position = SCNVector3(midpoint.x, midpoint.y, midpoint.z)
            node.look(at: SCNVector3(end.x, end.y, end.z),
                      up: parent.worldUp,
                      localFront: SCNNode.localFront)
            node.eulerAngles.x += .pi / 2
            parent.addChildNode(node)
            boneNodes[key] = node
        }
    }
}

// MARK: - SCNNode extension for localFront
extension SCNNode {
    static var localFront: SCNVector3 { SCNVector3(0, 1, 0) }
}
