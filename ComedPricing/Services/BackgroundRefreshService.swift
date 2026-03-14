import Foundation
import BackgroundTasks

class BackgroundRefreshService {
    static let shared = BackgroundRefreshService()
    static let taskIdentifier = "com.comedpricing.app.refresh"

    func scheduleNextRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: Self.taskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)  // 15 minutes
        try? BGTaskScheduler.shared.submit(request)
    }

    func handleRefresh(task: BGAppRefreshTask) {
        scheduleNextRefresh()

        task.expirationHandler = {
            task.setTaskCompleted(success: false)
        }

        Task {
            await performRefresh()
            task.setTaskCompleted(success: true)
        }
    }

    func handleRefreshAsync() async {
        scheduleNextRefresh()
        await performRefresh()
    }

    // MARK: - Private

    private func performRefresh() async {
        guard let currentPoint = try? await PricingAPIService.shared.fetchCurrentHourAverage() else {
            return
        }

        let alert = loadAlert()
        guard alert.isEnabled else { return }

        let isBelow = currentPoint.price <= alert.thresholdCents

        if isBelow {
            // Notify every 15 min while price remains low (cooldown handled by NotificationService)
            NotificationService.shared.sendPriceDropNotification(
                price: currentPoint.price,
                threshold: alert.thresholdCents
            )
        }
    }

    private func loadAlert() -> PriceAlert {
        guard
            let data = UserDefaults.standard.data(forKey: "priceAlert"),
            let alert = try? JSONDecoder().decode(PriceAlert.self, from: data)
        else {
            return PriceAlert()
        }
        return alert
    }
}
