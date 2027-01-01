//
//  AchievementsView.swift
//  My Weight
//
//  Created by Trimly on 11/29/25.
//

import SwiftUI
import Combine
import Foundation

struct AchievementsView: View {
	@EnvironmentObject var dataManager: DataManager
	@EnvironmentObject var storeManager: StoreManager
	@EnvironmentObject var achievementService: AchievementService
	@State private var selectedSnapshot: AchievementSnapshot?
	@State private var showingAddEntry = false
	@State private var showingPaywall = false
	
	var body: some View {
		NavigationStack {
			let groups = groupedSnapshots
			AdaptivePage(separatesTabletop: groups.count > 1) { space in
				VStack(alignment: .leading, spacing: 24) {
					if space.pane != .lower {
						unlockProgressCard.frame(width: space.headingWidth)
					}
					let visible = space.pane == .upper ? groups.prefix(1) : groups.dropFirst(space.pane == .lower ? 1 : 0)
					ForEach(visible) { group in
						category(group, in: space)
					}
					if space.pane != .upper && hasPremiumLock && !storeManager.isPro {
						premiumUpsellHint.frame(width: space.headingWidth)
					}
				}
			}
			.navigationTitle(Text(L10n.Achievements.navigationTitle))
			.toolbar {
				AddWeightToolbarItem(isPresented: $showingAddEntry)
				ToolbarItem(placement: .navigation) {
					Button(action: refresh) { Label(L10n.Common.refresh, systemImage: "arrow.clockwise") }
						.accessibilityLabel(Text(L10n.Common.refresh))
						.accessibilityHint(Text(L10n.Accessibility.recalculateAchievements))
				}
			}
			.sheet(isPresented: $showingAddEntry) {
				AddWeightEntryView()
			}
			.sheet(isPresented: $showingPaywall) {
				PaywallView()
			}
			.onAppear(perform: refresh)
			.onChange(of: dataManager.dataRevision) { _, _ in
				refresh()
			}
			.onChange(of: storeManager.isPro) { _, _ in
				refresh()
			}
			.sheet(item: $selectedSnapshot) { snapshot in
				AchievementExplanationSheet(
					snapshot: snapshot,
					diagnostics: achievementService.diagnostics
				)
			}
		}
	}
	
	@ScaledMetric private var minimumCardWidth: CGFloat = 260

	private func category(_ group: AchievementCategoryGroup, in space: PageSpace) -> some View {
		let grid: [GridItem]
		if let columns = space.columns, columns.isDivided {
			grid = [GridItem(.fixed(columns.leading), spacing: columns.gap), GridItem(.fixed(columns.trailing))]
		} else {
			let capacity = max(1, Int((space.width + 16) / (minimumCardWidth + 16)))
			let count = min(group.snapshots.count, capacity)
			grid = Array(repeating: GridItem(.flexible(), spacing: 16), count: count)
		}
		return VStack(alignment: .leading, spacing: 12) {
			VStack(alignment: .leading, spacing: 4) {
				Text(group.category.title).font(.title3.bold())
				Text(L10n.Achievements.unlockedProgress(group.snapshots.filter(\.isUnlocked).count, group.snapshots.count))
					.font(.subheadline).foregroundStyle(Color.cardCaption)
			}
			.frame(width: space.headingWidth, alignment: .leading)
			.accessibilityElement(children: .combine)
			.accessibilityAddTraits(.isHeader)
			LazyVGrid(columns: grid, alignment: .leading, spacing: 16) {
				ForEach(group.snapshots) { snapshot in
					AchievementCard(snapshot: snapshot, diagnostics: achievementService.diagnostics) {
						if snapshot.requiresPro { showingPaywall = true }
						else { selectedSnapshot = snapshot }
					}
				}
			}
		}
	}

	private var groupedSnapshots: [AchievementCategoryGroup] {
		let groups = Dictionary(grouping: achievementService.snapshots) { $0.descriptor.category }
		return AchievementCategory.allCases.compactMap { category in
			guard let snapshots = groups[category], !snapshots.isEmpty else { return nil }
			return AchievementCategoryGroup(category: category, snapshots: snapshots)
		}
	}
	
	private var hasPremiumLock: Bool {
		achievementService.snapshots.contains { $0.requiresPro }
	}
	
	private var unlockedCount: Int {
		achievementService.snapshots.filter { $0.isUnlocked }.count
	}
	
	private var totalCount: Int {
		achievementService.snapshots.count
	}
	
