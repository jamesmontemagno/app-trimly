//
//  ProgressSummaryCard.swift
//  My Weight
//
//  Created by Trimly on 12/7/2025.
//

import SwiftUI
import SwiftData

struct ProgressSummaryCard: View {
	@EnvironmentObject var dataManager: DataManager
	let goal: Goal?
	let currentWeight: Double?
	let startWeight: Double?
	var expanded = false
	@Environment(\.dynamicTypeSize) private var typeSize
	
	/// Determine if user is trying to gain or lose weight based on goal
	private var isGaining: Bool {
		guard let goal, let startWeight else { return false }
		return goal.targetWeightKg > startWeight
	}
	
	var body: some View {
		VStack(spacing: 12) {
			if let goal, let currentWeight, let startWeight {
				let delta = currentWeight - startWeight
				let totalChange = goal.targetWeightKg - startWeight
				let progress = totalChange == 0 ? 0 : min(1, delta / totalChange)
				let remaining = abs(currentWeight - goal.targetWeightKg)
				ViewThatFits(in: .horizontal) {
					HStack(spacing: 12) {
						metrics(delta: delta, remaining: remaining, progress: progress)
					}
					.fixedSize(horizontal: false, vertical: true)
					VStack(alignment: .leading, spacing: 12) {
						metrics(delta: delta, remaining: remaining, progress: progress)
					}
				}
				if expanded {
					ProgressView(value: max(0, progress)).tint(.purple).accessibilityHidden(true)
				} else {
					Divider()
				}
				let stacked = typeSize.isAccessibilitySize
				let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
				layout {
					VStack(alignment: .leading, spacing: 4) {
						Text(L10n.Dashboard.progressMetaStart(displayValue(startWeight)))
						Text(L10n.Dashboard.progressMetaTarget(displayValue(goal.targetWeightKg)))
					}
					if !stacked { Spacer() }
					VStack(alignment: stacked ? .leading : .trailing, spacing: 4) {
						Text(L10n.Dashboard.progressMetaStartDate(goal.startDate.formatted(date: .abbreviated, time: .omitted)))
						Text(L10n.Dashboard.progressMetaCheckIns(countCheckIns(since: goal.startDate)))
					}
				}
				.font(.caption)
				.foregroundStyle(Color.cardCaption)
			} else {
				Text(L10n.Dashboard.setGoalPrompt)
					.font(.subheadline)
					.foregroundStyle(Color.cardCaption)
			}
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity)
		.padding()
		.background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
	}

	@ViewBuilder
	private func metrics(delta: Double, remaining: Double, progress: Double) -> some View {
		metric(L10n.Dashboard.fromStart, value: displayValue(delta), color: deltaColor(delta: delta, isGaining: isGaining))
		Divider()
		metric(L10n.Dashboard.toGoal, value: displayValue(remaining), color: .blue)
		Divider()
		metric(L10n.Dashboard.progress, value: progress.formatted(.percent.precision(.fractionLength(0)).rounded(rule: .towardZero)), color: .purple)
	}

	private func metric(_ title: LocalizedStringResource, value: String, color: Color) -> some View {
		VStack(alignment: .leading, spacing: 4) {
			Text(title).font(.caption).foregroundStyle(Color.cardCaption)
			Text(value).font(.title3.bold()).monospacedDigit().foregroundStyle(color.cardTint)
		}
		.frame(maxWidth: expanded ? .infinity : nil, alignment: .leading)
		.accessibilityElement(children: .combine)
	}

	private func displayValue(_ kg: Double) -> String {
		InsightFormatting.weight(kg, unit: dataManager.settings?.preferredUnit ?? .kilograms,
								 precision: dataManager.settings?.decimalPrecision ?? 1)
	}
	
	/// Determine the color for the delta based on goal direction
	private func deltaColor(delta: Double, isGaining: Bool) -> Color {
		if delta == 0 { return .primary }
		
		// For gaining goals: positive delta is good (green), negative is not ideal (orange)
		// For losing goals: negative delta is good (green), positive is not ideal (orange)
		if isGaining {
			return delta > 0 ? .green : .orange
		} else {
			return delta < 0 ? .green : .orange
		}
	}
	
	/// Count check-ins (weight entries) since the goal start date
	private func countCheckIns(since startDate: Date) -> Int {
		let normalizedStartDate = WeightEntry.normalizeDate(startDate)
		let descriptor = FetchDescriptor<WeightEntry>(
			predicate: #Predicate { entry in
				!entry.isHidden && entry.normalizedDate >= normalizedStartDate
			}
		)
		return (try? dataManager.modelContext.fetch(descriptor))?.count ?? 0
	}
}
