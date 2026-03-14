import SwiftUI
import BackgroundTasks

@main
struct ComedPricingApp: App {
    var body: some Scene {
        WindowGroup {
            DashboardView()
        }
        .backgroundTask(.appRefresh(BackgroundRefreshService.taskIdentifier)) {
            await BackgroundRefreshService.shared.handleRefreshAsync()
        }
    }
}
