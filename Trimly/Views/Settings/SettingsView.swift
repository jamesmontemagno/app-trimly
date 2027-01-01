//
//  SettingsView.swift
//  My Weight
//
//  Created by Trimly on 11/19/2025.
//

import SwiftUI
#if os(macOS)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

struct SettingsView: View {
	@EnvironmentObject var dataManager: DataManager
	@EnvironmentObject var deviceSettings: DeviceSettingsStore
	@EnvironmentObject var storeManager: StoreManager
	@Environment(\.openURL) private var openURL
	@StateObject private var notificationService = NotificationService()
	@State private var showingGoalSheet = false
	@State private var showingGoalHistory = false
	@State private var showingGoalActions = false
	@State private var goalMode: GoalMode = .new
	@State private var showingExport = false
	@State private var showingImport = false
	@State private var showingReport = false
	@State private var showingPresentation = false
	@State private var showingPaywall = false
	@State private var showingRemindersSheet = false
	@State private var showingHealthSheet = false
	@State private var showingDeleteConfirmation = false
	@State private var mutationError: String?
	@State private var showingRestoreSuccessAlert = false
	@State private var showingRestoreNotFoundAlert = false
	@State private var showingRestartRequiredAlert = false
	@State private var showingSampleDataAlert = false
	@State private var sampleDataAlertMessage = ""
	@State private var showingNotificationsDebug = false
	@State private var pendingNotificationsInfo: [String] = []
	@State private var showingSupportFallbackAlert = false
	
	private var appVersion: String {
		let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
		let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
		if !version.isEmpty && !build.isEmpty {
			return "\(version) (\(build))"
		} else if !version.isEmpty {
			return version
		} else if !build.isEmpty {
			return build
		} else {
			return "-"
		}
	}
	
	var body: some View {
		settingsNavigation
	}
	
	private var settingsNavigation: some View {
		NavigationStack {
			settingsContent
				.readablePane(maxWidth: 720)
				.scrollIndicators(.hidden)
				.background(Color.clear)
				.navigationTitle(Text(L10n.Settings.navigationTitle))
				.sheet(isPresented: $showingGoalSheet) { GoalSetupView(mode: goalMode) }
				.sheet(isPresented: $showingGoalHistory) { GoalHistoryView() }
				.sheet(isPresented: $showingExport) { ExportView() }
				.sheet(isPresented: $showingImport) { ImportView() }
				.sheet(isPresented: $showingReport) { ReportView() }
				.sheet(isPresented: $showingPresentation) { PresentationSettingsView() }
				.sheet(isPresented: $showingPaywall) { PaywallView() }
				.sheet(isPresented: $showingRemindersSheet) { RemindersView() }
				.sheet(isPresented: $showingHealthSheet) { HealthKitView() }
				.confirmationDialog(String(localized: L10n.Common.deleteAllDataTitle), isPresented: $showingDeleteConfirmation, titleVisibility: .visible) {
					Button(String(localized: L10n.Settings.deleteAllTitle), role: .destructive) { deleteAllData() }
					Button(String(localized: L10n.Common.cancelButton), role: .cancel) { }
				} message: {
					Text(L10n.Settings.deleteWarning)
				}
				.alert(String(localized: L10n.Settings.restoreSuccessTitle), isPresented: $showingRestoreSuccessAlert) {
					Button(String(localized: L10n.Common.okButton), role: .cancel) { }
				} message: {
					Text(L10n.Settings.restoreSuccessMessage)
				}
				.alert(String(localized: L10n.Settings.restoreNotFoundTitle), isPresented: $showingRestoreNotFoundAlert) {
					Button(String(localized: L10n.Common.okButton), role: .cancel) { }
				} message: {
					Text(L10n.Settings.restoreNotFoundMessage)
				}
				.alert(String(localized: L10n.Settings.iCloudSyncRestartTitle), isPresented: $showingRestartRequiredAlert) {
					Button(String(localized: L10n.Common.okButton), role: .cancel) { }
				} message: {
					Text(L10n.Settings.iCloudSyncRestartMessage)
				}
				.alert(String(localized: L10n.Settings.scheduledNotificationsTitle(pendingNotificationsInfo.count)), isPresented: $showingNotificationsDebug) {
					Button(String(localized: L10n.Common.okButton), role: .cancel) { }
				} message: {
					if pendingNotificationsInfo.isEmpty {
						Text(L10n.Settings.noNotificationsScheduled)
					} else {
						Text(pendingNotificationsInfo.joined(separator: "\n"))
					}
				}
				.alert(String(localized: L10n.Debug.sampleDataTitle), isPresented: $showingSampleDataAlert) {
					Button(String(localized: L10n.Common.okButton), role: .cancel) { }
				} message: {
					Text(sampleDataAlertMessage)
				}
				.alert(String(localized: L10n.Settings.supportFallbackTitle), isPresented: $showingSupportFallbackAlert) {
					Button(String(localized: L10n.Common.okButton), role: .cancel) { }
				} message: {
					Text(String(localized: L10n.Settings.supportFallbackMessage("contact@refractored.com")))
				}
				.portabilityError($mutationError)
		}
	}
	
