import SwiftUI

struct PriceRowView: View {
    let point: PricePoint
    let threshold: Double

    private var status: PriceStatus {
        PriceStatus.from(price: point.price, threshold: threshold)
    }

    private var color: Color { Color.forPriceStatus(status) }

    var body: some View {
        HStack {
            Text(point.timestamp.hourLabel)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.45))
                .frame(width: 60, alignment: .leading)

            Spacer()

            Text(String(format: "%.1f¢", point.price))
                .font(.subheadline).fontWeight(.semibold)
                .foregroundStyle(color)

            Text(status.label)
                .font(.caption)
                .foregroundStyle(color.opacity(0.7))
                .frame(width: 65, alignment: .trailing)
        }
        .padding(.vertical, 13)
    }
}
