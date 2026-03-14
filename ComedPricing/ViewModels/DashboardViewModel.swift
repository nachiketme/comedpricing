import Foundation

enum LoadingState: Equatable {
    case idle
    case loading
    case error(String)
}

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var currentPrice: PricePoint?
    @Published var dayPrices: [PricePoint] = []
    @Published var loadingState: LoadingState = .idle
    @Published var alert: PriceAlert = PriceAlert()
    @Published var lastFetchedAt: Date? = nil

    private let defaults = UserDefaults.standard

    init() {
        loadAlert()
    }

    func refresh() async {
        loadingState = .loading
        do {
            async let current = PricingAPIService.shared.fetchCurrentHourAverage()
            async let day = PricingAPIService.shared.fetchDayPrices()

            let (currentResult, dayResult) = try await (current, day)
            self.currentPrice = currentResult
            self.dayPrices = dayResult
            self.lastFetchedAt = Date()
            self.loadingState = .idle

            checkAndNotify(price: currentResult.price)
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }

    func priceStatus(for price: Double) -> PriceStatus {
        PriceStatus.from(price: price, threshold: alert.thresholdCents)
    }

    func saveAlert() {
        guard let data = try? JSONEncoder().encode(alert) else { return }
        defaults.set(data, forKey: "priceAlert")
    }

    // MARK: - Private

    private func loadAlert() {
        guard
            let data = defaults.data(forKey: "priceAlert"),
            let saved = try? JSONDecoder().decode(PriceAlert.self, from: data)
        else { return }
        alert = saved
    }

    private func checkAndNotify(price: Double) {
        guard alert.isEnabled, price <= alert.thresholdCents else { return }
        NotificationService.shared.sendPriceDropNotification(
            price: price,
            threshold: alert.thresholdCents
        )
    }
}
