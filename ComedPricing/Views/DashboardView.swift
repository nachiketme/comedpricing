import SwiftUI

struct DashboardView: View {
    @StateObject private var viewModel = DashboardViewModel()
    @ObservedObject private var tesla = TeslaAuthService.shared
    @State private var showSettings = false
    @State private var isRefreshing = false
    @State private var chargingState: ChargingButtonState = .idle
    @State private var chargingError: String?
    @State private var showChargeConfirm = false

    enum ChargingButtonState {
        case idle, starting, stopping
        var isLoading: Bool { self != .idle }
    }

    private var last12Hours: [PricePoint] {
        let cutoff = Date().addingTimeInterval(-12 * 3600)
        return viewModel.dayPrices.filter { $0.timestamp >= cutoff }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.05, green: 0.05, blue: 0.12),
                        Color(red: 0.08, green: 0.10, blue: 0.20)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    headerBar
                    priceHero
                        .frame(maxHeight: .infinity)
                    if !last12Hours.isEmpty {
                        chartSection
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showSettings) {
                NavigationStack { SettingsView(viewModel: viewModel) }
            }
            .task {
                await NotificationService.shared.requestAuthorization()
                await viewModel.refresh()
            }
            .confirmationDialog(
                chargeConfirmTitle,
                isPresented: $showChargeConfirm,
                titleVisibility: .visible
            ) {
                Button("Start Charging") {
                    Task {
                        chargingError = nil
                        chargingState = .starting
                        do {
                            try await TeslaAPIService.shared.startCharging()
                        } catch {
                            chargingError = error.localizedDescription
                        }
                        chargingState = .idle
                    }
                }
                Button("Not Now", role: .cancel) { }
            }
        }
    }

    private var chargeConfirmTitle: String {
        if let price = viewModel.currentPrice?.price {
            return String(format: "Start charging at %.1f¢/kWh?", price)
        }
        return "Start charging now?"
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack {
            Image("AppLogo")
                .resizable()
                .scaledToFit()
                .frame(height: 88)
            Spacer()
            HStack(spacing: 16) {
                NavigationLink(destination: HourlyBreakdownView(
                    dayPrices: viewModel.dayPrices,
                    threshold: viewModel.alert.thresholdCents
                )) {
                    Image(systemName: "clock.fill")
                        .font(.body)
                        .foregroundStyle(.white.opacity(0.6))
                }
                .disabled(viewModel.dayPrices.isEmpty)

                Button {
                    Task {
                        guard !isRefreshing else { return }
                        isRefreshing = true
                        await viewModel.refresh()
                        isRefreshing = false
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.body)
                        .foregroundStyle(.white.opacity(0.6))
                        .rotationEffect(.degrees(isRefreshing ? 360 : 0))
                        .animation(
                            isRefreshing
                                ? .linear(duration: 0.7).repeatForever(autoreverses: false)
                                : .default,
                            value: isRefreshing
                        )
                }
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.body)
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    // MARK: - Price Hero

    private var priceHero: some View {
        VStack(spacing: 10) {
            if let current = viewModel.currentPrice {
                let status = viewModel.priceStatus(for: current.price)
                let color = Color.forPriceStatus(status)

                Label(status.label, systemImage: statusIcon(for: status))
                    .font(.caption).fontWeight(.semibold)
                    .foregroundStyle(color)
                    .padding(.horizontal, 14).padding(.vertical, 6)
                    .background(color.opacity(0.15), in: Capsule())
                    .overlay(Capsule().strokeBorder(color.opacity(0.3), lineWidth: 1))

                // Rate + charging icon side by side
                HStack(alignment: .center, spacing: 24) {
                    // Rate (left-aligned)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(format: "%.1f¢", current.price))
                            .font(.system(size: 64, weight: .bold, design: .rounded))
                            .foregroundStyle(color)
                            .contentTransition(.numericText())
                        Text("per kWh")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.35))
                        if let fetchedAt = viewModel.lastFetchedAt {
                            Text("Updated \(fetchedAt, style: .relative) ago")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.25))
                                .padding(.top, 2)
                        }
                    }

                    // Charging icon — always visible
                    VStack(spacing: 8) {
                        Button {
                            if tesla.isConnected {
                                showChargeConfirm = true
                            } else {
                                Task {
                                    if let url = URL(string: "tesla://") {
                                        await UIApplication.shared.open(url)
                                    }
                                }
                            }
                        } label: {
                            ZStack {
                                if chargingState == .starting {
                                    ProgressView().tint(.yellow).scaleEffect(1.4)
                                } else {
                                    Image("EVChargeIcon")
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 120, height: 120)
                                        .clipShape(Circle())
                                        .shadow(color: .green.opacity(tesla.isConnected ? 0.5 : 0.2), radius: 16)
                                        .opacity(tesla.isConnected ? 1.0 : 0.5)
                                }
                            }
                            .frame(width: 120, height: 120)
                        }
                        .disabled(chargingState.isLoading)

                        if tesla.isConnected {
                            Button {
                                Task {
                                    chargingError = nil
                                    chargingState = .stopping
                                    do {
                                        try await TeslaAPIService.shared.stopCharging()
                                    } catch {
                                        chargingError = error.localizedDescription
                                    }
                                    chargingState = .idle
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    if chargingState == .stopping {
                                        ProgressView().tint(.white).scaleEffect(0.7)
                                    } else {
                                        Image(systemName: "bolt.slash.fill")
                                            .font(.caption2)
                                    }
                                    Text("Stop")
                                        .font(.caption2).fontWeight(.semibold)
                                }
                                .foregroundStyle(.white.opacity(0.6))
                                .padding(.horizontal, 12).padding(.vertical, 5)
                                .background(.white.opacity(0.08), in: Capsule())
                                .overlay(Capsule().strokeBorder(.white.opacity(0.12), lineWidth: 1))
                            }
                            .disabled(chargingState.isLoading)
                        } else {
                            Text("Connect Tesla")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.3))
                        }
                    }
                }
                .padding(.horizontal, 32)
                .frame(maxWidth: .infinity, alignment: .center)

                if let err = chargingError {
                    Text(err)
                        .font(.caption2)
                        .foregroundStyle(.red.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }

            } else if viewModel.loadingState == .loading {
                ProgressView().tint(.white)

            } else if case .error(let msg) = viewModel.loadingState {
                VStack(spacing: 10) {
                    Image(systemName: "wifi.slash")
                        .font(.system(size: 40))
                        .foregroundStyle(.white.opacity(0.3))
                    Text(msg)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.3))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .animation(.easeInOut, value: viewModel.currentPrice?.price)
    }

    // MARK: - Chart Section

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Last 12 Hours")
                .font(.caption).fontWeight(.semibold)
                .foregroundStyle(.white.opacity(0.35))
                .padding(.horizontal, 24)

            HourlyChartView(
                dayPrices: last12Hours,
                threshold: viewModel.alert.thresholdCents
            )
        }
        .padding(.bottom, 4)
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
