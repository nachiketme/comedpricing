import WidgetKit
import SwiftUI

// MARK: - Timeline Entry

struct PriceEntry: TimelineEntry {
    let date: Date
    let data: WidgetData?
    let error: String?

    static var placeholder: PriceEntry {
        PriceEntry(
            date: Date(),
            data: WidgetData(
                current: WidgetPricePoint(timestamp: Date(), price: 3.2),
                recent: [
                    WidgetPricePoint(timestamp: Date().addingTimeInterval(-300), price: 3.5),
                    WidgetPricePoint(timestamp: Date().addingTimeInterval(-600), price: 4.1),
                    WidgetPricePoint(timestamp: Date().addingTimeInterval(-900), price: 3.8),
                ],
                fetchedAt: Date()
            ),
            error: nil
        )
    }
}

// MARK: - Timeline Provider

struct PriceProvider: TimelineProvider {
    func placeholder(in context: Context) -> PriceEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (PriceEntry) -> Void) {
        if context.isPreview {
            completion(.placeholder)
            return
        }
        Task { @MainActor in
            let entry = await loadEntry()
            completion(entry)
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PriceEntry>) -> Void) {
        Task { @MainActor in
            let entry = await loadEntry()
            let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: Date())!
            let timeline = Timeline(entries: [entry], policy: .after(nextRefresh))
            completion(timeline)
        }
    }

    private func loadEntry() async -> PriceEntry {
        do {
            let data = try await WidgetAPIService.fetch()
            return PriceEntry(date: Date(), data: data, error: nil)
        } catch {
            return PriceEntry(date: Date(), data: nil, error: error.localizedDescription)
        }
    }
}

// MARK: - Widget Views

struct ComedWidgetEntryView: View {
    var entry: PriceEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .systemSmall:
            SmallWidgetView(entry: entry)
        case .systemMedium:
            MediumWidgetView(entry: entry)
        default:
            SmallWidgetView(entry: entry)
        }
    }
}

// MARK: Small Widget

struct SmallWidgetView: View {
    let entry: PriceEntry

    var body: some View {
        if let data = entry.data {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("ComEd")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: data.trend.symbol)
                        .font(.caption2)
                        .foregroundStyle(trendColor(data.trend))
                }

                Spacer()

                Text(String(format: "%.1f", data.current.price))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(priceColor(data.current.price))
                    .minimumScaleFactor(0.7)

                Text("¢ / kWh")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                Spacer()

                Text(data.fetchedAt, style: .time)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding(12)
            .containerBackground(.fill.tertiary, for: .widget)
        } else {
            VStack {
                Image(systemName: "wifi.slash")
                    .foregroundStyle(.secondary)
                Text("Unavailable")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .containerBackground(.fill.tertiary, for: .widget)
        }
    }
}

// MARK: Medium Widget

struct MediumWidgetView: View {
    let entry: PriceEntry

    var body: some View {
        if let data = entry.data {
            HStack(spacing: 16) {
                // Left: current price
                VStack(alignment: .leading, spacing: 4) {
                    Text("ComEd")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Text(String(format: "%.1f", data.current.price))
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .foregroundStyle(priceColor(data.current.price))
                        .minimumScaleFactor(0.7)

                    Text("¢ / kWh")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 3) {
                        Image(systemName: data.trend.symbol)
                            .font(.caption2)
                        Text(data.trend.label)
                            .font(.caption2)
                    }
                    .foregroundStyle(trendColor(data.trend))

                    Spacer()

                    Text(data.fetchedAt, style: .time)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                Divider()

                // Right: last 15 min readings
                VStack(alignment: .leading, spacing: 6) {
                    Text("LAST 15 MIN")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)

                    ForEach(Array(data.recent.enumerated()), id: \.offset) { _, point in
                        HStack {
                            Text(point.timestamp, style: .time)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .frame(width: 55, alignment: .leading)
                            Spacer()
                            Text(String(format: "%.1f¢", point.price))
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundStyle(priceColor(point.price))
                        }
                    }

                    Spacer()
                }
            }
            .padding(14)
            .containerBackground(.fill.tertiary, for: .widget)
        } else {
            VStack {
                Image(systemName: "wifi.slash")
                    .foregroundStyle(.secondary)
                Text("Failed to load price")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .containerBackground(.fill.tertiary, for: .widget)
        }
    }
}

// MARK: - Helpers

private func priceColor(_ price: Double) -> Color {
    if price < 0 { return .purple }
    if price <= 3 { return .green }
    if price <= 10 { return .primary }
    return .red
}

private func trendColor(_ trend: WidgetData.Trend) -> Color {
    switch trend {
    case .rising:  return .red
    case .falling: return .green
    case .stable:  return .secondary
    }
}

// MARK: - Widget Declaration (no @main — handled by ComedPricingWidgetBundle)

struct ComedPricingWidget: Widget {
    let kind: String = "ComedPricingWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PriceProvider()) { entry in
            ComedWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("ComEd Price")
        .description("Shows current ComEd electricity rate and last 15 min trend.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
