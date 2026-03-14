import SwiftUI

struct CurrentPriceCard: View {
    let pricePoint: PricePoint
    let status: PriceStatus
    let fetchedAt: Date

    private var statusColor: Color { Color.forPriceStatus(status) }

    var body: some View {
        VStack(spacing: 0) {
            // Top row: label + status badge
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("CURRENT RATE")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .tracking(0.5)
                        .foregroundStyle(.secondary)
                    Text("Updated \(fetchedAt, style: .relative) ago")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                Spacer()
                Label(status.label, systemImage: statusIcon)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(statusColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(statusColor.opacity(0.15), in: Capsule())
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)

            // Price display
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(String(format: "%.1f", pricePoint.price))
                    .font(.system(size: 84, weight: .bold, design: .rounded))
                    .foregroundStyle(statusColor)
                    .contentTransition(.numericText())
                Text("¢/kWh")
                    .font(.title2)
                    .fontWeight(.medium)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 10)

            // Bottom: full timestamp
            Text(fetchedAt.fullDateTimeLabel)
                .font(.caption)
                .foregroundStyle(.tertiary)
                .padding(.bottom, 20)
        }
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.secondarySystemBackground))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(statusColor.opacity(0.35), lineWidth: 1.5)
                }
        }
        .padding(.horizontal)
        .animation(.easeInOut, value: status)
    }

    private var statusIcon: String {
        switch status {
        case .negative: return "star.fill"
        case .low:      return "arrow.down.circle.fill"
        case .normal:   return "minus.circle.fill"
        case .high:     return "exclamationmark.triangle.fill"
        }
    }
}
