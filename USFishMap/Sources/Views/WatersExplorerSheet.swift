import MapKit
import SwiftUI

struct WatersExplorerSheet: View {
    @ObservedObject var state: FishingAppState
    @Environment(\.dismiss) private var dismiss

    @State private var searchText: String = ""
    @State private var selectedCategory: WaterCategory? = nil
    @State private var expandedWaterID: String? = nil

    private var filteredCatalog: [USWaterBody] {
        USWatersCatalog.featured.filter { body in
            let matchesCat = (selectedCategory == nil || body.category == selectedCategory)
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if q.isEmpty { return matchesCat }
            let matchesText = body.name.lowercased().contains(q)
                || body.stateOrRegion.lowercased().contains(q)
                || body.targetSpecies.joined(separator: " ").lowercased().contains(q)
            return matchesCat && matchesText
        }
    }

    var body: some View {
        NavigationStack {
            List {
                // Category Filter Pills
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            filterChip(title: "All US Waters", category: nil)
                            ForEach(WaterCategory.allCases) { cat in
                                filterChip(title: cat.rawValue, category: cat)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listRowInsets(EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12))

                // Live Search Results Across ALL US Lakes, Rivers, Bays & Oceans via MapKit
                if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                    Section("All US Lakes, Rivers & Oceans (Live Map Search)") {
                        if state.isSearchingWaters {
                            HStack {
                                ProgressView()
                                Text("Searching all 50 US states...")
                                    .foregroundStyle(.secondary)
                            }
                        } else if state.waterSearchResults.isEmpty {
                            Button {
                                Task { await state.searchUSWaters(query: searchText) }
                            } label: {
                                Label("Search All US Waters for \"\(searchText)\"", systemImage: "magnifyingglass")
                            }
                        } else {
                            ForEach(state.waterSearchResults, id: \.self) { item in
                                Button {
                                    state.flyToMapItem(item)
                                    dismiss()
                                } label: {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.name ?? "Water Body")
                                            .font(.headline)
                                            .foregroundStyle(.primary)
                                        if let addr = item.placemark.title {
                                            Text(addr)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Built-in US Lakes, Great Lakes & Oceans Fishing Guide
                Section("US Lakes, Great Lakes & Oceans Guide (\(filteredCatalog.count))") {
                    ForEach(filteredCatalog) { water in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: water.category.symbolName)
                                    .font(.title3)
                                    .foregroundStyle(water.category.color)
                                    .frame(width: 26)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(water.name)
                                        .font(.headline)
                                    Text("\(water.stateOrRegion) • \(water.category.rawValue) • \(water.areaLabel)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text("Max Depth: \(water.maxDepthFeet) ft • Avg: \(water.avgDepthFeet) ft")
                                        .font(.caption.bold())
                                        .foregroundStyle(.cyan)
                                }

                                Spacer()

                                Button("Map") {
                                    state.flyToWaterBody(water)
                                    dismiss()
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.teal)
                            }

                            Text("Species: \(water.targetSpecies.joined(separator: ", "))")
                                .font(.caption)
                                .foregroundStyle(.primary)

                            if expandedWaterID == water.id {
                                Text("Top Techniques: \(water.topTechniques.joined(separator: ", "))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(water.notes)
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                            } else {
                                Button("More fishing tips...") {
                                    expandedWaterID = water.id
                                }
                                .font(.caption2.bold())
                                .foregroundStyle(.cyan)
                                .buttonStyle(.borderless)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search any US lake, ocean, bay, or fish species...")
            .onSubmit(of: .search) {
                Task { await state.searchUSWaters(query: searchText) }
            }
            .navigationTitle("US Lakes & Oceans")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func filterChip(title: String, category: WaterCategory?) -> some View {
        let selected = (selectedCategory == category)
        return Button {
            selectedCategory = category
        } label: {
            Text(title)
                .font(.caption.bold())
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(selected ? Color.cyan : Color(.tertiarySystemFill))
                .foregroundStyle(selected ? .black : .primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.borderless)
    }
}
