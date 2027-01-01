import SwiftUI
import Charts

struct ChartsView: View {
    @EnvironmentObject private var dataManager: DataManager
    @EnvironmentObject private var deviceSettings: DeviceSettingsStore
    @State private var selectedRange: ChartRange = .week
    @State private var showingSettings = false
    @State private var showingAddEntry = false
    @State private var selectedDate: Date?
    @State private var showingMAInfo = false
    @State private var showingEMAInfo = false

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack {
            let hidden = deviceSettings.presentation.hideWeights
            let period = hidden ? nil : self.period
            let data = period.map(points(in:)) ?? []
            let hasHistory = !hidden && (!data.isEmpty || !allData.isEmpty)
            AdaptivePage(separatesTabletop: hasHistory) { space in
                VStack(alignment: .leading, spacing: 16) {
                    if hidden {
                        ContentUnavailableView(String(localized: L10n.Portability.hideWeights), systemImage: "eye.slash",
                                               description: Text(L10n.Portability.hideWeightsHint))
                            .frame(width: space.headingWidth)
                    } else {
                        if space.pane != .lower { header(in: space) }
                        if let period, !data.isEmpty {
                            chartSection(data: data, period: period, space: space)
                        } else if period == nil && space.pane != .lower {
                            Text(selectedRange == .sinceGoal ? L10n.Insights.noGoalRange : L10n.Insights.invalidRange)
                                .foregroundStyle(.secondary).frame(width: space.headingWidth)
                        } else if space.pane != .lower {
                            ContentUnavailableView(String(localized: L10n.Charts.noDataTitle), systemImage: "chart.xyaxis.line",
                                                   description: Text(L10n.Charts.noDataDescription))
                                .frame(width: space.headingWidth)
                                .frame(minHeight: hasHistory ? 0 : max(0, space.height - 128))
                        }
                        if space.pane != .upper && hasHistory {
                            CardRows(space: space) {
                                RecapCard()
                                GoalPaceCard()
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationTitle(Text(L10n.Charts.navigationTitle))
            .toolbar {
                AddWeightToolbarItem(isPresented: $showingAddEntry)
                ToolbarItem(placement: .automatic) {
                    Button { showingSettings = true } label: {
                        Label(L10n.Charts.settingsButton, systemImage: "slider.horizontal.3")
                    }
                    .accessibilityLabel(Text(L10n.Charts.settingsButton))
                    .accessibilityHint(Text(L10n.Accessibility.opensChartSettings))
                }
            }
            .sheet(isPresented: $showingAddEntry) { AddWeightEntryView() }
            .sheet(isPresented: $showingSettings) { ChartSettingsView() }
            .onChange(of: data.map(\.date)) { _, dates in
                if let selectedDate, !dates.contains(selectedDate) { self.selectedDate = nil }
            }
        }
        .onChange(of: selectedRange) { _, _ in selectedDate = nil }
        .alert(String(localized: L10n.Charts.maInfoTitle), isPresented: $showingMAInfo) {
            Button(String(localized: L10n.Common.okButton), role: .cancel) {}
        } message: {
            Text(L10n.Charts.maInfoDescription) + Text(verbatim: "\n\n") + Text(L10n.Insights.samplesExplanation)
        }
        .alert(String(localized: L10n.Charts.emaInfoTitle), isPresented: $showingEMAInfo) {
            Button(String(localized: L10n.Common.okButton), role: .cancel) {}
        } message: {
            Text(L10n.Charts.emaInfoDescription) + Text(verbatim: "\n\n") + Text(L10n.Insights.samplesExplanation)
        }
    }

    @ViewBuilder
    private func header(in space: PageSpace) -> some View {
        let title = Text(L10n.Insights.weightTrend).font(.headline).accessibilityAddTraits(.isHeader)
        let picker = Picker(String(localized: L10n.Charts.rangePicker), selection: $selectedRange) {
            ForEach([ChartRange.week, .month, .quarter, .year], id: \.self) { range in
                Text(range.displayName).tag(range)
            }
        }
        .frame(minHeight: 44)
        .accessibilityLabel(Text(L10n.Charts.rangePicker))

        if space.width >= 520 && !typeSize.isAccessibilitySize {
            HStack {
                title
                Spacer()
                picker.pickerStyle(.segmented)
                    .frame(width: min(420, space.columns?.trailing ?? space.width * 0.64))
            }
        } else {
            if typeSize.isAccessibilitySize { picker.pickerStyle(.menu) }
            else { picker.pickerStyle(.segmented) }
            title
        }
    }

    @ViewBuilder
    private func chartSection(data: [ChartDataPoint], period: WeightInsights.Period, space: PageSpace) -> some View {
        if let columns = space.columns, space.pane == .whole {
            let statsWidth = columns.isDivided ? columns.trailing : space.width * 0.29
            let plotWidth = space.width - columns.gap - statsWidth
            // Let the plot trade height with the legend and the selected entry, not the statistics.
            let rowHeight = data.count == 1 ? 0 : min(660, plotWidth + 64, max(0, space.height - 64))
            HStack(alignment: .top, spacing: columns.gap) {
                chartPlot(data: data, period: period, height: 240)
                    .frame(width: plotWidth)
                    .frame(minHeight: rowHeight)
                AnalyticsDashboardView(data: data, period: period)
                    .frame(width: statsWidth)
            }
            .fixedSize(horizontal: false, vertical: true)
        } else {
            if space.pane != .lower {
                let height = space.height < 440 ? max(140, space.height - 228) : min(440, max(300, space.width * 0.64))
                chartPlot(data: data, period: period, height: height)
            }
            if space.pane != .upper {
                AnalyticsDashboardView(data: data, period: period, gridWidth: space.width)
            }
        }
    }

    private func chartPlot(data: [ChartDataPoint], period: WeightInsights.Period, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            WeightChartPlot(
                data: data, movingAverage: movingAverage(in: period), ema: ema(in: period),
                notesDays: notesDays, range: selectedRange, height: height, selectedDate: $selectedDate
            )
            if dataManager.settings?.showMovingAverage == true || dataManager.settings?.showEMA == true {
                ChartLegend(
                    showMovingAverage: dataManager.settings?.showMovingAverage == true,
                    showEMA: dataManager.settings?.showEMA == true,
                    onMAInfo: { showingMAInfo = true }, onEMAInfo: { showingEMAInfo = true }
                )
            }
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var allData: [WeightInsights.DailyWeight] {
        let unit = dataManager.settings?.preferredUnit ?? .kilograms
        return dataManager.getDailyWeights().filter {
            $0.weight.isFinite && $0.weight > 0 && unit.convert(fromKg: $0.weight).isFinite && $0.date <= Date()
        }
    }

    private var period: WeightInsights.Period? {
        let today = Date()
        return selectedRange.period(
            firstDate: allData.first?.date,
            goalStart: dataManager.fetchActiveGoal()?.startDate,
            customStart: today,
            customEnd: today
        )
    }

    private var notesDays: Set<Date> {
        Set(dataManager.fetchAllEntries().filter {
            !$0.isHidden && !($0.notes?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
        }.map { WeightEntry.normalizeDate($0.timestamp) })
    }

    private func points(in period: WeightInsights.Period) -> [ChartDataPoint] {
        allData.filter { $0.date >= period.start && $0.date < period.end }
            .map { ChartDataPoint(date: $0.date, weight: $0.weight) }
    }

    private func movingAverage(in period: WeightInsights.Period) -> [ChartDataPoint] {
        guard dataManager.settings?.showMovingAverage == true else { return [] }
        return WeightAnalytics.calculateMovingAverage(dailyWeights: allData, period: dataManager.settings?.movingAveragePeriod ?? 7)
            .filter { $0.date >= period.start && $0.date < period.end }
            .map { ChartDataPoint(date: $0.date, weight: $0.value) }
    }

    private func ema(in period: WeightInsights.Period) -> [ChartDataPoint] {
        guard dataManager.settings?.showEMA == true else { return [] }
        return WeightAnalytics.calculateEMA(dailyWeights: allData, period: dataManager.settings?.emaPeriod ?? 7)
            .filter { $0.date >= period.start && $0.date < period.end }
            .map { ChartDataPoint(date: $0.date, weight: $0.value) }
    }
}

#Preview {
    ChartsView().environmentObject(DataManager(inMemory: true)).environmentObject(DeviceSettingsStore())
}
