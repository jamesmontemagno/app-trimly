//
//  DashboardView.swift
//  My Weight
//
//  Created by Trimly on 11/19/2025.
//

import SwiftUI
import Charts

struct DashboardView: View {
	@EnvironmentObject var dataManager: DataManager
	@EnvironmentObject var celebrationService: CelebrationService
	@EnvironmentObject private var deviceSettings: DeviceSettingsStore
	@Environment(\.scenePhase) private var scenePhase
	@StateObject private var plateauService = PlateauDetectionService()
	@State private var showingAddEntry = false
	@State private var recentlySyncedToHealthKit = false
	@State private var recentlySyncedFromICloud = false
	@State private var showingConsistencyInfo = false
	@State private var showingCustomization = false
	@State private var showingShareCheckIn = false
	let onShowCharts: () -> Void

	init(onShowCharts: @escaping () -> Void = {}) {
		self.onShowCharts = onShowCharts
	}
	
	var body: some View {
		NavigationStack {
			let days = visibleLoggingDays
			let settings = deviceSettings.presentation
			let items = DashboardItems(presentation: settings, showsConsistency: days >= 7,
									   showsPlateau: plateauService.currentPlateau != nil)
			let empty = days == 0 && !settings.hideWeights && !settings.dashboardCards.isEmpty
			AdaptivePage(separatesTabletop: !empty && items.cards.first == .today && items.cards.count > 1) { space in
				if empty {
					ContentUnavailableView {
						Label(dataManager.hasAnyEntries() ? L10n.EntryFeatures.noMatches : L10n.Dashboard.noEntries,
							  systemImage: "scalemass")
					} description: {
						if dataManager.isAwaitingInitialCloudSync { Text(L10n.Dashboard.icloudSyncLoading) }
					} actions: {
						Button(L10n.Common.addWeight) { showingAddEntry = true }
							.buttonStyle(.borderedProminent)
							.controlSize(.large)
							.accessibilityLabel(Text(L10n.Common.addWeight))
					}
					.frame(width: space.headingWidth)
					.frame(maxWidth: .infinity, minHeight: max(0, space.height - 32), alignment: .leading)
				} else {
					cards(items, in: space)
				}
			}
			.navigationTitle(Text(L10n.Dashboard.navigationTitle))
			.toolbar {
				AddWeightToolbarItem(isPresented: $showingAddEntry)
				ToolbarItem(placement: .automatic) {
					Button { showingCustomization = true } label: {
						Label(L10n.Insights.customize, systemImage: "slider.horizontal.3")
					}
					.accessibilityLabel(Text(L10n.Insights.customize))
				}
				ToolbarItem(placement: .automatic) {
					Button { showingShareCheckIn = true } label: {
						Label(L10n.Portability.shareCheckIn, systemImage: "square.and.arrow.up")
					}
					.accessibilityLabel(Text(L10n.Portability.shareCheckIn))
				}
			}
			.sheet(isPresented: $showingCustomization) { PresentationSettingsView() }
			.sheet(isPresented: $showingShareCheckIn) { ShareCheckInView() }
			.sheet(isPresented: $showingAddEntry, onDismiss: {
				if let latest = todayEntries?.max(by: { $0.timestamp < $1.timestamp }), latest.source == .healthKit {
					recentlySyncedToHealthKit = true
					DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
						recentlySyncedToHealthKit = false
					}
				}
			}) {
				AddWeightEntryView()
			}
			.onAppear {
				handleInitialCloudSyncState()
				plateauService.checkForPlateau(dataManager: dataManager)
			}
			.onChange(of: dataManager.hasFinishedInitialCloudSync) { _, _ in
				handleInitialCloudSyncState()
			}
			.onChange(of: dataManager.dataRevision) { _, _ in
				plateauService.checkForPlateau(dataManager: dataManager)
			}
			.onChange(of: scenePhase) { _, phase in
				if phase == .active { plateauService.checkForPlateau(dataManager: dataManager) }
			}
		}
	}
	
	// MARK: - Helpers

	private func cards(_ items: DashboardItems, in space: PageSpace) -> some View {
		let spacing: CGFloat = space.columns == nil && space.pane == .whole ? 24 : 16
		return VStack(alignment: .leading, spacing: spacing) {
			if deviceSettings.presentation.hideWeights && space.pane != .lower {
				Text(L10n.Portability.hideWeightsHint)
					.font(.callout).foregroundStyle(.secondary)
					.frame(maxWidth: space.headingWidth, alignment: .leading)
			}
			if items.cards.isEmpty {
				Text(deviceSettings.presentation.dashboardCards.isEmpty ? L10n.Insights.noCards : L10n.Dashboard.notEnoughData)
					.foregroundStyle(.secondary)
					.frame(maxWidth: space.headingWidth, alignment: .leading)
			}
			CardRows(space: space, spacing: spacing) {
				ForEach(items.cards(in: space.pane)) { card in
					if deviceSettings.presentation.hideWeights && card != .consistency {
						privacyPlaceholder(for: card)
					} else if card == .today && items.groupsProgress {
						VStack(spacing: spacing) {
							dashboardCard(.today, in: space)
							dashboardCard(.progress, in: space)
						}
					} else {
						dashboardCard(card, in: space)
					}
				}
			}
		}
	}

	@ViewBuilder
	private func dashboardCard(_ card: DashboardCard, in space: PageSpace) -> some View {
		let expanded = space.columns != nil || space.pane != .whole || (space.width >= 540 && space.height >= 440)
		switch card {
		case .today:
			TodayWeightCard(currentWeight: dataManager.getCurrentVisibleWeight(), todayEntries: todayEntries,
							recentlySyncedFromICloud: recentlySyncedFromICloud, recentlySyncedToHealthKit: recentlySyncedToHealthKit,
							expanded: expanded, shortPane: space.height < 440)
		case .progress:
			let goal = dataManager.fetchActiveGoal()
			ProgressSummaryCard(goal: goal, currentWeight: dataManager.getCurrentVisibleWeight(),
								startWeight: goal?.startingWeightKg ?? dataManager.getStartVisibleWeight(), expanded: expanded)
		case .sparkline:
			MiniSparklineCard(last7DaysData: last7DaysData, onTap: onShowCharts, expanded: expanded)
		case .consistency:
			ConsistencyScoreCard(showingInfo: $showingConsistencyInfo, score: dataManager.getConsistencyScore())
				.alert(String(localized: L10n.Dashboard.consistencyScoreAlertTitle), isPresented: $showingConsistencyInfo) {
					Button(String(localized: L10n.Common.okButton), role: .cancel) {}
				} message: { consistencyInfoMessage(dataManager: dataManager) }
		case .trend:
			let recent = dataManager.getDailyWeights().filter {
				$0.date >= (Calendar.current.date(byAdding: .day, value: -27, to: Calendar.current.startOfDay(for: Date())) ?? Date())
			}
			let support = WeightInsights.support(for: recent)
			if support.state == .supported {
				TrendSummaryCard(trend: WeightAnalytics.classifyTrend(dailyWeights: recent), onTap: onShowCharts)
			} else {
				VStack(alignment: .leading, spacing: 8) {
					Text(L10n.Dashboard.trendTitle).font(.headline).accessibilityAddTraits(.isHeader)
					InsightSupportView(support: support)
				}
				.frame(maxWidth: .infinity, alignment: .leading)
				.padding().background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
			}
		case .calendar:
			MonthlyCalendarCard(weightMap: dailyDisplayWeights)
		case .plateau:
			if let plateau = plateauService.currentPlateau {
				PlateauCard(plateau: plateau, onDismiss: { plateauService.dismissPlateau() })
			}
		case .projection:
			VStack(spacing: expanded ? 16 : 24) {
				GoalPaceCard()
				if let projection = dataManager.getGoalProjection(), !isGoalAchieved {
					GoalProjectionCard(projectionDate: projection)
				}
			}
		case .recap:
			RecapCard()
		}
	}

	private func privacyPlaceholder(for card: DashboardCard) -> some View {
		VStack(alignment: .leading, spacing: 8) {
			Text(card.title).font(.headline).accessibilityAddTraits(.isHeader)
			Label(String(localized: L10n.Insights.privacyTitle), systemImage: "eye.slash")
		}
		.frame(maxWidth: .infinity, alignment: .leading)
		.padding()
		.background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
		.accessibilityElement(children: .combine)
	}
	
	private var todayEntries: [WeightEntry]? {
		let entries = dataManager.fetchEntriesForDate(Date()).filter { !$0.isHidden }
		return entries.isEmpty ? nil : entries
	}
	
	private var last7DaysData: [(date: Date, weight: Double)]? {
		let dailyWeights = dataManager.getDailyWeights()
		guard !dailyWeights.isEmpty else { return nil }
		let cutoff = Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: Date())) ?? Date()
		let last7 = dailyWeights.filter { $0.date >= cutoff && $0.date <= Date() }
		return Array(last7)
	}
	
	private var visibleLoggingDays: Int {
		let entries = dataManager.fetchAllEntries().filter { !$0.isHidden }
		return Set(entries.map { WeightEntry.normalizeDate($0.timestamp) }).count
	}
	
	private var dailyDisplayWeights: [Date: String] {
		let dailyData = dataManager.getDailyWeights()
		
		return dailyData.reduce(into: [Date: String]()) { dict, item in
			dict[item.date] = displayValue(item.weight)
		}
	}
	
	private var isGoalAchieved: Bool {
		guard let goal = dataManager.fetchActiveGoal() else {
			return false
		}
		
		return goal.completionReason == .achieved
	}
	
	private func displayValue(_ kg: Double) -> String {
		InsightFormatting.weight(kg, unit: dataManager.settings?.preferredUnit ?? .kilograms,
								 precision: dataManager.settings?.decimalPrecision ?? 1)
	}
}

