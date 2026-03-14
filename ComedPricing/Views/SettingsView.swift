import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: DashboardViewModel
    @State private var notificationGranted = false

    var body: some View {
        Form {
            Section("Price Alerts") {
                Toggle("Enable Alerts", isOn: $viewModel.alert.isEnabled)
                    .onChange(of: viewModel.alert.isEnabled) { _, _ in viewModel.saveAlert() }

                if viewModel.alert.isEnabled {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text("Threshold")
                            Spacer()
                            Text(String(format: "%.1f¢/kWh", viewModel.alert.thresholdCents))
                                .foregroundStyle(.secondary)
                        }
                        Slider(
                            value: $viewModel.alert.thresholdCents,
                            in: -5...20,
                            step: 0.5
                        )
                        .onChange(of: viewModel.alert.thresholdCents) { _, _ in viewModel.saveAlert() }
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

            Section("About") {
                LabeledContent("Data Source", value: "ComEd Hourly Pricing API")
                LabeledContent("Refresh Interval", value: "~15 min (background)")
                LabeledContent("Minimum iOS", value: "16.0")
            }
        }
        .font(.caption)
        .environment(\.defaultMinListRowHeight, 28)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            notificationGranted = settings.authorizationStatus == .authorized
        }
    }
}
