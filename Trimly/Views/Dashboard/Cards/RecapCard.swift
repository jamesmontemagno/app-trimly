import SwiftUI

struct RecapCard: View {
    @EnvironmentObject private var dataManager: DataManager
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var period: WeightInsights.RecapPeriod = .week
    @State private var showingComparison = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            let title = Text(L10n.Insights.recapTitle).font(.headline).accessibilityAddTraits(.isHeader)
            let picker = Picker(String(localized: L10n.Insights.recapTitle), selection: $period) {
                Text(L10n.Insights.weekly).tag(WeightInsights.RecapPeriod.week)
                Text(L10n.Insights.monthly).tag(WeightInsights.RecapPeriod.month)
            }
            .accessibilityLabel(Text(L10n.Insights.recapTitle))
            if typeSize.isAccessibilitySize {
                title
                picker.pickerStyle(.menu)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack { title; Spacer(); picker.frame(width: 276) }
                    VStack(alignment: .leading, spacing: 12) { title; picker }
                }
                .pickerStyle(.segmented)
            }
            if let comparison = WeightInsights.recap(dailyWeights: dataManager.getDailyWeights(), period: period) {
                PeriodComparisonSummary(comparison: comparison)
            }
            Text(L10n.Insights.recapExplanation).font(.caption).foregroundStyle(Color.cardCaption)
            Button(String(localized: L10n.Insights.comparePeriods)) { showingComparison = true }
                .frame(minHeight: 44)
                .accessibilityLabel(Text(L10n.Insights.comparePeriods))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .sheet(isPresented: $showingComparison) { PeriodComparisonView() }
    }
}
