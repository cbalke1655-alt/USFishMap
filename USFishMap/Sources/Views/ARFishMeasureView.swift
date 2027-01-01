import ARKit
import SceneKit
import SwiftUI

/// Live ARKit camera tape measure: aim the center reticle at the fish's nose, tap Mark Point,
/// aim at the tail, tap Mark Point, and get exact length in inches & cm + instant photo capture.
struct ARFishMeasureView: View {
    var onComplete: (_ lengthInches: Double, _ snapshot: UIImage?) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var measuredInches: Double? = nil
    @State private var pointCount: Int = 0
    @State private var trackingHint: String = "Move phone slowly over the fish on a flat surface, then aim at the NOSE."
    @State private var markTrigger: Int = 0
    @State private var resetTrigger: Int = 0
    @State private var captureTrigger: Int = 0
    @State private var capturedSnapshot: UIImage? = nil

    var body: some View {
        ZStack {
            if ARWorldTrackingConfiguration.isSupported {
                ARMeasureSceneRepresentable(
                    markTrigger: markTrigger,
                    resetTrigger: resetTrigger,
                    captureTrigger: captureTrigger,
                    onStateUpdate: { count, inches, hint in
                        self.pointCount = count
                        self.measuredInches = inches
                        self.trackingHint = hint
                    },
                    onSnapshotCaptured: { image in
                        self.capturedSnapshot = image
                        if let inches = self.measuredInches {
                            onComplete(inches, image)
                            dismiss()
                        }
                    }
                )
                .ignoresSafeArea()
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "arkit")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("AR Measure requires an iPhone with ARKit support. Use Photo Reference Measure instead.")
                        .multilineTextAlignment(.center)
                        .padding()
                }
            }

            // Center Aiming Reticle
            Image(systemName: "plus.circle")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(.yellow)
                .shadow(color: .black, radius: 3)
                .allowsHitTesting(false)

            VStack {
                // Top Bar
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title)
                            .foregroundStyle(.white)
                            .shadow(radius: 4)
                    }

                    Spacer()

                    if let inches = measuredInches {
                        let cm = inches * 2.54
                        Text(String(format: "%.1f in  (%.1f cm)", inches, cm))
                            .font(.title3.weight(.black).monospacedDigit())
                            .foregroundStyle(.black)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.yellow)
                            .clipShape(Capsule())
                            .shadow(radius: 4)
                    } else {
                        Text("AR Fish Tape Measure")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Color.black.opacity(0.65))
                            .clipShape(Capsule())
                    }

                    Spacer()

                    Button {
                        resetTrigger += 1
                    } label: {
                        Image(systemName: "arrow.counterclockwise.circle.fill")
                            .font(.title)
                            .foregroundStyle(.white)
                            .shadow(radius: 4)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

                Text(trackingHint)
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Color.black.opacity(0.68))
                    .clipShape(Capsule())
                    .padding(.top, 6)

                Spacer()

                // Bottom Action Controls
                HStack(spacing: 14) {
                    if let inches = measuredInches, inches > 0.5 {
                        Button {
                            resetTrigger += 1
                        } label: {
                            Text("Remeasure")
                                .font(.headline)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 14)
                                .background(Color.black.opacity(0.75))
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                        }

                        Button {
                            captureTrigger += 1
                        } label: {
                            Label("Use \(String(format: "%.1f\"", inches)) & Photo", systemImage: "checkmark.circle.fill")
                                .font(.headline.bold())
                                .padding(.horizontal, 20)
                                .padding(.vertical, 14)
                                .background(Color.green)
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                        }
                    } else {
                        Button {
                            markTrigger += 1
                        } label: {
                            Label(
                                pointCount == 0 ? "Mark Fish Nose" : "Mark Fish Tail",
                                systemImage: "scope"
                            )
                            .font(.headline.bold())
                            .padding(.horizontal, 26)
                            .padding(.vertical, 15)
                            .background(Color.cyan)
                            .foregroundStyle(.black)
                            .clipShape(Capsule())
                            .shadow(radius: 5)
                        }
                    }
                }
                .padding(.bottom, 28)
            }
        }
    }
}

