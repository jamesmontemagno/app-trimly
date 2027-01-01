//
//  MiniSparklineCard.swift
//  My Weight
//
//  Created by Trimly on 12/7/2025.
//

import SwiftUI
import Charts

struct MiniSparklineCard: View {
	@EnvironmentObject private var dataManager: DataManager
	let last7DaysData: [(date: Date, weight: Double)]?
	let onTap: () -> Void
	var expanded = false

	private var unit: WeightUnit { dataManager.settings?.preferredUnit ?? .kilograms }
	private var precision: Int { dataManager.settings?.decimalPrecision ?? 1 }

	private var change: String? {
		guard let first = last7DaysData?.first, let last = last7DaysData?.last, first.date != last.date else { return nil }
		return InsightFormatting.weight(last.weight - first.weight, unit: unit, precision: precision, signed: true)
	}

	var body: some View {
		Button(action: onTap) {
			VStack(alignment: .leading, spacing: expanded ? 16 : 8) {
				HStack(alignment: .firstTextBaseline, spacing: 6) {
					Text(L10n.Dashboard.lastSevenDays)
						.font(expanded ? .headline : .subheadline)
					if expanded { Spacer() }
					Image(systemName: "arrow.up.right.square")
						.font(expanded ? .body : .caption2)
						.accessibilityHidden(true)
				}
				.foregroundStyle(expanded ? Color.primary : Color.cardCaption)

				if let data = last7DaysData, !data.isEmpty {
					if expanded, let change {
						HStack(alignment: .firstTextBaseline) {
							Text(change).font(.title2.bold()).monospacedDigit()
							Text(L10n.Charts.statPeriodChange).font(.subheadline).foregroundStyle(Color.cardCaption)
						}
					}
					plot(data)
						.frame(minHeight: 80, idealHeight: expanded ? 180 : 80, maxHeight: expanded ? .infinity : 80)
				} else {
					Text(L10n.Dashboard.notEnoughData)
						.font(.callout).foregroundStyle(Color.cardCaption)
						.frame(maxWidth: .infinity, minHeight: 80, maxHeight: .infinity)
				}
			}
			.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
			.padding()
			.background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
		}
		.buttonStyle(.plain)
		.accessibilityLabel(Text(L10n.Dashboard.lastSevenDays))
		.accessibilityValue(accessibleSummary)
		.accessibilityHint(Text(L10n.Accessibility.opensCharts))
	}

	private var accessibleSummary: Text {
		if let change { return Text(L10n.Charts.statPeriodChange) + Text(verbatim: " " + change) }
		if let last = last7DaysData?.last { return Text(InsightFormatting.weight(last.weight, unit: unit, precision: precision)) }
		return Text(L10n.Dashboard.notEnoughData)
	}

	@ViewBuilder
	private func plot(_ data: [(date: Date, weight: Double)]) -> some View {
		let domain = sparklineYDomain(for: data)
		let dateLabel = String(localized: L10n.Insights.dateAxis)
		let weightLabel = String(localized: L10n.Charts.legendWeight)
		let chart = Chart {
			ForEach(data, id: \.date) { point in
				let value = unit.convert(fromKg: point.weight)
				if data.count > 1 {
					AreaMark(x: .value(dateLabel, point.date), yStart: .value(weightLabel, domain.lowerBound), yEnd: .value(weightLabel, value))
						.foregroundStyle(.blue.opacity(0.1).gradient)
						.interpolationMethod(.monotone)
					LineMark(x: .value(dateLabel, point.date), y: .value(weightLabel, value))
						.foregroundStyle(Color.blue.cardTint)
						.interpolationMethod(.monotone)
				}
				PointMark(x: .value(dateLabel, point.date), y: .value(weightLabel, value))
					.symbolSize(expanded && point.date == data.last?.date ? 75 : 30)
					.foregroundStyle(Color.blue.cardTint)
					.accessibilityLabel(Text(point.date, format: .dateTime.day().month()))
					.accessibilityValue(Text(InsightFormatting.weight(point.weight, unit: unit, precision: precision)))
			}
		}
		.chartYScale(domain: domain)
		if expanded, dataManager.settings?.chartMode == .analytical {
			let today = Calendar.current.startOfDay(for: Date())
			let first = Calendar.current.date(byAdding: .day, value: -6, to: today) ?? today
			chart
				.chartYAxis { ChartPalette.axisMarks }
				.chartXScale(domain: first...today, range: .plotDimension(startPadding: 16, endPadding: 16))
				.chartXAxis { ChartPalette.weekdays(showsGrid: false) }
		} else {
			chart.chartXAxis(.hidden).chartYAxis(.hidden)
		}
	}
	
	private func sparklineYDomain(for data: [(date: Date, weight: Double)]) -> ClosedRange<Double> {
		let weights = data.map { unit.convert(fromKg: $0.weight) }
		guard let minWeight = weights.min(), let maxWeight = weights.max() else {
			return 0...1
		}
		if minWeight == maxWeight {
			let padding = max(0.25, minWeight * 0.01)
			return (minWeight - padding)...(maxWeight + padding)
		}
		let padding = max((maxWeight - minWeight) * 0.1, 0.05)
		return (minWeight - padding)...(maxWeight + padding)
	}
}
