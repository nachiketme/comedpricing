import SwiftUI
import Charts

struct HourlyChartView: View {
    let dayPrices: [PricePoint]
    let threshold: Double

    var body: some View {
        Chart {
            ForEach(dayPrices) { point in
                BarMark(
                    x: .value("Hour", point.timestamp, unit: .hour),
                    y: .value("¢/kWh", point.price),
                    width: .fixed(4)
                )
                .foregroundStyle(
                    Color.forPriceStatus(
                        PriceStatus.from(price: point.price, threshold: threshold)
                    )
                    .opacity(0.9)
                )
                .cornerRadius(2)
            }

            RuleMark(y: .value("Threshold", threshold))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4]))
                .foregroundStyle(.orange.opacity(0.5))
                .annotation(position: .top, alignment: .trailing) {
                    Text("\(String(format: "%.1f", threshold))¢")
                        .font(.caption2)
                        .foregroundStyle(.orange.opacity(0.6))
                }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .hour, count: 2)) { value in
                if let date = value.as(Date.self) {
                    AxisValueLabel {
                        Text(date.hourLabel)
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.35))
                    }
                }
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.3))
                    .foregroundStyle(.white.opacity(0.08))
            }
        }
        .chartYAxis {
            AxisMarks(values: .stride(by: 5)) { value in
                if let cents = value.as(Double.self) {
                    AxisValueLabel {
                        Text(String(format: "%.0f¢", cents))
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.35))
                    }
                }
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.3))
                    .foregroundStyle(.white.opacity(0.08))
            }
        }
        .chartBackground { _ in Color.clear }
        .frame(height: 140)
        .padding(.horizontal, 16)
    }
}