	private var unlockProgressCard: some View {
		HStack(spacing: 16) {
			// Trophy icon
			ZStack {
				Circle()
					.fill(.yellow.opacity(0.15))
					.frame(width: 60, height: 60)
				Image(systemName: "trophy.fill")
					.font(.system(size: 28))
					.symbolRenderingMode(.hierarchical)
					.foregroundStyle(.yellow)
			}
			.accessibilityHidden(true)
			
			VStack(alignment: .leading, spacing: 4) {
				Text(L10n.Achievements.unlockedProgress(unlockedCount, totalCount))
					.font(.headline)
				
				ProgressView(value: totalCount > 0 ? Double(unlockedCount) / Double(totalCount) : 0) {
					Text(L10n.Achievements.progressLabel)
				}
				.tint(.yellow)
				
				Text(L10n.Achievements.keepGoingHint)
					.font(.caption)
					.foregroundStyle(Color.cardCaption)
			}
		}
		.padding()
		.frame(maxWidth: .infinity, alignment: .leading)
		.background(.thinMaterial)
		.clipShape(RoundedRectangle(cornerRadius: 16))
		.accessibilityElement(children: .combine)
		.accessibilityLabel(String(localized: L10n.Accessibility.achievementProgress))
		.accessibilityValue(String(localized: L10n.Accessibility.achievementProgressValue(unlockedCount, totalCount)))
	}
	
	private var premiumUpsellHint: some View {
		HStack(alignment: .top, spacing: 12) {
			Image(systemName: "star.fill")
				.foregroundStyle(.yellow)
				.accessibilityHidden(true)
			Text(L10n.Achievements.sectionPremiumHint)
				.font(.callout)
				.foregroundStyle(Color.cardCaption)
		}
		.padding()
		.frame(maxWidth: .infinity, alignment: .leading)
		.background(.thinMaterial)
		.clipShape(RoundedRectangle(cornerRadius: 16))
		.contentShape(RoundedRectangle(cornerRadius: 16))
		.onTapGesture {
			showingPaywall = true
		}
		.accessibilityElement(children: .combine)
		.accessibilityHint(String(localized: L10n.Accessibility.opensMyWeightPro))
		.accessibilityAddTraits(.isButton)
	}
	
	private func refresh() {
		achievementService.refresh(
			using: dataManager, isPro: storeManager.isPro,
			celebrateUnlocks: dataManager.lastChangeAllowsCelebration
		)
	}
}

