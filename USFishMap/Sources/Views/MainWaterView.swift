import SwiftUI

struct MainWaterView: View {
    @ObservedObject var state: FishingAppState

    @State private var showWatersSheet = false
    @State private var showConditionsSheet = false
    @State private var showPinSheet = false
    @State private var showEmergencySheet = false
    @State private var showFishIDSheet = false

    var body: some View {
        ZStack {
            WaterMapRepresentable(state: state)
                .ignoresSafeArea()

            VStack(spacing: 8) {
                topBar
                statusPills
                Spacer()
                bottomHUD
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
        .sheet(isPresented: $showWatersSheet) {
            WatersExplorerSheet(state: state)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showConditionsSheet) {
            WaterConditionsSheet(state: state)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showPinSheet) {
            SpotPinSheet(state: state)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showEmergencySheet) {
            MarineEmergencySheet(state: state)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showFishIDSheet) {
            FishIDAndMeasureSheet(state: state)
                .presentationDetents([.large])
        }
        .onAppear {
            state.start()
            state.refreshAllData(force: true)
        }
    }

    // MARK: - Top Bar (SOS + Search US Lakes/Oceans + Conditions Pill)

    private var topBar: some View {
        HStack(spacing: 8) {
            Button {
                showEmergencySheet = true
            } label: {
                VStack(spacing: 1) {
                    Image(systemName: "lifepreserver.fill")
                        .font(.system(size: 16, weight: .bold))
                    Text("SOS")
                        .font(.system(size: 9, weight: .black))
                }
                .foregroundStyle(.white)
                .frame(width: 48, height: 46)
                .background(Color.red)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .shadow(radius: 4)
            }

            Button {
                showWatersSheet = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.cyan)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(state.activeWaterName)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text("Search any US lake, river, or ocean...")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.7))
                            .lineLimit(1)
                    }
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .shadow(radius: 4)
            }

            Button {
                showConditionsSheet = true
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: state.conditions.symbolName)
                        .symbolRenderingMode(.multicolor)
                        .font(.title3)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(Int(state.conditions.airTempF.rounded()))°F")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                        Text("\(Int(state.conditions.windSpeedMph.rounded())) mph \(state.conditions.windDirectionCardinal)")
                            .font(.caption2.bold())
                            .foregroundStyle(.cyan)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .shadow(radius: 4)
            }
        }
    }

    // MARK: - Closest City Distance & Active Marine Alerts Strip

    private var statusPills: some View {
        VStack(spacing: 6) {
            if let city = state.nearestCity {
                Button {
                    showEmergencySheet = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "location.north.circle.fill")
                            .foregroundStyle(.cyan)
                        Text(city.displayLine)
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Color.black.opacity(0.72))
                    .clipShape(Capsule())
                }
            }

            if let alert = state.conditions.alerts.first {
                Button {
                    showConditionsSheet = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                        Text(alert.event.uppercased())
                            .font(.caption.weight(.heavy))
                            .lineLimit(1)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.red.opacity(0.92))
                    .clipShape(Capsule())
                }
            }

            if state.isCheckingDepth {
                HStack(spacing: 6) {
                    ProgressView()
                        .scaleEffect(0.75)
                    Text("Sounding water depth...")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color.teal.opacity(0.9))
                .clipShape(Capsule())
            }
        }
    }

    // MARK: - Bottom HUD (Sonar Depth Gauge + Compact 2-Col Marine Controls)

    private var bottomHUD: some View {
        HStack(alignment: .bottom) {
            // Left: Live Sonar Water Depth & Boat Speed
            VStack(alignment: .leading, spacing: 6) {
                let activeDepth = state.tappedDepth ?? state.currentDepth
                Button {
                    state.useMetricDepth.toggle()
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.down.to.line")
                                .font(.caption2.bold())
                                .foregroundStyle(.cyan)
                            Text(state.tappedDepth != nil ? "TAPPED DEPTH" : "WATER DEPTH")
                                .font(.system(size: 9, weight: .black))
                                .foregroundStyle(.cyan)
                        }

                        Text(
                            activeDepth.map { state.useMetricDepth ? $0.formattedMeters : $0.formattedFeet } ?? "-- ft"
                        )
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)

                        Text(activeDepth?.sourceLabel ?? "Tap water for depth")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.75))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Color(red: 0.04, green: 0.12, blue: 0.20).opacity(0.92))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.cyan.opacity(0.5), lineWidth: 1.5)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(radius: 6)
                }

                // Boat Speed + Bite Rating Pill
                HStack(spacing: 8) {
                    Text(String(format: "%.1f kts", state.boatSpeedKnots))
                        .font(.caption2.bold().monospacedDigit())
                        .foregroundStyle(.white)
                    Text("•")
                        .foregroundStyle(.white.opacity(0.5))
                    Text(state.conditions.solunar.biteRating)
                        .font(.caption2.bold())
                        .foregroundStyle(.green)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.black.opacity(0.78))
                .clipShape(Capsule())
            }

            Spacer()

            // Right: Compact 2-Column Water Chart Controls
            HStack(alignment: .bottom, spacing: 8) {
                VStack(spacing: 8) {
                    hudButton(
                        icon: "map.fill",
                        label: "Depth",
                        tint: state.showNOAADepthCharts ? .teal : Color.black.opacity(0.78)
                    ) {
                        state.showNOAADepthCharts.toggle()
                    }

                    hudButton(
                        icon: "sailboat.fill",
                        label: "Buoys",
                        tint: state.showOpenSeaMap ? .blue : Color.black.opacity(0.78)
                    ) {
                        state.showOpenSeaMap.toggle()
                    }

                    hudButton(
                        icon: "globe.americas.fill",
                        label: state.showSatelliteHybrid ? "Map" : "Sat",
                        tint: state.showSatelliteHybrid ? .indigo : Color.black.opacity(0.78)
                    ) {
                        state.showSatelliteHybrid.toggle()
                    }

                    hudButton(
                        icon: state.isDemoOnWater ? "stop.circle.fill" : "play.circle.fill",
                        label: state.isDemoOnWater ? "Stop" : "Demo",
                        tint: state.isDemoOnWater ? .red : Color.black.opacity(0.78)
                    ) {
                        state.toggleDemoOnWater()
                    }
                }

                VStack(spacing: 8) {
                    hudButton(
                        icon: "cloud.bolt.rain.fill",
                        label: "Radar",
                        tint: state.showStormRadar ? .blue : Color.black.opacity(0.78)
                    ) {
                        state.showStormRadar.toggle()
                    }

                    hudButton(
                        icon: "fish.fill",
                        label: "Waters",
                        tint: .cyan.opacity(0.88)
                    ) {
                        showWatersSheet = true
                    }

                    hudButton(
                        icon: "camera.viewfinder",
                        label: "Fish ID",
                        tint: .green
                    ) {
                        showFishIDSheet = true
                    }

                    hudButton(
                        icon: "mappin.circle.fill",
                        label: "Log",
                        tint: .orange
                    ) {
                        showPinSheet = true
                    }

                    hudButton(
                        icon: "location.fill",
                        label: "Boat",
                        tint: Color.black.opacity(0.78)
                    ) {
                        state.recenterOnBoat()
                    }
                }
            }
        }
    }

    private func hudButton(icon: String, label: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .bold))
                Text(label)
                    .font(.system(size: 9, weight: .bold))
                    .lineLimit(1)
            }
            .foregroundStyle(.white)
            .frame(width: 50, height: 46)
            .background(tint)
            .clipShape(RoundedRectangle(cornerRadius: 13))
            .shadow(radius: 4)
        }
    }
}
