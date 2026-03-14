import SwiftUI
import Charts

struct HourlyChartView: View {
    let dayPrices: [PricePoint]
    let threshold: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Last 12 Hours")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
                .padding(.horizontal)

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
                        .opacity(0.85)
                    )
                    .cornerRadius(2)
                }

                RuleMark(y: .value("Threshold", threshold))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3]))
                    .foregroundStyle(.orange.opacity(0.7))
                    .annotation(position: .top, alignment: .trailing) {
                        Text("Alert: \(String(format: "%.1f", threshold))¢")
                            .font(.caption2)
                            .foregroundStyle(.orange.opacity(0.8))
                    }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .hour, count: 2)) { value in
                    if let date = value.as(Date.self) {
                        AxisValueLabel {
                            Text(date.hourLabel)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.4))
                }
            }
            .chartYAxis {
                AxisMarks(values: .stride(by: 5)) { value in
                    if let cents = value.as(Double.self) {
                        AxisValueLabel {
                            Text(String(format: "%.0f¢", cents))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.4))
                }
            }
            .frame(height: 160)
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
        .padding(.top, 12)
    }
}
