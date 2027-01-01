import SwiftUI
import Charts

struct WeightChartPlot: View {
    @EnvironmentObject private var dataManager: DataManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let data: [ChartDataPoint]
    let movingAverage: [ChartDataPoint]
    let ema: [ChartDataPoint]
    let notesDays: Set<Date>
    let range: ChartRange
    let height: CGFloat
    @Binding var selectedDate: Date?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ChartSelectionSummary(point: selectedPoint, note: selectedNote, unit: unit, precision: precision) {
                selectedDate = nil
            }
            chartWithAxes
                .frame(minHeight: height, idealHeight: height, maxHeight: .infinity)
                .accessibilityLabel(Text(L10n.Charts.navigationTitle))
            if let offScaleGoal {
                Label(String(localized: offScaleGoal), systemImage: "flag.checkered")
                    .font(.caption)
                    .foregroundStyle(Color.cardCaption)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut, value: selectedDate)
    }

    @ViewBuilder
    private var chartWithAxes: some View {
        if showsAxes {
            let chart = baseChart.chartYAxis { ChartPalette.axisMarks }
            if range == .week {
                let today = Calendar.current.startOfDay(for: Date())
                let start = Calendar.current.date(byAdding: .day, value: -6, to: today) ?? today
                chart
                    .chartXScale(domain: start...today, range: .plotDimension(startPadding: 16, endPadding: 16))
                    .chartXAxis { ChartPalette.weekdays(showsGrid: true) }
            } else {
                chart.chartXAxis { ChartPalette.axisMarks }
            }
        } else {
            baseChart
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
        }
    }

    private var baseChart: some View {
        Chart {
            entryMarks
            averageMarks
            goalMarks
            selectionMarks
        }
        .chartForegroundStyleScale([
            weightLabel: weightGradient,
            maLabel: gradient(from: ChartPalette.average.opacity(0.9), to: ChartPalette.average),
            emaLabel: gradient(from: ChartPalette.ema.opacity(0.9), to: ChartPalette.ema)
        ])
        .chartLegend(.hidden)
        .chartYScale(domain: yDomain)
        .chartOverlay { proxy in
            GeometryReader { geometry in
                if let anchor = proxy.plotFrame {
                    let plotFrame = geometry[anchor]
                    ZStack {
                        if let point = selectedPoint, let x = proxy.position(forX: point.date) {
                            Rectangle()
                                .fill(ChartPalette.weight.opacity(0.08))
                                .frame(width: max(24, plotFrame.width * 0.015), height: plotFrame.height)
                                .position(x: x + plotFrame.minX, y: plotFrame.midY)
                                .allowsHitTesting(false)
                        }
                        selectionSurface { x in
                            if let date: Date = proxy.value(atX: min(max(x, 0), plotFrame.width)) {
                                selectedDate = ChartDataPoint.nearest(to: date, in: data)?.date
                            }
                        }
                        .frame(width: plotFrame.width, height: plotFrame.height)
                        .position(x: plotFrame.midX, y: plotFrame.midY)
                    }
                    .accessibilityHidden(true)
                }
            }
        }
    }

    private func selectionSurface(select: @escaping (CGFloat) -> Void) -> some View {
        #if os(iOS)
        ChartTouchSurface(select: select)
        #else
        Color.clear.contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { select($0.location.x) })
        #endif
    }

    @ChartContentBuilder
    private var entryMarks: some ChartContent {
        ForEach(data) { point in
            if data.count > 1 {
                LineMark(x: .value(dateLabel, point.date), y: .value(weightLabel, convert(point.weight)))
                    .foregroundStyle(by: .value(seriesLabel, weightLabel))
                    .interpolationMethod(.monotone)
            }
            if selectedDate != nil || data.count == 1 {
                PointMark(x: .value(dateLabel, point.date), y: .value(weightLabel, convert(point.weight)))
                    .foregroundStyle(by: .value(seriesLabel, weightLabel))
                    .symbol { pointSymbol(for: point) }
                    .accessibilityLabel(Text(point.date, format: .dateTime.day().month().year()))
                    .accessibilityValue(Text(InsightFormatting.weight(point.weight, unit: unit)))
            }
            if notesDays.contains(point.date) {
                PointMark(x: .value(dateLabel, point.date), y: .value(weightLabel, convert(point.weight)))
                    .symbol(.square)
                    .foregroundStyle(.primary)
                    .annotation(position: .top) {
                        Image(systemName: "note.text").font(.caption)
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            .accessibilityLabel(Text(L10n.Insights.notes))
                    }
            }
        }
    }

    @ChartContentBuilder
    private var averageMarks: some ChartContent {
        ForEach(movingAverage) { point in
            LineMark(x: .value(dateLabel, point.date), y: .value(maLabel, convert(point.weight)))
                .foregroundStyle(by: .value(seriesLabel, maLabel))
                .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 5]))
                .interpolationMethod(.monotone)
        }
        ForEach(ema) { point in
            LineMark(x: .value(dateLabel, point.date), y: .value(emaLabel, convert(point.weight)))
                .foregroundStyle(by: .value(seriesLabel, emaLabel))
                .lineStyle(StrokeStyle(lineWidth: 2, dash: [2, 2]))
                .interpolationMethod(.monotone)
        }
    }

    @ChartContentBuilder
    private var goalMarks: some ChartContent {
        if let target = goalTargetKg, goalFitsScale {
            RuleMark(y: .value(goalLabel, convert(target)))
                .foregroundStyle(Color.green.cardTint)
                .lineStyle(StrokeStyle(lineWidth: 2, dash: [10, 5]))
                .annotation(position: .top, alignment: .trailing) {
                    Text(L10n.Charts.goalLabel).font(.caption).foregroundStyle(Color.green.cardTint)
                }
        }
        if let goalStart, let first = data.first, let last = data.last,
           goalStart >= first.date, goalStart <= last.date {
            RuleMark(x: .value(String(localized: L10n.Insights.sinceGoal), goalStart))
                .foregroundStyle(.purple.opacity(0.6))
                .lineStyle(StrokeStyle(lineWidth: 2))
        }
    }

    @ChartContentBuilder
    private var selectionMarks: some ChartContent {
        if let point = selectedPoint {
            RuleMark(x: .value(dateLabel, point.date))
                .foregroundStyle(ChartPalette.weight.opacity(0.3))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [2]))
        }
    }

    private func pointSymbol(for point: ChartDataPoint) -> some View {
        let isSelected = point.date == selectedDate
        return Circle()
            .strokeBorder(ChartPalette.weight, lineWidth: isSelected ? 3 : 2)
            .background(Circle().fill(isSelected ? pointFillColor : ChartPalette.weightEnd))
            .frame(width: isSelected ? 24 : 12, height: isSelected ? 24 : 12)
    }

    private var unit: WeightUnit { dataManager.settings?.preferredUnit ?? .kilograms }
    private var precision: Int { dataManager.settings?.decimalPrecision ?? 1 }
    private var showsAxes: Bool { dataManager.settings?.chartMode == .analytical }

    private var goalTargetKg: Double? {
        guard let goal = dataManager.fetchActiveGoal(), goal.targetWeightKg.isFinite, goal.targetWeightKg > 0,
              convert(goal.targetWeightKg).isFinite else { return nil }
        return goal.targetWeightKg
    }

    private var goalStart: Date? { dataManager.fetchActiveGoal()?.startDate }

    private var plottedBounds: (low: Double, high: Double)? {
        let values = (data + movingAverage + ema).map { convert($0.weight) }.filter(\.isFinite)
        guard let low = values.min(), let high = values.max() else { return nil }
        return (low, high)
    }

    /// A distant target would compress every real fluctuation into a flat line, so the
    /// goal only shares the scale while it stays within one spread of the plotted data.
    private var goalFitsScale: Bool {
        guard let target = goalTargetKg, let bounds = plottedBounds else { return false }
        let goal = convert(target)
        let spread = max(bounds.high - bounds.low, 1)
        return goal >= bounds.low - spread && goal <= bounds.high + spread
    }

    private var yDomain: ClosedRange<Double> {
        guard let bounds = plottedBounds else { return 0...1 }
        let spread = max(bounds.high - bounds.low, 1)
        var lower = bounds.low - spread * 0.15
        var upper = bounds.high + spread * 0.15
        if let target = goalTargetKg, goalFitsScale {
            let goal = convert(target)
            lower = min(lower, goal - spread * 0.1)
            upper = max(upper, goal + spread * 0.1)
        }
        return lower...upper
    }

    private var offScaleGoal: LocalizedStringResource? {
        guard let target = goalTargetKg, !goalFitsScale, let bounds = plottedBounds else { return nil }
        let formatted = InsightFormatting.weight(target, unit: unit, precision: precision)
        return convert(target) < bounds.low
            ? L10n.Charts.goalBelowView(formatted)
            : L10n.Charts.goalAboveView(formatted)
    }

    private var selectedPoint: ChartDataPoint? {
        guard let selectedDate else { return nil }
        return ChartDataPoint.nearest(to: selectedDate, in: data)
    }

    private var selectedNote: String? {
        guard let point = selectedPoint else { return nil }
        let notes = dataManager.fetchEntriesForDate(point.date)
            .filter { !$0.isHidden }
            .compactMap { $0.notes?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !notes.isEmpty else { return nil }
        return notes.joined(separator: " • ")
    }

    private var weightGradient: LinearGradient { gradient(from: ChartPalette.weight, to: ChartPalette.weightEnd) }
    private func gradient(from start: Color, to end: Color) -> LinearGradient {
        LinearGradient(colors: [start, end], startPoint: .leading, endPoint: .trailing)
    }
    private var pointFillColor: Color {
        #if os(macOS)
        Color(nsColor: .windowBackgroundColor)
        #else
        Color(uiColor: .systemBackground)
        #endif
    }

    private func convert(_ kg: Double) -> Double { unit.convert(fromKg: kg) }
    private var dateLabel: String { String(localized: L10n.Insights.dateAxis) }
    private var weightLabel: String { String(localized: L10n.Charts.legendWeight) }
    private var seriesLabel: String { String(localized: L10n.Insights.seriesAxis) }
    private var maLabel: String { String(localized: L10n.Charts.legendMovingAverage) }
    private var emaLabel: String { String(localized: L10n.Charts.legendEMA) }
    private var goalLabel: String { String(localized: L10n.Charts.goalLabel) }
}

#if os(iOS)
private struct ChartTouchSurface: UIViewRepresentable {
    let select: (CGFloat) -> Void

    func makeUIView(context: Context) -> PlotView {
        let view = PlotView()
        view.addGestureRecognizer(UITapGestureRecognizer(target: view, action: #selector(PlotView.selectPoint)))
        view.addGestureRecognizer(UIPanGestureRecognizer(target: view, action: #selector(PlotView.selectPoint)))
        return view
    }

    func updateUIView(_ view: PlotView, context: Context) { view.select = select }

    final class PlotView: UIView {
        var select: ((CGFloat) -> Void)?

        // UIKit also asks about the enclosing scroll view's pan. Only constrain our own scrub.
        override func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard recognizer.view === self, let pan = recognizer as? UIPanGestureRecognizer else {
                return super.gestureRecognizerShouldBegin(recognizer)
            }
            let movement = pan.translation(in: self)
            return abs(movement.x) > abs(movement.y)
        }

        @objc func selectPoint(_ gesture: UIGestureRecognizer) {
            if gesture.state != .cancelled { select?(gesture.location(in: self).x) }
        }
    }
}
#endif
