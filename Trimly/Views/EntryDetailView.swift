import SwiftData
import SwiftUI

struct EntryDetailView: View {
    let entry: WeightEntry
    @Binding var draft: String?
    var onEdit: (() -> Void)?
    var onDelete: (() -> Void)?
    @EnvironmentObject private var dataManager: DataManager
    @EnvironmentObject private var deviceSettings: DeviceSettingsStore
    @State private var showingEditor = false
    @State private var showingDeleteConfirmation = false
    @State private var errorMessage: String?

    private var hideWeights: Bool { deviceSettings.presentation.hideWeights }

    var body: some View {
        GeometryReader { proxy in
            // A navigation transition can lay out this view after SwiftData has detached the deleted entry.
            if entry.modelContext != nil {
                details.safeAreaPadding(.horizontal, max(0, (proxy.size.width - 720) / 2))
            }
        }
        .navigationTitle(Text(L10n.EntryFeatures.details))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private var details: some View {
        Form {
            Section { measurement }
            if !hideWeights {
                EntryNotes(entry: entry, draft: $draft, onEdit: onEdit)
            }
            Section {
                if entry.source == .manual || hideWeights {
                    let title = entry.source == .manual ? L10n.EntryFeatures.edit : L10n.EntryFeatures.editNotes
                    Button {
                        onEdit?()
                        showingEditor = true
                    } label: { Label(title, systemImage: "pencil") }
                    .accessibilityLabel(Text(title))
                }
                let visibility = entry.isHidden ? L10n.EntryFeatures.unhide : L10n.EntryFeatures.hide
                Button {
                    perform { try dataManager.setEntryHidden(entry, isHidden: !entry.isHidden) }
                } label: { Label(visibility, systemImage: entry.isHidden ? "eye" : "eye.slash") }
                .accessibilityLabel(Text(visibility))
                .accessibilityHint(Text(L10n.EntryFeatures.visibilityHint))
                Button(role: .destructive) { showingDeleteConfirmation = true } label: {
                    Label(L10n.EntryFeatures.delete, systemImage: "trash")
                        .foregroundStyle(Color.red.cardTint)
                }
                .accessibilityLabel(Text(L10n.EntryFeatures.delete))
                .confirmationDialog(String(localized: L10n.EntryFeatures.delete), isPresented: $showingDeleteConfirmation) {
                    Button(role: .destructive, action: delete) { Text(L10n.EntryFeatures.delete) }
                } message: { Text(L10n.EntryFeatures.deleteHint) }
            } footer: {
                Text(entry.source == .healthKit ? L10n.EntryFeatures.healthReadOnly : L10n.EntryFeatures.localEdits)
                    .foregroundStyle(Color.cardCaption)
            }
        }
        .formStyle(.grouped)
        .tint(Color.accentColor.cardTint)
        .sheet(isPresented: $showingEditor) {
            if entry.source == .manual {
                AddWeightEntryView(entry: entry, draft: $draft)
            } else {
                NavigationStack {
                    Form { EntryNotes(entry: entry, draft: $draft) }
                        .navigationTitle(Text(L10n.EntryFeatures.editNotes))
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button(L10n.Common.doneButton) { showingEditor = false }
                                    .accessibilityLabel(Text(L10n.Common.doneButton))
                            }
                        }
                }
            }
        }
        .alert(L10n.Common.errorTitle, isPresented: Binding(
            get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } }
        )) {
            Button(L10n.Common.okButton, role: .cancel) { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
    }

    private var measurement: some View {
        VStack(alignment: .leading, spacing: 6) {
            if hideWeights {
                Label(L10n.Insights.privacyTitle, systemImage: "eye.slash").font(.title2.bold())
            } else {
                Text(InsightFormatting.weight(entry.weightKg, unit: dataManager.settings?.preferredUnit ?? .kilograms,
                                              precision: dataManager.settings?.decimalPrecision ?? 1))
                    .font(.largeTitle.bold()).fontDesign(.rounded).monospacedDigit()
            }
            Text(entry.timestamp, format: .dateTime.weekday(.wide).day().month().year().hour().minute())
            Label(entry.source == .healthKit ? L10n.Timeline.healthKitLabel : L10n.EntryFeatures.manual,
                  systemImage: entry.source == .healthKit ? "heart" : "pencil")
                .font(.subheadline).foregroundStyle(Color.cardCaption)
            if entry.isHidden { Label(L10n.EntryFeatures.hidden, systemImage: "eye.slash").font(.subheadline) }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private func delete() {
        guard dataManager.fetchAllEntries().count > 1 else {
            errorMessage = String(localized: L10n.Timeline.lastEntryMessage)
            return
        }
        perform {
            try dataManager.deleteEntry(entry)
            onDelete?()
        }
    }

    private func perform(_ action: () throws -> Void) {
        do { try action() }
        catch { errorMessage = error.localizedDescription }
    }
}

private struct EntryNotes: View {
    let entry: WeightEntry
    @Binding var draft: String?
    var onEdit: (() -> Void)?
    @EnvironmentObject private var dataManager: DataManager
    @FocusState private var focused: Bool
    @State private var errorMessage: String?

    var body: some View {
        Section {
            TextField(String(localized: L10n.AddEntry.notesPlaceholder), text: Binding(
                get: { draft ?? entry.notes ?? "" },
                set: { draft = $0 == (entry.notes ?? "") ? nil : $0 }
            ), axis: .vertical)
            .lineLimit(1...12)
            .focused($focused)
            .onChange(of: focused) { _, editing in if editing { onEdit?() } }
            .accessibilityLabel(Text(L10n.Accessibility.notes))
            if let draft {
                Button(L10n.EntryFeatures.saveNotes) {
                    do {
                        try dataManager.updateEntry(entry, notes: draft.isEmpty ? nil : draft)
                        self.draft = nil
                        focused = false
                    } catch { errorMessage = error.localizedDescription }
                }
                .accessibilityLabel(Text(L10n.EntryFeatures.saveNotes))
            }
        } header: { Text(L10n.AddEntry.notesTitle).foregroundStyle(Color.cardCaption) }
        .alert(L10n.Common.errorTitle, isPresented: Binding(
            get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } }
        )) {
            Button(L10n.Common.okButton, role: .cancel) { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
    }
}

struct EntryDayDetailView: View {
    let date: Date
    @Binding var drafts: [UUID: String]
    let onDelete: (WeightEntry) -> Void
    @EnvironmentObject private var dataManager: DataManager
    @EnvironmentObject private var deviceSettings: DeviceSettingsStore
    @Environment(\.dismiss) private var dismiss
    @State private var selectedEntry: WeightEntry?
    @State private var showingAdd = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(dataManager.fetchEntriesForDate(date)) { entry in
                    Button { selectedEntry = entry } label: {
                        EntryRow(entry: entry, preferredUnit: dataManager.settings?.preferredUnit ?? .kilograms,
                                 decimalPrecision: dataManager.settings?.decimalPrecision ?? 1,
                                 hideWeight: deviceSettings.presentation.hideWeights)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text(L10n.EntryFeatures.details))
                }
            }
            .overlay {
                if dataManager.fetchEntriesForDate(date).isEmpty {
                    ContentUnavailableView(String(localized: L10n.Calendar.noEntry), systemImage: "calendar")
                }
            }
            .navigationTitle(date.formatted(date: .abbreviated, time: .omitted))
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingAdd = true } label: { Image(systemName: "plus") }
                        .disabled(Calendar.current.startOfDay(for: date) > Date())
                        .accessibilityLabel(Text(L10n.Accessibility.addWeightEntry))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.Common.doneButton) { dismiss() }
                        .accessibilityLabel(Text(L10n.Common.doneButton))
                }
            }
            .sheet(item: $selectedEntry) { entry in
                let id = entry.id
                NavigationStack {
                    EntryDetailView(entry: entry, draft: $drafts[id], onDelete: {
                        selectedEntry = nil
                        onDelete(entry)
                    })
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(L10n.Common.doneButton) { selectedEntry = nil }
                                .accessibilityLabel(Text(L10n.Common.doneButton))
                        }
                    }
                }
            }
            .sheet(isPresented: $showingAdd) { AddWeightEntryView(initialDate: date) }
        }
    }
}
