import SwiftUI

struct DashboardView: View {
    @StateObject private var viewModel = DashboardViewModel()
    @State private var showSettings = false

    private var last12Hours: [PricePoint] {
        let cutoff = Date().addingTimeInterval(-12 * 3600)
        return viewModel.dayPrices.filter { $0.timestamp >= cutoff }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Chart — last 12 hours
                if !last12Hours.isEmpty {
                    HourlyChartView(
                        dayPrices: last12Hours,
                        threshold: viewModel.alert.thresholdCents
                    )
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .padding(.horizontal)
                }

                // Hourly list — full day
                if !viewModel.dayPrices.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Hourly Breakdown")
                            .font(.headline)
                            .padding(.horizontal)
                            .padding(.vertical, 12)

                        LazyVStack(spacing: 0) {
                            ForEach(viewModel.dayPrices) { point in
                                PriceRowView(point: point, threshold: viewModel.alert.thresholdCents)
                                    .padding(.horizontal)
                                Divider().padding(.leading)
                            }
                        }
                    }
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .padding(.horizontal)
                }

                // Error state
                if case .error(let msg) = viewModel.loadingState {
                    ContentUnavailableView(
                        "Failed to Load",
                        systemImage: "wifi.slash",
                        description: Text(msg)
                    )
                }

                // Loading state
                if viewModel.loadingState == .loading && viewModel.dayPrices.isEmpty {
                    ProgressView("Loading prices…")
                        .padding(.top, 40)
                }
            }
            .padding(.top, 16)
            .padding(.bottom, 32)
        }
        .refreshable {
            await viewModel.refresh()
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            headerView
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)
                .background(.ultraThinMaterial)
                .overlay(alignment: .bottom) { Divider() }
        }
        .sheet(isPresented: $showSettings) {
            NavigationStack {
                SettingsView(viewModel: viewModel)
            }
        }
        .task {
            await NotificationService.shared.requestAuthorization()
            await viewModel.refresh()
        }
    }

    // MARK: - Header

    @ViewBuilder
    private var headerView: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text("ComEd Pricing")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)

                if let current = viewModel.currentPrice {
                    let status = viewModel.priceStatus(for: current.price)
                    let color = Color.forPriceStatus(status)

                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(String(format: "%.1f", current.price))
                            .font(.system(size: 52, weight: .bold, design: .rounded))
                            .foregroundStyle(color)
                            .contentTransition(.numericText())
                        Text("¢/kWh")
                            .font(.title2)
                            .fontWeight(.medium)
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 8) {
                        Label(status.label, systemImage: statusIcon(for: status))
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(color)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(color.opacity(0.15), in: Capsule())

                        if let fetchedAt = viewModel.lastFetchedAt {
                            Text("Updated \(fetchedAt, style: .relative) ago")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                } else if viewModel.loadingState == .loading {
                    ProgressView().padding(.top, 4)
                }
            }

            Spacer()

            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .padding(10)
                    .background(Color(.secondarySystemBackground), in: Circle())
            }
            .padding(.top, 4)
        }
    }

    private func statusIcon(for status: PriceStatus) -> String {
        switch status {
        case .negative: return "star.fill"
        case .low:      return "arrow.down.circle.fill"
        case .normal:   return "minus.circle.fill"
        case .high:     return "exclamationmark.triangle.fill"
        }
    }
}
