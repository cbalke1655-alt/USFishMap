import CoreLocation
import MapKit
import SwiftUI

struct MarineEmergencySheet: View {
    @ObservedObject var state: FishingAppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var selectedCategory: MarineEmergencyCategory = .coastGuard
    @State private var confirmCallTarget: (title: String, phone: String)? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // 1. Distance from Closest City + Coast Guard DMS Coordinates
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "location.north.circle.fill")
                                .foregroundStyle(.red)
                                .font(.title3)
                            Text("DISTANCE FROM CLOSEST CITY")
                                .font(.caption.weight(.black))
                                .foregroundStyle(.red)
                            Spacer()
                        }

                        Text(state.nearestCity?.displayLine ?? "Calculating closest city...")
                            .font(.title3.bold())
                            .foregroundStyle(.primary)

                        let coord = state.activeCoordinate
                        VStack(alignment: .leading, spacing: 3) {
                            Text("USCG DMS: \(CoordinateFormatter.dms(coord))")
                                .font(.caption.monospaced().bold())
                                .foregroundStyle(.cyan)
                            Text("Decimal:  \(CoordinateFormatter.decimal(coord))")
                                .font(.caption2.monospaced())
                                .foregroundStyle(.secondary)
                        }

                        // Emergency 1-Tap Call Buttons
                        HStack(spacing: 10) {
                            Button {
                                confirmCallTarget = ("911 Emergency", "911")
                            } label: {
                                Label("Call 911", systemImage: "phone.fill")
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(Color.red)
                                    .foregroundStyle(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }

                            Button {
                                confirmCallTarget = ("US Coast Guard", "18004248802")
                            } label: {
                                Label("USCG SAR", systemImage: "lifepreserver.fill")
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(Color.orange)
                                    .foregroundStyle(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }

                        ShareLink(item: state.emergencyShareMessage) {
                            Label("Share GPS & Distance From Closest City", systemImage: "square.and.arrow.up")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Color(.tertiarySystemFill))
                                .foregroundStyle(.primary)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    // 2. Ready-to-Read VHF Channel 16 Mayday Script
                    VStack(alignment: .leading, spacing: 6) {
                        Label("VHF Channel 16 Radio Mayday Script", systemImage: "antenna.radiowaves.left.and.right")
                            .font(.caption.bold())
                            .foregroundStyle(.orange)
                        Text("\"MAYDAY, MAYDAY, MAYDAY. This is [Vessel Name]. My position is \(CoordinateFormatter.dms(state.activeCoordinate)), approximately \(state.nearestCity?.displayLine ?? "on the water"). [State emergency and number of people on board]. Over.\"")
                            .font(.caption)
                            .foregroundStyle(.primary)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.orange.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    // 3. Nearest Emergency Help Categories
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(MarineEmergencyCategory.allCases) { cat in
                            let selected = (selectedCategory == cat)
                            Button {
                                selectedCategory = cat
                                Task { await state.searchEmergencyServices(cat) }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: cat.symbolName)
                                        .font(.headline)
                                        .foregroundStyle(selected ? .white : cat.swiftUIColor)
                                    Text(cat.rawValue)
                                        .font(.caption.bold())
                                        .foregroundStyle(selected ? .white : .primary)
                                        .lineLimit(1)
                                    Spacer()
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 13)
                                .background(selected ? cat.swiftUIColor : Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }

                    // 4. Nearest Stations / Hospitals / Marinas Sorted Closest-First
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Nearest \(selectedCategory.rawValue)")
                                .font(.headline)
                            Spacer()
                            if state.isSearchingEmergency { ProgressView() }
                        }

                        if state.emergencyPlaces.isEmpty && !state.isSearchingEmergency {
                            Text("No nearby \(selectedCategory.rawValue.lowercased()) found — try Marinas & Ramps or Hospitals.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(state.emergencyPlaces) { place in
                                HStack(spacing: 12) {
                                    Image(systemName: place.category.symbolName)
                                        .font(.title3)
                                        .foregroundStyle(place.category.swiftUIColor)
                                        .frame(width: 28)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(place.name)
                                            .font(.subheadline.bold())
                                        Text("\(String(format: "%.1f", place.distanceMiles)) mi \(place.bearingCardinal)")
                                            .font(.caption.bold())
                                            .foregroundStyle(place.category.swiftUIColor)
                                        if !place.address.isEmpty {
                                            Text(place.address)
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(2)
                                        }
                                    }

                                    Spacer()

                                    VStack(spacing: 6) {
                                        Button("Map") {
                                            state.flyTo(
                                                coordinate: place.mapItem.placemark.coordinate,
                                                distanceMeters: 6_000,
                                                title: place.name
                                            )
                                            dismiss()
                                        }
                                        .font(.caption.bold())
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Color.blue)
                                        .foregroundStyle(.white)
                                        .clipShape(Capsule())

                                        if let phone = place.phoneNumber, !phone.isEmpty {
                                            Button {
                                                let digits = phone.components(separatedBy: CharacterSet(charactersIn: "+0123456789").inverted).joined()
                                                if let url = URL(string: "tel://\(digits)") {
                                                    openURL(url)
                                                }
                                            } label: {
                                                Label("Call", systemImage: "phone.fill")
                                                    .font(.caption2.bold())
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 5)
                                                    .background(Color.green.opacity(0.22))
                                                    .foregroundStyle(.green)
                                                    .clipShape(Capsule())
                                            }
                                        }
                                    }
                                }
                                .padding(12)
                                .background(Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Marine & Water SOS")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !state.emergencyPlaces.isEmpty {
                        Button("Clear Pins") { state.clearEmergencyPins() }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .alert(
                "Call \(confirmCallTarget?.title ?? "Emergency")?",
                isPresented: Binding(
                    get: { confirmCallTarget != nil },
                    set: { if !$0 { confirmCallTarget = nil } }
                )
            ) {
                Button("Call \(confirmCallTarget?.phone ?? "")", role: .destructive) {
                    if let phone = confirmCallTarget?.phone, let url = URL(string: "tel://\(phone)") {
                        openURL(url)
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
            .onAppear {
                Task { await state.searchEmergencyServices(selectedCategory) }
            }
        }
    }
}