	private var settingsContent: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: 32) {
					if !storeManager.isPro {
						Button {
							showingPaywall = true
						} label: {
							WeighCardContainer(style: .elevated) {
								HStack {
									VStack(alignment: .leading, spacing: 4) {
										Text(L10n.Settings.upgradeToProTitle)
											.font(.headline)
										Text(L10n.Settings.upgradeToProDescription)
											.font(.subheadline)
											.foregroundStyle(.secondary)
									}
									Spacer()
									Image(systemName: "chevron.right")
										.foregroundStyle(.secondary)
								}
								.padding(.vertical, 4)
							}
						}
						.buttonStyle(.plain)
					} else {
						Button {
							showingPaywall = true
						} label: {
							WeighCardContainer(style: .elevated) {
								HStack {
									RoundedRectangle(cornerRadius: 14, style: .continuous)
										.fill(Color.yellow.opacity(0.15))
										.frame(width: 52, height: 52)
										.overlay(
											Image(systemName: "crown.fill")
												.font(.title3)
												.foregroundStyle(.yellow)
										)
									VStack(alignment: .leading, spacing: 4) {
										Text(L10n.Settings.proStatus)
											.font(.headline)
										Text(L10n.Settings.proDescription)
											.font(.subheadline)
											.foregroundStyle(.secondary)
									}
									Spacer()
									Text(L10n.Settings.manageProButton)
										.font(.subheadline)
										.foregroundStyle(.secondary)
									Image(systemName: "chevron.right")
										.foregroundStyle(.secondary)
										.accessibilityHidden(true)
								}
								.padding(.vertical, 4)
							}
						}
						.buttonStyle(.plain)
						.accessibilityLabel(String(localized: L10n.Settings.proStatus))
						.accessibilityHint(String(localized: L10n.Settings.manageProButtonHint))
					}

					settingsSection(
						title: String(localized: L10n.Settings.personalizationTitle),
						description: String(localized: L10n.Settings.personalizationDescription)
					) {
						settingsRow(
							icon: "scalemass",
							title: String(localized: L10n.Settings.weightUnitTitle),
							subtitle: String(localized: L10n.Settings.weightUnitSubtitle),
							accessoryPlacement: .below
						) {
							Picker(String(localized: L10n.Settings.weightUnitTitle), selection: binding(\.preferredUnit)) {
								Text(L10n.Onboarding.unitOptionPounds).tag(WeightUnit.pounds)
								Text(L10n.Onboarding.unitOptionKilograms).tag(WeightUnit.kilograms)
								Text(L10n.Onboarding.unitOptionStones).tag(WeightUnit.stones)
							}
							.labelsHidden()
							.pickerStyle(.segmented)
						}
						
						sectionDivider()
						
						settingsRow(
							icon: "number",
							title: String(localized: L10n.Settings.decimalPrecisionTitle),
							subtitle: String(localized: L10n.Settings.decimalPrecisionSubtitle),
							accessoryPlacement: .below
						) {
							Picker(String(localized: L10n.Settings.decimalPrecisionTitle), selection: binding(\.decimalPrecision)) {
								Text(L10n.Settings.decimalPrecisionOne).tag(1)
								Text(L10n.Settings.decimalPrecisionTwo).tag(2)
							}
							.labelsHidden()
							.pickerStyle(.segmented)
						}
						
						sectionDivider()
						
						settingsRow(
							icon: "circle.lefthalf.filled",
							title: String(localized: L10n.Settings.themeTitle),
							subtitle: String(localized: L10n.Settings.themeSubtitle),
							accessoryPlacement: .below
						) {
							Picker(String(localized: L10n.Settings.themeTitle), selection: binding(\.appearance)) {
								ForEach(AppAppearance.allCases) { option in
									Text(option.displayName).tag(option)
								}
							}
							.labelsHidden()
							.pickerStyle(.segmented)
						}
						sectionDivider()
						Button {
							showingPresentation = true
						} label: {
							settingsRow(
								icon: "rectangle.3.group",
								title: String(localized: L10n.Portability.presentationTitle),
								subtitle: String(localized: L10n.Portability.deviceLocal),
								showChevron: true
							)
						}
						.buttonStyle(.plain)
						.accessibilityLabel(Text(L10n.Portability.presentationTitle))
					}
					
					settingsSection(title: String(localized: L10n.Settings.goalsTitle)) {
						if let goal = dataManager.fetchActiveGoal() {
						let preferredUnit = dataManager.settings?.preferredUnit ?? .pounds
						let targetWeight = preferredUnit.convert(fromKg: goal.targetWeightKg)
						let subtitle = String(format: "%.1f %@", targetWeight, preferredUnit.symbol)
						
						Button {
						showingGoalActions = true
					} label: {
						settingsRow(
							icon: "flag.checkered",
							title: String(localized: L10n.Settings.currentGoalTitle),
							subtitle: subtitle,
									showChevron: true
								)
							}
							.buttonStyle(.plain)
							.confirmationDialog(String(localized: L10n.Goals.actionsTitle), isPresented: $showingGoalActions) {
								Button(String(localized: L10n.Goals.actionEditCurrent)) {
									goalMode = .edit
									showingGoalSheet = true
								}
								Button(String(localized: L10n.Goals.actionStartNew)) {
									goalMode = .new
									showingGoalSheet = true
								}
								Button(String(localized: L10n.Common.cancelButton), role: .cancel) {}
							}
							
							sectionDivider()
							
							Button {
								showingGoalHistory = true
							} label: {
								settingsRow(
									icon: "clock.arrow.circlepath",
									title: String(localized: L10n.Settings.goalHistoryTitle),
									subtitle: String(localized: L10n.Settings.goalHistorySubtitle),
									showChevron: true
								)
							}
							.buttonStyle(.plain)
						} else {
							Button {
								goalMode = .new
								showingGoalSheet = true
							} label: {
								settingsRow(
									icon: "flag",
									title: String(localized: L10n.Settings.setGoalTitle),
									subtitle: String(localized: L10n.Settings.setGoalSubtitle),
									showChevron: true
								)
							}
							.buttonStyle(.plain)
							if !dataManager.fetchGoalHistory().isEmpty {
								sectionDivider()
								Button {
									showingGoalHistory = true
								} label: {
									settingsRow(
										icon: "clock.arrow.circlepath",
										title: String(localized: L10n.Settings.goalHistoryTitle),
										subtitle: String(localized: L10n.Settings.goalHistorySubtitle),
										showChevron: true
									)
								}
								.buttonStyle(.plain)
								.accessibilityLabel(Text(L10n.Settings.goalHistoryTitle))
							}
						}
					}
					
					settingsSection(
						title: String(localized: L10n.Settings.dailyValueTitle),
						description: String(localized: L10n.Settings.dailyValueDescription)
					) {
						settingsRow(
							icon: "calendar.day.timeline.left",
							title: String(localized: L10n.Settings.dailyCalculationTitle),
							subtitle: String(localized: L10n.Settings.dailyCalculationSubtitle),
							accessoryPlacement: .below
						) {
							Picker(String(localized: L10n.Settings.dailyCalculationTitle), selection: binding(\.dailyAggregationMode)) {
								Text(L10n.Settings.dailyLatest).tag(DailyAggregationMode.latest)
								Text(L10n.Settings.dailyAverage).tag(DailyAggregationMode.average)
							}
							.labelsHidden()
							.pickerStyle(.segmented)
						}
					}
					
					settingsSection(title: String(localized: L10n.Settings.habitsTitle)) {
						Button {
							showingRemindersSheet = true
						} label: {
							settingsRow(
								icon: "bell.badge.fill",
								title: String(localized: L10n.Reminders.navigationTitle),
								subtitle: deviceSettings.reminders.primaryTime != nil ? String(localized: L10n.Settings.remindersSubtitleOn) : String(localized: L10n.Settings.remindersSubtitleOff),
								showChevron: true
							) {
								if deviceSettings.reminders.primaryTime != nil {
									statusPill(text: String(localized: L10n.Settings.remindersStatusOn), color: .green)
								} else {
									statusPill(text: String(localized: L10n.Settings.remindersStatusOff), color: .secondary)
								}
							}
						}
						.buttonStyle(.plain)
					}
					
					settingsSection(title: String(localized: L10n.Settings.integrationsTitle)) {
						Button {
							if storeManager.isPro {
								showingHealthSheet = true
							} else {
								showingPaywall = true
							}
						} label: {
							settingsRow(
								icon: "heart.fill",
								title: String(localized: L10n.Settings.healthTitle),
								subtitle: String(localized: L10n.Settings.healthSubtitle),
								showChevron: true,
								iconTint: .pink
							) {
								if !storeManager.isPro {
									Image(systemName: "lock.fill")
										.foregroundStyle(.secondary)
								} else if deviceSettings.healthKit.backgroundSyncEnabled {
									statusPill(text: String(localized: L10n.Settings.healthConnected), color: .green)
								}
							}
						}
						.buttonStyle(.plain)
					}
					
					
					settingsSection(title: String(localized: L10n.Settings.dataPrivacyTitle)) {
						settingsRow(
							icon: "icloud",
							title: String(localized: L10n.Settings.iCloudSyncTitle),
							subtitle: String(localized: L10n.Settings.iCloudSyncSubtitle)
						) {
							Toggle("", isOn: Binding(
								get: { deviceSettings.cloudSync.iCloudSyncEnabled },
								set: { newValue in
									deviceSettings.updateCloudSync { settings in
										settings.iCloudSyncEnabled = newValue
									}
									showingRestartRequiredAlert = true
								}
							))
							.labelsHidden()
						}
						
						sectionDivider()
						
						Button {
							if storeManager.isPro {
								exportData()
							} else {
								showingPaywall = true
							}
						} label: {
							settingsRow(
								icon: "square.and.arrow.up",
								title: String(localized: L10n.Settings.exportTitle),
								subtitle: String(localized: L10n.Settings.exportSubtitle),
								showChevron: true
							) {
								if !storeManager.isPro {
									Image(systemName: "lock.fill")
										.foregroundStyle(.secondary)
								}
							}
						}
						.buttonStyle(.plain)
						.accessibilityLabel(Text(L10n.Settings.exportTitle))
						
						sectionDivider()
						portabilityButton(
							title: L10n.Portability.importTitle,
							subtitle: L10n.Portability.importSubtitle,
							icon: "square.and.arrow.down"
						) { showingImport = true }
						sectionDivider()
						portabilityButton(
							title: L10n.Portability.reportTitle,
							subtitle: L10n.Portability.reportSubtitle,
							icon: "chart.xyaxis.line"
						) { showingReport = true }
						sectionDivider()
						
						Button(role: .destructive) {
							showingDeleteConfirmation = true
						} label: {
							settingsRow(
								icon: "trash",
								title: String(localized: L10n.Settings.deleteAllTitle),
								subtitle: String(localized: L10n.Settings.deleteAllSubtitle),
								showChevron: true,
								iconTint: .red
							)
						}
						.buttonStyle(.plain)
					}
					if(DebugFlags.showPendingNotificationsDebug || DebugFlags.showSampleDataGeneration) {
						settingsSection(
							title: String(localized: L10n.Debug.toolsTitle),
							description: String(localized: L10n.Debug.toolsDescription)
						) {
						if DebugFlags.showSampleDataGeneration {
							Button {
								generateSampleData()
							} label: {
								settingsRow(
									icon: "wand.and.stars",
									title: String(localized: L10n.Debug.sampleDataTitle),
									subtitle: String(localized: L10n.Debug.sampleDataSubtitle),
									iconTint: .indigo
								) {
									statusPill(text: String(localized: L10n.Debug.sampleDataAction), color: .indigo)
								}
							}
							.buttonStyle(.plain)
						}

						if DebugFlags.showPendingNotificationsDebug {
							if DebugFlags.showSampleDataGeneration {
								sectionDivider()
							}
						
						Button {
							Task {
								pendingNotificationsInfo = await dataManager.getPendingNotifications()
								showingNotificationsDebug = true
							}
						} label: {
							settingsRow(
								icon: "bell.badge",
								title: "View Scheduled Notifications",
								subtitle: "Debug: Show pending notification requests",
								iconTint: .orange
							) {
								statusPill(text: "Debug", color: .orange)
							}
						}
						.buttonStyle(.plain)
					}
				}
			}
			
			settingsSection(title: String(localized: L10n.Settings.aboutTitle)) {
				Button {
					dataManager.requestAppStoreReview()
				} label: {
					settingsRow(
						icon: "star.fill",
						title: String(localized: L10n.Settings.reviewAppTitle),
						subtitle: String(localized: L10n.Settings.reviewAppSubtitle),
						showChevron: true,
						iconTint: .orange
					)
				}
				.buttonStyle(.plain)
				
				sectionDivider()
				
				Button {
					Task {
						let found = await storeManager.restore()
						if found {
							showingRestoreSuccessAlert = true
						} else {
							showingRestoreNotFoundAlert = true
						}
					}
				} label: {
					settingsRow(
						icon: "arrow.clockwise.circle.fill",
						title: String(localized: L10n.Settings.restorePurchases),
						subtitle: nil,
						showChevron: true,
						iconTint: .blue
					)
				}
				.buttonStyle(.plain)
				
				sectionDivider()

				HStack {
					Text(L10n.Settings.versionLabel)
					Spacer()
					Text(appVersion)
						.foregroundStyle(.secondary)
				}
				
				sectionDivider()
				
				Link(String(localized: L10n.Settings.privacyPolicy), destination: LegalLinks.privacyPolicy)
					.font(.body.weight(.semibold))
					.padding(.bottom, 8)
				Link(String(localized: L10n.Settings.termsOfService), destination: LegalLinks.termsOfService)
					.font(.body.weight(.semibold))
			}
			
			settingsSection(
				title: String(localized: L10n.Settings.supportTitle),
				description: String(localized: L10n.Settings.supportDescription)
			) {
				Button {
					composeSupportEmail()
				} label: {
					settingsRow(
						icon: "envelope.badge", 
						title: String(localized: L10n.Settings.contactSupport),
						subtitle: String(localized: L10n.Settings.contactSupportSubtitle),
						showChevron: true,
						iconTint: .blue
					)
				}
				.buttonStyle(.plain)
			}
		}
		.padding(.horizontal, 24)
		.padding(.top, 32)
		.padding(.bottom, 48)
	}
}

	private func composeSupportEmail() {
		let formatter = DateFormatter()
		formatter.dateStyle = .medium
		formatter.timeStyle = .short
		let timestamp = formatter.string(from: Date())
		let subject = "My Weight Support - \(timestamp)"
		let bodyLines = [
			"App Version: \(appVersion)",
			"Device: \(deviceDescription)",
			"",
			"Please describe what happened:",
			""
		]
		var components = URLComponents()
		components.scheme = "mailto"
		components.path = "contact@refractored.com"
		components.queryItems = [
			URLQueryItem(name: "subject", value: subject),
			URLQueryItem(name: "body", value: bodyLines.joined(separator: "\n"))
		]
		guard let url = components.url else {
			showingSupportFallbackAlert = true
			return
		}
		openURL(url) { accepted in
			if !accepted {
				showingSupportFallbackAlert = true
			}
		}
	}

	private var deviceDescription: String {
#if canImport(UIKit)
		let device = UIDevice.current
		return "\(device.model) (\(device.systemName) \(device.systemVersion))"
#elseif os(macOS)
		let version = ProcessInfo.processInfo.operatingSystemVersion
		let name = Host.current().localizedName ?? "Mac"
		return "\(name) (macOS \(version.majorVersion).\(version.minorVersion).\(version.patchVersion))"
#else
		return "Unknown Device"
#endif
	}

	private func binding<T>(_ keyPath: WritableKeyPath<AppSettings, T>) -> Binding<T> {
		Binding(
			get: { dataManager.settings?[keyPath: keyPath] ?? AppSettings()[keyPath: keyPath] },
			set: { newValue in
				dataManager.updateSettings { settings in
					settings[keyPath: keyPath] = newValue
				}
			}
		)
	}
	
	private func displayValue(_ kg: Double) -> String {
		guard let unit = dataManager.settings?.preferredUnit else {
			return String(format: "%.1f kg", kg)
		}
		let value = unit.convert(fromKg: kg)
		let precision = dataManager.settings?.decimalPrecision ?? 1
		return String(format: "%.*f %@", precision, value, unit.symbol as NSString)
	}

	private func currentGoalSubtitle(for goal: Goal) -> String {
		let targetText = displayValue(goal.targetWeightKg)
		if let startKg = goal.startingWeightKg {
			let startText = displayValue(startKg)
			return String(localized: L10n.Settings.currentGoalSubtitle(targetText, startText))
		} else {
			return String(localized: L10n.Settings.currentGoalSubtitle(targetText, nil))
		}
	}
    
	private func exportData() {
		showingExport = true
	}

	private func portabilityButton(title: LocalizedStringResource, subtitle: LocalizedStringResource, icon: String, action: @escaping () -> Void) -> some View {
		Button {
			if storeManager.isPro { action() }
			else { showingPaywall = true }
		} label: {
			settingsRow(
				icon: icon,
				title: String(localized: title),
				subtitle: String(localized: subtitle),
				showChevron: true
			) {
				if !storeManager.isPro {
					Image(systemName: "lock.fill").foregroundStyle(.secondary).accessibilityHidden(true)
				}
			}
		}
		.buttonStyle(.plain)
		.accessibilityLabel(Text(title))
	}
    
	private func deleteAllData() {
		do {
			try dataManager.deleteAllData()
			notificationService.cancelAllReminders()
		} catch {
			mutationError = error.localizedDescription
		}
	}

	private func generateSampleData() {
		do {
			try dataManager.generateSampleData()
			sampleDataAlertMessage = String(localized: L10n.Debug.sampleDataSuccess)
		} catch {
			sampleDataAlertMessage = String(localized: L10n.Debug.sampleDataFailure(error.localizedDescription))
		}
		showingSampleDataAlert = true
	}
	
	private func settingsSection<Content: View>(title: String, description: String? = nil, @ViewBuilder content: @escaping () -> Content) -> some View {
		VStack(alignment: .leading, spacing: 12) {
			Text(title)
				.font(.title3.weight(.semibold))
			if let description {
				Text(description)
					.font(.callout)
					.foregroundStyle(.secondary)
			}
			WeighCardContainer(style: .elevated) {
				VStack(spacing: 0) {
					content()
				}
			}
		}
	}
	
	private func sectionDivider() -> some View {
		Divider()
			.overlay(Color.primary.opacity(0.08))
			.padding(.vertical, 8)
	}

	private enum SettingsAccessoryPlacement {
		case trailing
		case below
	}
	
	private func settingsRow<Accessory: View>(
		icon: String,
		title: String,
		subtitle: String? = nil,
		showChevron: Bool = false,
		iconTint: Color = Color.accentColor,
		accessoryPlacement: SettingsAccessoryPlacement = .trailing,
		@ViewBuilder accessory: () -> Accessory = { EmptyView() }
	) -> some View {
		let needsTrailingSpacer = accessoryPlacement == .trailing || showChevron
		
		if accessoryPlacement == .below {
			return AnyView(
				VStack(alignment: .leading, spacing: 12) {
					HStack(alignment: .top, spacing: 16) {
						RoundedRectangle(cornerRadius: 14, style: .continuous)
							.fill(iconTint.opacity(0.15))
							.frame(width: 52, height: 52)
							.overlay(
								Image(systemName: icon)
									.font(.title3)
									.foregroundStyle(iconTint)
							)
						VStack(alignment: .leading, spacing: 2) {
							Text(title)
								.font(.body.weight(.semibold))
							if let subtitle {
								Text(subtitle)
									.font(.caption)
									.foregroundStyle(.secondary)
							}
						}
						Spacer(minLength: 0)
						if showChevron {
							Image(systemName: "chevron.right")
								.font(.footnote.weight(.semibold))
								.foregroundStyle(.tertiary)
						}
					}
					accessory()
						.frame(maxWidth: .infinity)
				}
				.padding(.vertical, 10)
			)
		} else {
			return AnyView(
				HStack(alignment: .top, spacing: 16) {
					RoundedRectangle(cornerRadius: 14, style: .continuous)
						.fill(iconTint.opacity(0.15))
						.frame(width: 52, height: 52)
						.overlay(
							Image(systemName: icon)
								.font(.title3)
								.foregroundStyle(iconTint)
						)
					VStack(alignment: .leading, spacing: 2) {
						Text(title)
							.font(.body.weight(.semibold))
						if let subtitle {
							Text(subtitle)
								.font(.caption)
								.foregroundStyle(.secondary)
						}
					}
					if needsTrailingSpacer {
						Spacer(minLength: 0)
					}
					if accessoryPlacement == .trailing {
						accessory()
					}
					if showChevron {
						Image(systemName: "chevron.right")
							.font(.footnote.weight(.semibold))
							.foregroundStyle(.tertiary)
					}
				}
				.padding(.vertical, 6)
				.contentShape(Rectangle())
			)
		}
	}
	
	private func statusPill(text: String, color: Color) -> some View {
		Text(text)
			.font(.caption.bold())
			.padding(.horizontal, 8)
			.padding(.vertical, 4)
			.background(
				Capsule()
					.fill(color.opacity(color == .secondary ? 0.15 : 0.2))
			)
			.foregroundStyle(color == .secondary ? .secondary : color)
	}
}

#Preview {
	SettingsView()
		.environmentObject(DataManager(inMemory: true))
		.environmentObject(DeviceSettingsStore())
		.environmentObject(StoreManager())
}
