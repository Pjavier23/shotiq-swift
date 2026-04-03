import ARKit
import SceneKit
import UIKit

// Joint name strings (Apple's actual ARBodyTracking joint names)
struct JointNames {
    static let root = "root"
    static let hips = "hips_joint"
    static let spine1 = "spine_1_joint"
    static let spine2 = "spine_2_joint"
    static let spine3 = "spine_3_joint"
    static let spine4 = "spine_4_joint"
    static let spine5 = "spine_5_joint"
    static let spine6 = "spine_6_joint"
    static let spine7 = "spine_7_joint"
    static let neck = "neck_1_joint"
    static let head = "head_joint"
    static let leftShoulder = "left_shoulder_1_joint"
    static let leftUpperArm = "left_arm_joint"
    static let leftForearm = "left_forearm_joint"
    static let leftHand = "left_hand_joint"
    static let rightShoulder = "right_shoulder_1_joint"
    static let rightUpperArm = "right_arm_joint"
    static let rightForearm = "right_forearm_joint"
    static let rightHand = "right_hand_joint"
    static let leftHip = "left_upLeg_joint"
    static let leftKnee = "left_leg_joint"
    static let leftFoot = "left_foot_joint"
    static let rightHip = "right_upLeg_joint"
    static let rightKnee = "right_leg_joint"
    static let rightFoot = "right_foot_joint"
    
    static let boneConnections: [(String, String)] = [
        (root, spine1), (spine1, spine2), (spine2, spine3),
        (spine3, spine4), (spine4, spine5), (spine5, spine6),
        (spine6, spine7), (spine7, neck), (neck, head),
        (spine7, leftShoulder), (leftShoulder, leftUpperArm),
        (leftUpperArm, leftForearm), (leftForearm, leftHand),
        (spine7, rightShoulder), (rightShoulder, rightUpperArm),
        (rightUpperArm, rightForearm), (rightForearm, rightHand),
        (root, leftHip), (leftHip, leftKnee), (leftKnee, leftFoot),
        (root, rightHip), (rightHip, rightKnee), (rightKnee, rightFoot),
    ]
}

class SkeletonRenderer {
    private var jointNodes: [String: SCNNode] = [:]
    private var boneNodes: [String: SCNNode] = [:]
    private let rootNode: SCNNode
    private let jointColor = UIColor(red: 1.0, green: 0.45, blue: 0.09, alpha: 1.0) // #f97316
    private let boneColor = UIColor.white.withAlphaComponent(0.7)
    
    init(rootNode: SCNNode) {
        self.rootNode = rootNode
    }
    
    func update(with bodyAnchor: ARBodyAnchor, in scene: SCNScene, camera: ARCamera) {
        let skeleton = bodyAnchor.skeleton
        let jointNames = ARSkeletonDefinition.defaultBody3D.jointNames
        
        var positions: [String: simd_float3] = [:]
        
        for jointName in jointNames {
            guard let jn = ARSkeleton.JointName(rawValue: jointName),
                  let transform = skeleton.modelTransform(for: jn) else { continue }
            
            // Convert to world space
            let worldTransform = bodyAnchor.transform * transform
            let worldPos = simd_float3(worldTransform.columns.3.x,
                                       worldTransform.columns.3.y,
                                       worldTransform.columns.3.z)
            positions[jointName] = worldPos
            
            // Project to screen
            let screenPos = projectToScreen(worldPos, camera: camera)
            
            // Update or create joint node
            if jointNodes[jointName] == nil {
                let sphere = SCNSphere(radius: 0.008)
                sphere.firstMaterial?.diffuse.contents = jointColor
                sphere.firstMaterial?.emission.contents = jointColor
                let node = SCNNode(geometry: sphere)
                scene.rootNode.addChildNode(node)
                jointNodes[jointName] = node
            }
            jointNodes[jointName]?.position = SCNVector3(worldPos.x, worldPos.y, worldPos.z)
        }
        
        // Draw bones
        for (a, b) in JointNames.boneConnections {
            guard let posA = positions[a], let posB = positions[b] else { continue }
            let key = "\(a)-\(b)"
            
            let midpoint = (posA + posB) / 2
            let diff = posB - posA
            let length = simd_length(diff)
            
            if boneNodes[key] == nil {
                let cylinder = SCNCylinder(radius: 0.004, height: CGFloat(length))
                cylinder.firstMaterial?.diffuse.contents = boneColor
                let node = SCNNode(geometry: cylinder)
                scene.rootNode.addChildNode(node)
                boneNodes[key] = node
            }
            
            if let node = boneNodes[key] {
                node.position = SCNVector3(midpoint.x, midpoint.y, midpoint.z)
                (node.geometry as? SCNCylinder)?.height = CGFloat(length)
                
                // Orient cylinder between joints
                let up = simd_float3(0, 1, 0)
                let dir = simd_normalize(diff)
                let axis = simd_cross(up, dir)
                let angle = acos(simd_dot(up, dir))
                if simd_length(axis) > 0.001 {
                    node.rotation = SCNVector4(axis.x, axis.y, axis.z, angle)
                }
            }
        }
    }
    
    private func projectToScreen(_ worldPos: simd_float3, camera: ARCamera) -> CGPoint {
        let projected = camera.projectPoint(worldPos, orientation: .portrait, viewportSize: UIScreen.main.bounds.size)
        return projected
    }
    
    func clear() {
        jointNodes.values.forEach { $0.removeFromParentNode() }
        boneNodes.values.forEach { $0.removeFromParentNode() }
        jointNodes.removeAll()
        boneNodes.removeAll()
    }
}

func +(lhs: simd_float3, rhs: simd_float3) -> simd_float3 { lhs &+ rhs }
func /(lhs: simd_float3, rhs: Float) -> simd_float3 { lhs / rhs }
