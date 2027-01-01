import SwiftUI

struct SpotPinSheet: View {
    @ObservedObject var state: FishingAppState
    @Environment(\.dismiss) private var dismiss

    @State private var selectedKind: FishingPinKind = .honeyHole
    @State private var title: String = ""
    @State private var species: String = ""
    @State private var notes: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Drop New On-Water Pin") {
                    Picker("Pin Type", selection: $selectedKind) {
                        ForEach(FishingPinKind.allCases) { kind in
                            Label(kind.rawValue, systemImage: kind.symbolName).tag(kind)
                        }
                    }

                    TextField("Spot Name (e.g., North Cove Drop-Off)", text: $title)
                    TextField("Fish Species (e.g., Largemouth Bass, Redfish)", text: $species)
                    TextField("Notes / Lure / Structure", text: $notes)

                    if let depth = state.tappedDepth ?? state.currentDepth, depth.depthFeet != nil {
                        HStack {
                            Text("Recorded Depth")
                            Spacer()
                            Text(depth.formattedFeet)
                                .font(.headline)
                                .foregroundStyle(.cyan)
                        }
                    }

                    Button {
                        state.addSpotPin(kind: selectedKind, title: title, species: species, notes: notes)
                        title = ""
                        species = ""
                        notes = ""
                        dismiss()
                    } label: {
                        HStack {
                            Spacer()
                            Label("Save Pin on Water Map", systemImage: "mappin.and.ellipse")
                                .font(.headline)
                            Spacer()
                        }
                    }
                }

                if !state.spotPins.isEmpty {
                    Section("Saved Waypoints & Catch Log (\(state.spotPins.count))") {
                        ForEach(state.spotPins) { pin in
                            HStack(spacing: 12) {
                                if let thumb = CatchPhotoStore.load(filename: pin.photoFilename) {
                                    Image(uiImage: thumb)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 48, height: 48)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                } else {
                                    Image(systemName: pin.kind.symbolName)
                                        .foregroundStyle(pin.kind.swiftUIColor)
                                        .font(.title3)
                                        .frame(width: 28)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(pin.title)
                                        .font(.headline)
                                    HStack(spacing: 6) {
                                        if !pin.species.isEmpty {
                                            Text(pin.species)
                                                .font(.caption.bold())
                                                .foregroundStyle(.green)
                                        }
                                        if let len = pin.lengthInches {
                                            Text(String(format: "%.1f\"", len))
                                                .font(.caption.bold())
                                                .foregroundStyle(.yellow)
                                        }
                                        if let wt = pin.estimatedWeightLbs {
                                            Text(String(format: "~%.1f lb", wt))
                                                .font(.caption.bold())
                                                .foregroundStyle(.orange)
                                        }
                                        if let ft = pin.depthFeet {
                                            Text(String(format: "%.1f ft", ft))
                                                .font(.caption.bold())
                                                .foregroundStyle(.cyan)
                                        }
                                    }
                                    if !pin.notes.isEmpty {
                                        Text(pin.notes)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                Button("Map") {
                                    state.flyTo(coordinate: pin.coordinate, distanceMeters: 4_000, title: pin.title)
                                    dismiss()
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .onDelete { offsets in
                            for idx in offsets {
                                state.removeSpotPin(state.spotPins[idx])
                            }
                        }
                    }
                }
            }
            .navigationTitle("Fishing Spots & Log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