/// The featured stack is a single layout item, but never moves a card across another enabled card.
struct DashboardItems {
	let cards: [DashboardCard]
	let groupsProgress: Bool

	init(presentation: DeviceSettingsStore.PresentationSettings, showsConsistency: Bool, showsPlateau: Bool) {
		var visible = presentation.dashboardCards.filter {
			switch $0 {
			case .consistency: showsConsistency
			case .plateau: showsPlateau || presentation.hideWeights
			default: true
			}
		}
		groupsProgress = !presentation.hideWeights && visible.starts(with: [.today, .progress, .sparkline])
		if groupsProgress { visible.remove(at: 1) }
		cards = visible
	}

	func cards(in pane: PageSpace.Pane) -> ArraySlice<DashboardCard> {
		switch pane {
		case .whole: return cards[...]
		case .upper: return cards.prefix(1)
		case .lower: return cards.dropFirst()
		}
	}
}

// MARK: - Extensions

private extension DashboardView {
	func handleInitialCloudSyncState() {
		dataManager.refreshInitialCloudSyncState()
		guard dataManager.hasFinishedInitialCloudSync else { return }
		guard dataManager.hasShownInitialCloudSyncSuccess == false else { return }
		guard dataManager.getCurrentVisibleWeight() != nil else { return }
		recentlySyncedFromICloud = true
		dataManager.markInitialCloudSyncSuccessShown()
		DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
			recentlySyncedFromICloud = false
		}
	}
}

#Preview {
	NavigationStack {
		DashboardView()
			.environmentObject(DataManager(inMemory: true))
			.environmentObject(CelebrationService())
			.environmentObject(DeviceSettingsStore())
	}
}