private struct ARMeasureSceneRepresentable: UIViewRepresentable {
    let markTrigger: Int
    let resetTrigger: Int
    let captureTrigger: Int
    let onStateUpdate: (_ pointCount: Int, _ inches: Double?, _ hint: String) -> Void
    let onSnapshotCaptured: (UIImage?) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onStateUpdate: onStateUpdate, onSnapshotCaptured: onSnapshotCaptured)
    }

    func makeUIView(context: Context) -> ARSCNView {
        let sceneView = ARSCNView(frame: .zero)
        sceneView.autoenablesDefaultLighting = true
        sceneView.delegate = context.coordinator

        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal, .vertical]
        sceneView.session.run(config, options: [.resetTracking, .removeExistingAnchors])

        context.coordinator.sceneView = sceneView
        return sceneView
    }

    func updateUIView(_ uiView: ARSCNView, context: Context) {
        if context.coordinator.lastMark != markTrigger {
            context.coordinator.lastMark = markTrigger
            context.coordinator.markCenterPoint()
        }
        if context.coordinator.lastReset != resetTrigger {
            context.coordinator.lastReset = resetTrigger
            context.coordinator.resetMeasurement()
        }
        if context.coordinator.lastCapture != captureTrigger {
            context.coordinator.lastCapture = captureTrigger
            let snap = uiView.snapshot()
            onSnapshotCaptured(snap)
        }
    }

    static func dismantleUIView(_ uiView: ARSCNView, coordinator: Coordinator) {
        uiView.session.pause()
    }

    final class Coordinator: NSObject, ARSCNViewDelegate {
        weak var sceneView: ARSCNView?
        let onStateUpdate: (_ pointCount: Int, _ inches: Double?, _ hint: String) -> Void
        let onSnapshotCaptured: (UIImage?) -> Void

        var lastMark = 0
        var lastReset = 0
        var lastCapture = 0

        private var points: [SCNVector3] = []
        private var markerNodes: [SCNNode] = []

        init(
            onStateUpdate: @escaping (_ pointCount: Int, _ inches: Double?, _ hint: String) -> Void,
            onSnapshotCaptured: @escaping (UIImage?) -> Void
        ) {
            self.onStateUpdate = onStateUpdate
            self.onSnapshotCaptured = onSnapshotCaptured
        }

        func markCenterPoint() {
            guard let sceneView else { return }
            let center = CGPoint(x: sceneView.bounds.midX, y: sceneView.bounds.midY)

            let query = sceneView.raycastQuery(from: center, allowing: .estimatedPlane, alignment: .any)
                ?? sceneView.raycastQuery(from: center, allowing: .existingPlaneGeometry, alignment: .any)

            guard let q = query, let hit = sceneView.session.raycast(q).first else {
                DispatchQueue.main.async {
                    self.onStateUpdate(
                        self.points.count,
                        nil,
                        "Surface still scanning — move phone gently side-to-side, then tap again."
                    )
                }
                return
            }

            let col = hit.worldTransform.columns.3
            let pos = SCNVector3(col.x, col.y, col.z)

            if points.count >= 2 {
                resetMeasurement()
            }

            points.append(pos)
            addSphere(at: pos, color: points.count == 1 ? .systemCyan : .systemGreen, in: sceneView)

            if points.count == 1 {
                DispatchQueue.main.async {
                    self.onStateUpdate(1, nil, "Nose marked! Now aim at the TAIL tip and tap Mark Fish Tail.")
                }
            } else if points.count == 2 {
                let p1 = points[0]
                let p2 = points[1]
                let dx = p2.x - p1.x
                let dy = p2.y - p1.y
                let dz = p2.z - p1.z
                let meters = Double(sqrt(dx * dx + dy * dy + dz * dz))
                let inches = meters * 39.3701

                addLine(from: p1, to: p2, in: sceneView)
                DispatchQueue.main.async {
                    self.onStateUpdate(2, inches, "Measurement ready! Tap Use & Photo to identify & log catch.")
                }
            }
        }

        func resetMeasurement() {
            for node in markerNodes {
                node.removeFromParentNode()
            }
            markerNodes.removeAll()
            points.removeAll()
            DispatchQueue.main.async {
                self.onStateUpdate(0, nil, "Aim the crosshair at the fish's NOSE and tap Mark Fish Nose.")
            }
        }

        private func addSphere(at pos: SCNVector3, color: UIColor, in view: ARSCNView) {
            let sphere = SCNSphere(radius: 0.008)
            sphere.firstMaterial?.diffuse.contents = color
            let node = SCNNode(geometry: sphere)
            node.position = pos
            view.scene.rootNode.addChildNode(node)
            markerNodes.append(node)
        }

        private func addLine(from a: SCNVector3, to b: SCNVector3, in view: ARSCNView) {
            let vector = SCNVector3(b.x - a.x, b.y - a.y, b.z - a.z)
            let distance = sqrt(vector.x * vector.x + vector.y * vector.y + vector.z * vector.z)
            guard distance > 0.001 else { return }

            let cylinder = SCNCylinder(radius: 0.003, height: CGFloat(distance))
            cylinder.firstMaterial?.diffuse.contents = UIColor.systemYellow

            let lineNode = SCNNode(geometry: cylinder)
            lineNode.position = SCNVector3((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2)
            lineNode.look(at: b, up: view.scene.rootNode.worldUp, localFront: SCNVector3(0, 1, 0))
            view.scene.rootNode.addChildNode(lineNode)
            markerNodes.append(lineNode)
        }
    }
}