private struct AchievementCard: View {
	let snapshot: AchievementSnapshot
	let diagnostics: AchievementDiagnostics?
	var onInspect: (() -> Void)? = nil
	
	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			HStack(alignment: .top) {
				Label {
					Text(snapshot.descriptor.title)
						.font(.headline)
				} icon: {
					Image(systemName: snapshot.descriptor.iconName)
						.symbolRenderingMode(.hierarchical)
						.accessibilityHidden(true)
				}
				Spacer()
				badgeStack
			}
			if snapshot.requiresPro {
				Text(L10n.Achievements.proUnlockLine)
					.font(.subheadline)
					.foregroundStyle(Color.cardCaption)
			} else {
				Text(snapshot.descriptor.detail)
					.font(.subheadline)
					.foregroundStyle(Color.cardCaption)
				if !snapshot.isUnlocked {
					if let detailedProgress = detailedProgressText {
						Text(detailedProgress)
							.font(.caption)
							.foregroundStyle(Color.cardCaption)
					}
					ProgressView(value: min(max(snapshot.progressValue, 0), 1)) {
						HStack {
							Text(L10n.Achievements.lockedBadge)
							Spacer()
							Text(progressDisplay).monospacedDigit()
						}
						.font(.caption)
						.foregroundStyle(Color.cardCaption)
					}
				} else if let unlockedDate = snapshot.model.unlockedAt {
					Text(L10n.Achievements.unlockedDate(unlockedDate))
						.font(.caption)
						.foregroundStyle(Color.cardCaption)
				}
			}
		}
		.padding()
		.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
		.background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
		.contentShape(RoundedRectangle(cornerRadius: 16))
		.onTapGesture { onInspect?() }
		.accessibilityElement(children: .combine)
		.accessibilityLabel(accessibilityLabel)
		.accessibilityValue(accessibilityValue)
		.accessibilityHint(accessibilityHint)
		.accessibilityAddTraits(onInspect == nil ? [] : .isButton)
	}
	
	private var badgeStack: some View {
		HStack(spacing: 6) {
			if snapshot.isUnlocked {
				Image(systemName: "medal.fill")
					.symbolRenderingMode(.palette)
					.foregroundStyle(.orange, .yellow)
					.accessibilityHidden(true)
			}
			if snapshot.descriptor.isPremium {
				Text(L10n.Achievements.proBadge)
					.font(.caption.bold())
					.padding(.vertical, 4)
					.padding(.horizontal, 8)
					.background(Color.yellow.opacity(0.15))
					.clipShape(Capsule())
			}
		}
	}
	
	private var progressDisplay: String {
		let percent = Int(snapshot.progressValue * 100)
		return "\(percent)%"
	}
	
	private var accessibilityLabel: String {
		var components = [
			String(localized: snapshot.descriptor.title),
			String(localized: snapshot.isUnlocked ? L10n.Accessibility.unlocked : L10n.Achievements.lockedBadge)
		]
		if snapshot.descriptor.isPremium {
			components.append(String(localized: L10n.Achievements.proBadge))
		}
		return components.joined(separator: ", ")
	}
	
	private var accessibilityValue: String {
		if snapshot.requiresPro {
			return String(localized: L10n.Achievements.proUnlockLine)
		}
		if snapshot.isUnlocked {
			if let unlockedDate = snapshot.model.unlockedAt {
				return String(localized: L10n.Achievements.unlockedDate(unlockedDate))
			}
			return String(localized: L10n.Accessibility.unlocked)
		}
		return detailedProgressText ?? progressDisplay
	}
	
	private var accessibilityHint: String {
		if snapshot.requiresPro {
			return String(localized: L10n.Accessibility.opensMyWeightPro)
		}
		return onInspect == nil ? "" : String(localized: L10n.CoreFeatures.achievementDetails)
	}
	
	/// Provides detailed progress text based on achievement type and current status
	private var detailedProgressText: String? {
		guard let diag = diagnostics else { return nil }
		switch snapshot.descriptor.metric {
		case .totalEntries(let target):
			return String(localized: L10n.Achievements.progressEntries(diag.totalEntries, target))
		case .uniqueDays(let target):
			return String(localized: L10n.Achievements.progressUniqueDays(diag.uniqueDayCount, target))
		case .streakDays(let target):
			return String(localized: L10n.Achievements.progressStreakDays(diag.currentStreak, target))
		case .consistency(let threshold, let minDays):
			let currentPercent = Int((diag.consistencyScore * 100).rounded())
			let targetPercent = Int((threshold * 100).rounded())
			if diag.uniqueDayCount < minDays {
				return String(localized: L10n.Achievements.progressConsistencyWithDays(
					currentPercent, targetPercent, diag.uniqueDayCount, minDays
				))
			} else {
				return String(localized: L10n.Achievements.progressConsistency(currentPercent, targetPercent))
			}
		case .goalsAchieved(let target):
			return String(localized: L10n.Achievements.progressGoals(diag.goalsAchieved, target))
		case .goalProgress:
			let currentPercent = Int(diag.goalProgressPercent.rounded())
			return String(localized: L10n.Achievements.progressGoalHalfway(currentPercent))
		case .sameWeightStreak(let days):
			return String(localized: L10n.Achievements.progressSteadyState(diag.sameWeightStreakDays, days))
		case .remindersEnabled:
			return diag.remindersEnabled
				? String(localized: L10n.Achievements.progressRemindersOn)
				: String(localized: L10n.Achievements.progressRemindersOff)
		case .reminderConsistency(let targetRatio):
			let currentPercent = Int((diag.recentReminderRatio * 100).rounded())
			let targetPercent = Int((targetRatio * 100).rounded())
			return String(localized: L10n.Achievements.progressReminderConsistency(currentPercent, targetPercent))
		}
	}
}

private struct AchievementExplanationSheet: View {
	let snapshot: AchievementSnapshot
	let diagnostics: AchievementDiagnostics?
	@Environment(\.dismiss) private var dismiss

	var body: some View {
		NavigationStack {
			ScrollView {
				VStack(alignment: .leading, spacing: 20) {
					AchievementCard(snapshot: snapshot, diagnostics: diagnostics)
					Text(L10n.CoreFeatures.achievementExplanation)
						.font(.body)
				}
				.padding()
			}
			.navigationTitle(Text(L10n.CoreFeatures.achievementDetails))
			.toolbar {
				ToolbarItem(placement: .confirmationAction) {
					Button(L10n.Common.doneButton, action: dismiss.callAsFunction)
						.accessibilityLabel(Text(L10n.Common.doneButton))
				}
			}
		}
	}
}

#if DEBUG
private struct AchievementDiagnosticsSheet: View {
	let snapshot: AchievementSnapshot
	let diagnostics: AchievementDiagnostics?
	@Environment(\.dismiss) private var dismiss

	var body: some View {
		NavigationStack {
			List {
				metricSection
				contextSection
			}
			.navigationTitle(Text(L10n.Debug.Achievements.sheetTitle))
			.toolbar {
				ToolbarItem(placement: .cancellationAction) {
					Button(L10n.Common.doneButton, action: dismiss.callAsFunction)
						.buttonStyle(.borderedProminent)
						.tint(.accentColor)
				}
			}
		}
	}

