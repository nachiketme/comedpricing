import Foundation
import UserNotifications

class NotificationService {
    static let shared = NotificationService()

    static let chargeActionID  = "CHARGE_NOW"
    static let stopActionID    = "STOP_CHARGING"
    private static let chargeCategoryID = "CHARGE_PROMPT"
    private static let stopCategoryID   = "STOP_PROMPT"

    private let cooldownSeconds: TimeInterval = 900

    func requestAuthorization() async {
        try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])
        registerCategories()
    }

    // Called when price drops below threshold
    func sendPriceDropNotification(price: Double, threshold: Double) {
        guard !isCoolingDown() else { return }

        let content = UNMutableNotificationContent()
        content.sound = .default

        if TeslaAuthService.shared.isConnected {
            content.title = "Low Electricity Price"
            content.body  = String(format: "ComEd is %.1f¢/kWh — Good time to charge your EV. Start charging?", price)
            content.categoryIdentifier = Self.chargeCategoryID
        } else {
            content.title = "Low Electricity Price"
            content.body  = String(format: "ComEd price is now %.1f¢/kWh (threshold: %.1f¢)", price, threshold)
        }

        send(content)
        UserDefaults.standard.set(Date(), forKey: "lastPriceNotificationDate")
    }

    // Called when price rises to high and Tesla is connected
    func sendHighPriceNotification(price: Double) {
        guard TeslaAuthService.shared.isConnected else { return }

        let content = UNMutableNotificationContent()
        content.title = "High Electricity Price"
        content.body  = String(format: "ComEd is %.1f¢/kWh — Stop charging to save money?", price)
        content.sound = .default
        content.categoryIdentifier = Self.stopCategoryID
        send(content)
    }

    func sendTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Test Alert"
        content.body  = "Price alerts are working correctly."
        content.sound = .default
        send(content)
    }

    // MARK: - Private

    private func registerCategories() {
        let chargeAction = UNNotificationAction(
            identifier: Self.chargeActionID,
            title: "Charge Now",
            options: []
        )
        let stopAction = UNNotificationAction(
            identifier: Self.stopActionID,
            title: "Stop Charging",
            options: []
        )
        let dismiss = UNNotificationAction(
            identifier: "DISMISS",
            title: "Not Now",
            options: [.destructive]
        )

        let chargeCategory = UNNotificationCategory(
            identifier: Self.chargeCategoryID,
            actions: [chargeAction, dismiss],
            intentIdentifiers: []
        )
        let stopCategory = UNNotificationCategory(
            identifier: Self.stopCategoryID,
            actions: [stopAction, dismiss],
            intentIdentifiers: []
        )

        UNUserNotificationCenter.current().setNotificationCategories([chargeCategory, stopCategory])
    }

    private func send(_ content: UNMutableNotificationContent) {
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    private func isCoolingDown() -> Bool {
        guard let last = UserDefaults.standard.object(forKey: "lastPriceNotificationDate") as? Date else {
            return false
        }
        return Date().timeIntervalSince(last) < cooldownSeconds
    }
}
