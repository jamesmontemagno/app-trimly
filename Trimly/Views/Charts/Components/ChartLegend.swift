//
//  ChartLegend.swift
//  My Weight
//
//  Created by Trimly on 12/7/2025.
//

import Charts
import SwiftUI

struct ChartLegend: View {
	let showMovingAverage: Bool
	let showEMA: Bool
	let onMAInfo: () -> Void
	let onEMAInfo: () -> Void
	
	var body: some View {
		ViewThatFits(in: .horizontal) {
			HStack(spacing: 12) { items }
			VStack(alignment: .leading, spacing: 8) { items }
		}
		.font(.caption)
		.frame(maxWidth: .infinity, alignment: .leading)
	}

	private var items: some View {
		Group {
			LegendItem(color: ChartPalette.weight, label: String(localized: L10n.Charts.legendWeight), style: .solid)
			
			if showMovingAverage {
				legendItemWithInfo(
					color: ChartPalette.average,
					label: String(localized: L10n.Charts.legendMovingAverage),
					style: .dashed,
					onInfo: onMAInfo
				)
			}
			
			if showEMA {
				legendItemWithInfo(
					color: ChartPalette.ema,
					label: String(localized: L10n.Charts.legendEMA),
					style: .dotted,
					onInfo: onEMAInfo
				)
			}
		}
	}
	
	private func legendItemWithInfo(color: Color, label: String, style: LineStyle, onInfo: @escaping () -> Void) -> some View {
		HStack(spacing: 6) {
			LegendItem(color: color, label: label, style: style)
			Button(action: onInfo) {
				Image(systemName: "info.circle")
					.font(.caption)
					.foregroundStyle(Color.accentColor.cardTint)
					.frame(minWidth: 44, minHeight: 44)
			}
			.accessibilityLabel(Text(label))
			.accessibilityHint(Text(L10n.Charts.legendInfoHint))
		}
	}
}

enum ChartPalette {
	static let weight = Color(red: 0.31, green: 0.55, blue: 1.0).cardTint
	static let weightEnd = Color(red: 0.29, green: 0.78, blue: 1.0).cardTint
	static let average = Color(red: 0.99, green: 0.64, blue: 0.32).cardTint
	static let ema = Color(red: 0.74, green: 0.54, blue: 0.96).cardTint

	@AxisContentBuilder
	static func weekdays(showsGrid: Bool) -> some AxisContent {
		AxisMarks(preset: .aligned, values: .stride(by: .day)) { value in
			if showsGrid {
				AxisGridLine()
				AxisTick()
			}
			let endpoint = value.index == 0 || value.index == value.count - 1
			AxisValueLabel(anchor: .top, collisionResolution: .greedy(priority: endpoint ? 1 : 0, minimumSpacing: 4)) {
				if let date = value.as(Date.self) {
					Text(date, format: .dateTime.weekday(.abbreviated))
						.fixedSize().foregroundStyle(Color.cardCaption)
				}
			}
		}
	}

	@AxisContentBuilder
	static var axisMarks: some AxisContent {
		AxisMarks { _ in
			AxisGridLine()
			AxisValueLabel().foregroundStyle(Color.cardCaption)
		}
	}
}