	private var metricSection: some View {
		Section(header: Text(L10n.Debug.Achievements.metricSection)) {
			LabeledContent {
				Text(progressDisplay)
			} label: {
				Text(L10n.Achievements.progressLabel)
			}
			LabeledContent {
				Text(snapshot.isUnlocked ? yesText : noText)
			} label: {
				Text(L10n.Debug.Achievements.unlockStatus)
			}
			if snapshot.requiresPro {
				Text(L10n.Debug.Achievements.requiresPro)
					.font(.caption)
					.foregroundStyle(.secondary)
			}
			ForEach(metricDetails) { detail in
				LabeledContent {
					Text(detail.value)
				} label: {
					Text(detail.title)
				}
			}
		}
	}

	private var contextSection: some View {
		Section(header: Text(L10n.Debug.Achievements.contextSection)) {
			if let diagnostics {
				LabeledContent {
					Text("\(diagnostics.totalEntries)")
				} label: {
					Text(L10n.Debug.Achievements.totalEntries)
				}
				LabeledContent {
					Text("\(diagnostics.uniqueDayCount)")
				} label: {
					Text(L10n.Debug.Achievements.uniqueDays)
				}
				LabeledContent {
					Text("\(diagnostics.currentStreak)")
				} label: {
					Text(L10n.Debug.Achievements.currentStreak)
				}
				LabeledContent {
					Text(percentString(diagnostics.consistencyScore))
				} label: {
					Text(L10n.Debug.Achievements.consistencyScore)
				}
				LabeledContent {
					Text("\(diagnostics.goalsAchieved)")
				} label: {
					Text(L10n.Debug.Achievements.goalsAchieved)
				}
				LabeledContent {
					Text(diagnostics.remindersEnabled ? yesText : noText)
				} label: {
					Text(L10n.Debug.Achievements.remindersEnabled)
				}
				LabeledContent {
					Text(percentString(diagnostics.recentReminderRatio))
				} label: {
					Text(L10n.Debug.Achievements.reminderRatio)
				}
				LabeledContent {
					Text(diagnostics.evaluatedAt.formatted(date: .abbreviated, time: .shortened))
				} label: {
					Text(L10n.Debug.Achievements.evaluatedAt)
				}
			} else {
				Text(L10n.Debug.Achievements.noDiagnostics)
			}
		}
	}

	private var progressDisplay: String {
		"\(Int(snapshot.progressValue * 100))%"
	}

	private var metricDetails: [MetricDetail] {
		switch snapshot.descriptor.metric {
		case .totalEntries(let target):
			return [MetricDetail(title: L10n.Debug.Achievements.targetValue, value: "\(target)")]
		case .uniqueDays(let target):
			return [MetricDetail(title: L10n.Debug.Achievements.targetUniqueDays, value: "\(target)")]
		case .streakDays(let target):
			return [MetricDetail(title: L10n.Debug.Achievements.targetStreakDays, value: "\(target)")]
		case .consistency(let threshold, let minDays):
			return [
				MetricDetail(title: L10n.Debug.Achievements.consistencyThreshold, value: percentString(threshold)),
				MetricDetail(title: "Min Days", value: "\(minDays)")
			]
		case .goalsAchieved(let target):
			return [MetricDetail(title: L10n.Debug.Achievements.targetGoals, value: "\(target)")]
		case .goalProgress(let threshold):
			return [MetricDetail(title: "Goal Progress Threshold", value: "\(Int(threshold))%")]
		case .sameWeightStreak(let days):
			return [MetricDetail(title: "Same Weight Days", value: "\(days)")]
		case .remindersEnabled:
			return [MetricDetail(title: L10n.Debug.Achievements.remindersRequired, value: yesText)]
		case .reminderConsistency(let ratio):
			return [MetricDetail(title: L10n.Debug.Achievements.reminderRatioTarget, value: percentString(ratio))]
		}
	}

	private func percentString(_ value: Double) -> String {
		let percent = Int((value * 100).rounded())
		return "\(percent)%"
	}

	private var yesText: String { String(localized: L10n.Common.booleanYes) }
	private var noText: String { String(localized: L10n.Common.booleanNo) }

	private struct MetricDetail: Identifiable {
		let id = UUID()
		let title: LocalizedStringResource
		let value: String
	}
}
#endif

private struct AchievementCategoryGroup: Identifiable {
	let category: AchievementCategory
	let snapshots: [AchievementSnapshot]
	var id: AchievementCategory { category }
}

#Preview {
	NavigationStack {
		AchievementsView()
			.environmentObject(DataManager(inMemory: true))
			.environmentObject(StoreManager())
			.environmentObject(AchievementService())
	}
}
