import SwiftUI
import BackgroundTasks
import UIKit

@main
struct ComedPricingApp: App {
    @UIApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        WindowGroup {
            DashboardView()
        }
        .backgroundTask(.appRefresh(BackgroundRefreshService.taskIdentifier)) {
            await BackgroundRefreshService.shared.handleRefreshAsync()
        }
    }
}

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    // Show notification banner even when app is in foreground
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    // Handle notification action buttons
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        switch response.actionIdentifier {

        case NotificationService.chargeActionID:
            Task {
                do {
                    try await TeslaAPIService.shared.startCharging()
                } catch {
                    print("Start charging failed: \(error.localizedDescription)")
                }
                completionHandler()
            }

        case NotificationService.stopActionID:
            Task {
                do {
                    try await TeslaAPIService.shared.stopCharging()
                } catch {
                    print("Stop charging failed: \(error.localizedDescription)")
                }
                completionHandler()
            }

        default:
            completionHandler()
        }
    }
}
