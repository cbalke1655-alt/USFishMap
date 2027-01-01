import SwiftUI

struct WaterConditionsSheet: View {
    @ObservedObject var state: FishingAppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // 1. Hero Weather & Solunar Bite Rating
                    HStack(spacing: 14) {
                        Image(systemName: state.conditions.symbolName)
                            .symbolRenderingMode(.multicolor)
                            .font(.system(size: 48))

                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(Int(state.conditions.airTempF.rounded()))°F • \(state.conditions.conditionText)")
                                .font(.title2.bold())
                            Text(state.conditions.solunar.biteRating)
                                .font(.headline)
                                .foregroundStyle(.green)
                            Text("\(state.conditions.solunar.moonPhaseName) (\(state.conditions.solunar.moonIlluminationPercent)% lit)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    // 2. Active NWS Marine / Storm Alerts
                    if !state.conditions.alerts.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Active Marine & Weather Alerts")
                                .font(.headline)
                            ForEach(state.conditions.alerts) { alert in
                                VStack(alignment: .leading, spacing: 4) {
                                    Label(alert.event, systemImage: "exclamationmark.triangle.fill")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.red)
                                    Text(alert.headline)
                                        .font(.caption)
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.red.opacity(0.16))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }

                    // 3. Core Angler Metrics (Wind, Barometer, Depth, Waves)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        metricCard(
                            title: "Wind & Gusts",
                            value: "\(Int(state.conditions.windSpeedMph.rounded())) / G\(Int(state.conditions.windGustsMph.rounded())) mph \(state.conditions.windDirectionCardinal)",
                            icon: "wind"
                        )
                        metricCard(
                            title: "Barometer",
                            value: "\(String(format: "%.2f", state.conditions.pressureInHg)) inHg\n\(state.conditions.pressureTrend)",
                            icon: "gauge.medium"
                        )
                        metricCard(
                            title: "Water Depth",
                            value: state.currentDepth?.formattedFeet ?? "Tap map water",
                            icon: "arrow.down.to.line"
                        )
                        if let sst = state.conditions.seaSurfaceTempF {
                            metricCard(
                                title: "Sea Surface Temp",
                                value: "\(Int(sst.rounded()))°F",
                                icon: "thermometer.waves"
                            )
                        } else if let usgsTemp = state.usgsGauge?.waterTempF {
                            metricCard(
                                title: "USGS Water Temp",
                                value: "\(Int(usgsTemp.rounded()))°F",
                                icon: "thermometer.medium"
                            )
                        } else if let rise = state.conditions.sunrise, let set = state.conditions.sunset {
                            metricCard(
                                title: "Sun",
                                value: "\(rise.formatted(date: .omitted, time: .shortened)) / \(set.formatted(date: .omitted, time: .shortened))",
                                icon: "sunrise.fill"
                            )
                        }

                        if let waves = state.conditions.waveHeightFeet {
                            metricCard(
                                title: "Ocean Waves",
                                value: String(format: "%.1f ft", waves),
                                icon: "water.waves"
                            )
                        }
                        if let period = state.conditions.swellPeriodSeconds {
                            metricCard(
                                title: "Swell Period",
                                value: String(format: "%.0f sec", period),
                                icon: "waveform.path"
                            )
                        }
                    }

                    // 4. Solunar Major & Minor Feeding Windows
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Today's Solunar Bite Windows")
                            .font(.headline)
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Major Bite (2 hr)")
                                    .font(.caption.bold())
                                    .foregroundStyle(.green)
                                ForEach(state.conditions.solunar.majorWindows, id: \.self) { w in
                                    Text(w).font(.subheadline.bold())
                                }
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("Minor Bite (1 hr)")
                                    .font(.caption.bold())
                                    .foregroundStyle(.cyan)
                                ForEach(state.conditions.solunar.minorWindows, id: \.self) { w in
                                    Text(w).font(.subheadline)
                                }
                            }
                        }
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    // 5. Official NOAA Coastal Tides (when near US Ocean/Bay)
                    if !state.tides.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("NOAA Tides • \(state.tideStationName ?? "Nearest Station")")
                                .font(.headline)
                            ForEach(state.tides) { tide in
                                HStack {
                                    Image(systemName: tide.isHigh ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                                        .foregroundStyle(tide.isHigh ? .cyan : .orange)
                                    Text(tide.isHigh ? "High Tide" : "Low Tide")
                                        .font(.subheadline.bold())
                                    Spacer()
                                    Text(tide.time, format: .dateTime.hour().minute())
                                        .font(.subheadline.monospacedDigit())
                                    Text(String(format: "%.1f ft", tide.heightFeet))
                                        .font(.subheadline.bold().monospacedDigit())
                                        .foregroundStyle(.cyan)
                                        .frame(width: 56, alignment: .trailing)
                                }
                                .padding(10)
                                .background(Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                    }

                    // 6. Nearest Real-Time USGS Lake / River Gauge
                    if let gauge = state.usgsGauge {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Nearest USGS Water Gauge (\(String(format: "%.1f", gauge.distanceMiles)) mi)")
                                .font(.headline)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(gauge.stationName)
                                    .font(.subheadline.bold())
                                HStack(spacing: 14) {
                                    if let lvl = gauge.gaugeHeightFeet {
                                        Text(String(format: "Level: %.2f ft", lvl))
                                            .font(.caption.bold())
                                            .foregroundStyle(.cyan)
                                    }
                                    if let temp = gauge.waterTempF {
                                        Text("Water: \(Int(temp.rounded()))°F")
                                            .font(.caption.bold())
                                            .foregroundStyle(.green)
                                    }
                                    if let flow = gauge.dischargeCfs {
                                        Text("Flow: \(Int(flow.rounded())) cfs")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    // 7. Featured US Water Species & Tips (if matched)
                    if let water = state.selectedCatalogWater {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Fishing Info • \(water.name)")
                                .font(.headline)
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Depth: Max \(water.maxDepthFeet) ft • Avg \(water.avgDepthFeet) ft • \(water.areaLabel)")
                                    .font(.caption.bold())
                                    .foregroundStyle(.cyan)
                                Text("Target Species: \(water.targetSpecies.joined(separator: ", "))")
                                    .font(.subheadline)
                                Text("Top Techniques: \(water.topTechniques.joined(separator: ", "))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(water.notes)
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    Text("Free data from NOAA ENC Nautical Charts, NOAA NCEI Bathymetry, NOAA Tides, USGS Water Services, Open-Meteo Marine & NWS.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle(state.activeWaterName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        state.refreshAllData(force: true)
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func metricCard(title: String, value: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.cyan)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.caption.bold())
                    .lineLimit(2)
            }
            Spacer()
        }
        .padding(12)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
