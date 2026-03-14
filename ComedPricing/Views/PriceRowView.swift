import SwiftUI

struct PriceRowView: View {
    let point: PricePoint
    let threshold: Double

    private var status: PriceStatus {
        PriceStatus.from(price: point.price, threshold: threshold)
    }

    var body: some View {
        HStack {
            Text(point.timestamp.hourLabel)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: 60, alignment: .leading)

            Spacer()

            Text(String(format: "%.1f¢", point.price))
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(Color.forPriceStatus(status))

            Text(status.label)
                .font(.caption)
                .foregroundStyle(Color.forPriceStatus(status))
                .frame(width: 65, alignment: .trailing)
        }
        .padding(.vertical, 10)
    }
}
