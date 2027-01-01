//
//  TodayWeightCard.swift
//  My Weight
//
//  Created by Trimly on 12/7/2025.
//

import SwiftUI

struct TodayWeightCard: View {
	@EnvironmentObject var dataManager: DataManager
	let currentWeight: Double?
	let todayEntries: [WeightEntry]?
	let recentlySyncedFromICloud: Bool
	let recentlySyncedToHealthKit: Bool
	var expanded = false
	var shortPane = false
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@ScaledMetric(relativeTo: .largeTitle) private var weightFontSize: CGFloat = 56
	
	var body: some View {
		VStack(spacing: shortPane ? 6 : 12) {
			Text(L10n.Dashboard.currentWeight)
				.font(expanded ? .headline : .subheadline)
				.foregroundStyle(expanded ? Color.primary : Color.cardCaption)
			
			if let currentWeight {
				let unit = dataManager.settings?.preferredUnit ?? .kilograms
				let number = EntryInput.display(unit.convert(fromKg: currentWeight), precision: dataManager.settings?.decimalPrecision ?? 1)
				ViewThatFits(in: .horizontal) {
					Text(verbatim: "\(number) \(unit.symbol)")
					VStack(spacing: 0) {
						Text(number).lineLimit(1).minimumScaleFactor(0.35)
						Text(unit.symbol).font(.title2.bold())
					}
				}
				.font(.system(size: weightFontSize * (expanded && !shortPane ? 1.2 : 1), weight: .bold, design: .rounded))
				.contentTransition(reduceMotion ? .identity : .numericText())
				
				if let todayEntries, !todayEntries.isEmpty {
					primaryValueIndicator(entries: todayEntries)
				}
				
				if let average = calculateSevenDayAverage() {
					let label = Text(L10n.Insights.loggingDayAverage).font(.caption).foregroundStyle(Color.cardCaption)
					let value = Text(displayValue(average)).font(.title3.weight(.semibold)).foregroundStyle(Color.blue.cardTint)
					ViewThatFits(in: .horizontal) {
						if shortPane {
							HStack(alignment: .firstTextBaseline, spacing: 12) { label; value }
						}
						VStack(spacing: 4) {
							Divider().padding(.horizontal, 40).padding(.vertical, 4)
							label
							value
						}
					}
					.padding(.top, 4)
				}
				
				if recentlySyncedFromICloud {
					SyncIndicator(type: .iCloud)
				}
				if recentlySyncedToHealthKit {
					SyncIndicator(type: .healthKit)
				}
			} else {
				Text(L10n.Dashboard.placeholder)
					.font(.system(size: weightFontSize, weight: .bold, design: .rounded))
					.foregroundStyle(Color.cardCaption)
				
				if dataManager.isAwaitingInitialCloudSync {
					Text(L10n.Dashboard.icloudSyncLoading)
						.font(.caption)
						.foregroundStyle(Color.cardCaption)
				} else {
					Text(L10n.Dashboard.noEntries)
						.font(.caption)
						.foregroundStyle(Color.cardCaption)
				}
			}
		}
		.multilineTextAlignment(.center)
		.frame(maxWidth: .infinity, maxHeight: .infinity)
		.padding()
		.background(.thinMaterial)
		.clipShape(RoundedRectangle(cornerRadius: 16))
		.accessibilityElement(children: .combine)
	}
	
	private func primaryValueIndicator(entries: [WeightEntry]) -> some View {
		Group {
			if let mode = dataManager.settings?.dailyAggregationMode {
				switch mode {
				case .latest:
					if let latest = entries.max(by: { $0.timestamp < $1.timestamp }) {
						Text(L10n.Dashboard.latestEntry(latest.timestamp.formatted(date: .omitted, time: .shortened)))
							.font(.caption)
							.foregroundStyle(Color.cardCaption)
					}
				case .average:
					Text(L10n.Dashboard.averageEntries(entries.count))
						.font(.caption)
						.foregroundStyle(Color.cardCaption)
				}
			}
		}
	}
	
	private func displayValue(_ kg: Double) -> String {
		InsightFormatting.weight(kg, unit: dataManager.settings?.preferredUnit ?? .kilograms,
								 precision: dataManager.settings?.decimalPrecision ?? 1)
	}
	
	private func calculateSevenDayAverage() -> Double? {
		let dailyWeights = dataManager.getDailyWeights()
		guard dailyWeights.count >= 7 else { return nil }
		
		let sum = dailyWeights.suffix(7).reduce(0.0) { $0 + $1.weight }
		return sum / 7
	}
	
}
