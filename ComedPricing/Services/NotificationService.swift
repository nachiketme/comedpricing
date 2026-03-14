import Foundation
import UserNotifications

class NotificationService {
    static let shared = NotificationService()

    private let categoryID = "PRICE_ALERT"
    private let cooldownSeconds: TimeInterval = 900  // 15 minutes between notifications

    func requestAuthorization() async {
        try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])
    }

    func sendPriceDropNotification(price: Double, threshold: Double) {
        guard !isCoolingDown() else { return }

        let content = UNMutableNotificationContent()
        content.title = "Low Electricity Price"
        content.body = String(format: "ComEd price is now %.1f¢/kWh (threshold: %.1f¢)", price, threshold)
        content.sound = .default
        content.categoryIdentifier = categoryID

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request)
        UserDefaults.standard.set(Date(), forKey: "lastPriceNotificationDate")
    }

    func sendTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Test Alert"
        content.body = "Price alerts are working correctly."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: "test-\(UUID().uuidString)", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    func cancelPendingPriceNotifications() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [categoryID])
    }

    // MARK: - Private

    private func isCoolingDown() -> Bool {
        guard let last = UserDefaults.standard.object(forKey: "lastPriceNotificationDate") as? Date else {
            return false
        }
        return Date().timeIntervalSince(last) < cooldownSeconds
    }
}
