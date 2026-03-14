import SwiftUI
import UserNotifications

struct SettingsView: View {
    @ObservedObject var viewModel: DashboardViewModel
    @ObservedObject private var tesla = TeslaAuthService.shared
    @State private var teslaError: String?

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            Form {
                // MARK: Tesla
                Section {
                    if tesla.isConnected {
                        connectedTeslaSection
                    } else {
                        Button {
                            Task {
                                do {
                                    try await tesla.authenticate()
                                } catch {
                                    teslaError = error.localizedDescription
                                }
                            }
                        } label: {
                            HStack {
                                Image(systemName: "bolt.car.fill")
                                    .foregroundStyle(.yellow)
                                Text(tesla.isAuthenticating ? "Connecting…" : "Connect Tesla Account")
                            }
                        }
                        .disabled(tesla.isAuthenticating)

                        if let err = teslaError {
                            Text(err)
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }
                } header: {
                    Text("Tesla")
                } footer: {
                    if tesla.isConnected {
                        Text("When price drops below your threshold, you'll get a notification with a \"Charge Now\" button that starts charging your Tesla.")
                    }
                }

                // MARK: Price Alerts
                Section("Price Alerts") {
                    Toggle("Enable Alerts", isOn: $viewModel.alert.isEnabled)
                        .onChange(of: viewModel.alert.isEnabled) { _, _ in
                            viewModel.saveAlert()
                        }

                    if viewModel.alert.isEnabled {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text("Threshold")
                                Spacer()
                                Text(String(format: "%.1f¢/kWh", viewModel.alert.thresholdCents))
                                    .foregroundStyle(.secondary)
                            }
                            Slider(value: $viewModel.alert.thresholdCents, in: -5...20, step: 0.5)
                                .onChange(of: viewModel.alert.thresholdCents) { _, _ in
                                    viewModel.saveAlert()
                                }
                            HStack {
                                Text("-5¢").foregroundStyle(.secondary)
                                Spacer()
                                Text("20¢").foregroundStyle(.secondary)
                            }
                        }

                        Button("Send Test Notification") {
                            NotificationService.shared.sendTestNotification()
                        }
                    }
                }

                // MARK: About
                Section("About") {
                    LabeledContent("App", value: "ChargeMyEV")
                    LabeledContent("Data Source", value: "ComEd Hourly Pricing API")
                    LabeledContent("Refresh Interval", value: "~15 min (background)")
                }
            }
            .font(.caption)
            .environment(\.defaultMinListRowHeight, 28)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    @ViewBuilder
    private var connectedTeslaSection: some View {
        // Vehicle picker
        if tesla.vehicles.isEmpty {
            Button("Load Vehicles") {
                Task {
                    do {
                        let list = try await TeslaAPIService.shared.fetchVehicles()
                        await MainActor.run { tesla.vehicles = list }
                    } catch {
                        teslaError = error.localizedDescription
                    }
                }
            }
        } else if tesla.vehicles.count == 1 {
            LabeledContent("Vehicle") {
                HStack(spacing: 6) {
                    Circle()
                        .fill(.green)
                        .frame(width: 8, height: 8)
                    Text(tesla.vehicles[0].display_name)
                        .foregroundStyle(.secondary)
                }
            }
        } else {
            Picker("Vehicle", selection: Binding(
                get: { tesla.selectedVehicleID },
                set: { id in
                    if let id = id, let v = tesla.vehicles.first(where: { $0.id == id }) {
                        tesla.selectVehicle(v)
                    }
                }
            )) {
                ForEach(tesla.vehicles) { vehicle in
                    Text(vehicle.display_name).tag(Optional(vehicle.id))
                }
            }
        }

        Button("Disconnect Tesla", role: .destructive) {
            tesla.disconnect()
        }
    }
}
