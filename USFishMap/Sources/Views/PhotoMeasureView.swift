import SwiftUI

enum ReferenceObjectOption: String, CaseIterable, Identifiable {
    case sodaCan = "12 oz Can (4.83\")"
    case dollarBill = "US Dollar Bill (6.14\")"
    case card = "License / Card (3.37\")"
    case ruler12 = "12\" Ruler / Board"

    var id: String { rawValue }

    var knownInches: Double {
        switch self {
        case .sodaCan: return 4.83
        case .dollarBill: return 6.14
        case .card: return 3.37
        case .ruler12: return 12.0
        }
    }
}

/// Measures a fish from ANY existing photo by dragging 2 cyan dots across a known reference object
/// (can, dollar bill, fishing license, or ruler) and 2 green dots from the fish's nose to tail.
struct PhotoMeasureView: View {
    let image: UIImage
    var onSaveLength: (Double) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var refOption: ReferenceObjectOption = .sodaCan

    // Normalized coordinates (0...1) inside the displayed photo frame
    @State private var refStart = CGPoint(x: 0.20, y: 0.25)
    @State private var refEnd = CGPoint(x: 0.42, y: 0.25)
    @State private var fishStart = CGPoint(x: 0.12, y: 0.62)
    @State private var fishEnd = CGPoint(x: 0.88, y: 0.62)

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Picker("Reference Object", selection: $refOption) {
                    ForEach(ReferenceObjectOption.allCases) { opt in
                        Text(opt.rawValue).tag(opt)
                    }
                }
                .pickerStyle(.menu)
                .padding(.horizontal)

                Text("Drag CYAN dots over your reference object, then GREEN dots from fish nose to tail.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height

                    let r1 = CGPoint(x: refStart.x * w, y: refStart.y * h)
                    let r2 = CGPoint(x: refEnd.x * w, y: refEnd.y * h)
                    let f1 = CGPoint(x: fishStart.x * w, y: fishStart.y * h)
                    let f2 = CGPoint(x: fishEnd.x * w, y: fishEnd.y * h)

                    let refPixels = hypot(r2.x - r1.x, r2.y - r1.y)
                    let fishPixels = hypot(f2.x - f1.x, f2.y - f1.y)
                    let computedInches = refPixels > 5 ? (fishPixels / refPixels) * refOption.knownInches : 0

                    ZStack {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(width: w, height: h)

                        // Reference Cyan Line
                        Path { p in
                            p.move(to: r1)
                            p.addLine(to: r2)
                        }
                        .stroke(Color.cyan, style: StrokeStyle(lineWidth: 3, dash: [6, 4]))

                        // Fish Green Line
                        Path { p in
                            p.move(to: f1)
                            p.addLine(to: f2)
                        }
                        .stroke(Color.green, lineWidth: 4)

                        draggableHandle(point: $refStart, color: .cyan, label: "R1", size: geo.size)
                        draggableHandle(point: $refEnd, color: .cyan, label: "R2", size: geo.size)
                        draggableHandle(point: $fishStart, color: .green, label: "Nose", size: geo.size)
                        draggableHandle(point: $fishEnd, color: .green, label: "Tail", size: geo.size)

                        VStack {
                            Spacer()
                            if computedInches > 0.5 && computedInches < 200 {
                                HStack(spacing: 12) {
                                    Text(String(format: "%.1f in  (%.1f cm)", computedInches, computedInches * 2.54))
                                        .font(.headline.bold().monospacedDigit())
                                        .foregroundStyle(.black)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(Color.green)
                                        .clipShape(Capsule())

                                    Button("Use Length") {
                                        onSaveLength(computedInches)
                                        dismiss()
                                    }
                                    .font(.headline.bold())
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(Color.blue)
                                    .foregroundStyle(.white)
                                    .clipShape(Capsule())
                                }
                                .padding(.bottom, 10)
                            }
                        }
                    }
                }
                .padding(.horizontal, 10)
            }
            .navigationTitle("Photo Fish Measure")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func draggableHandle(point: Binding<CGPoint>, color: Color, label: String, size: CGSize) -> some View {
        let pos = CGPoint(x: point.wrappedValue.x * size.width, y: point.wrappedValue.y * size.height)
        return VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 9, weight: .black))
                .foregroundStyle(.black)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(color)
                .clipShape(Capsule())
            Circle()
                .fill(color)
                .frame(width: 24, height: 24)
                .overlay(Circle().stroke(Color.white, lineWidth: 2))
                .shadow(radius: 3)
        }
        .position(pos)
        .gesture(
            DragGesture()
                .onChanged { value in
                    let nx = max(0.03, min(0.97, value.location.x / max(1, size.width)))
                    let ny = max(0.03, min(0.97, value.location.y / max(1, size.height)))
                    point.wrappedValue = CGPoint(x: nx, y: ny)
                }
        )
    }
}
