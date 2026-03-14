import SwiftUI

struct HourlyBreakdownView: View {
    let dayPrices: [PricePoint]
    let threshold: Double

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.05, blue: 0.12),
                    Color(red: 0.08, green: 0.10, blue: 0.20)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(dayPrices) { point in
                        PriceRowView(point: point, threshold: threshold)
                            .padding(.horizontal, 20)
                        Divider()
                            .background(.white.opacity(0.08))
                            .padding(.leading, 20)
                    }
                }
                .padding(.bottom, 32)
            }
        }
        .navigationTitle("Hourly Breakdown")
        .navigationBarTitleDisplayMode(.large)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}
