import SwiftUI

struct TimelineView: View {
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject private var deviceSettings: DeviceSettingsStore
    @State private var showingAddEntry = false
    @State private var showingFilters = false
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var visibility: NavigationSplitViewVisibility = .all
    @State private var selection = TimelineSelection()
    @State private var editingEntry: WeightEntry?
    @State private var selectedDay: IdentifiableDate?
    @State private var searchText = ""
    @State private var sourceFilter = EntrySourceFilter.all
    @State private var hiddenOnly = false
    @State private var notesOnly = false
    @State private var dateFilter = false
    @State private var startDate = Calendar.current.startOfDay(for: Date())
    @State private var endDate = Date()
    @State private var jumpDate = Date()
    @State private var entries: [WeightEntry] = []
    @State private var errorMessage: String?

    var body: some View {
        GeometryReader { proxy in
            // Tall, open windows can be regular width but too narrow to keep the list visible.
            let wide = sizeClass != .compact && proxy.size.width >= 700
            NavigationSplitView(columnVisibility: $visibility, preferredCompactColumn: compactColumn(wide: wide)) {
                history
                    .overlay { if entries.isEmpty && !wide { noMatches } }
                    .navigationSplitViewColumnWidth(min: 300, ideal: min(380, max(300, proxy.size.width * 0.42)), max: 480)
            } detail: {
                if let entry = selection.detail(in: entries, wide: wide, hideWeights: deviceSettings.presentation.hideWeights) {
                    let id = entry.id
                    EntryDetailView(entry: entry, draft: $selection.drafts[id],
                                    onEdit: { selection.selectedID = id },
                                    onDelete: { removeFromHistory(entry) })
                        .id(id)
                } else if entries.isEmpty {
                    noMatches
                } else {
                    ContentUnavailableView(String(localized: L10n.EntryFeatures.selectEntry), systemImage: "list.bullet")
                }
            }
            .navigationSplitViewStyle(.balanced)
            #if os(iOS)
            .environment(\.horizontalSizeClass, wide ? sizeClass : .compact)
            #endif
        }
        .sheet(isPresented: $showingAddEntry) { AddWeightEntryView() }
        .sheet(item: $editingEntry) { AddWeightEntryView(entry: $0, draft: $selection.drafts[$0.id]) }
        .sheet(item: $selectedDay) {
            EntryDayDetailView(date: $0.date, drafts: $selection.drafts, onDelete: removeFromHistory)
        }
        .sheet(isPresented: $showingFilters, onDismiss: {
            if let pendingDay {
                selectedDay = IdentifiableDate(date: pendingDay)
                self.pendingDay = nil
            }
        }) { filters }
        .task(id: queryID) { reload() }
        .onChange(of: dataManager.dataRevision) { _, _ in reload(dataChanged: true) }
        .alert(L10n.Common.errorTitle, isPresented: errorPresented) {
            Button(L10n.Common.okButton, role: .cancel) { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
    }

    private func compactColumn(wide: Bool) -> Binding<NavigationSplitViewColumn> {
        Binding(get: { selection.selectedID == nil ? .sidebar : .detail }, set: { column in
            if column == .sidebar && !wide { selection.selectedID = nil }
        })
    }

    private var history: some View {
        List(selection: $selection.selectedID) {
            ForEach(groupedEntries, id: \.date) { group in
                Section {
                    ForEach(group.entries, id: \.id) { entry in
                        NavigationLink(value: entry.id) {
                            EntryRow(entry: entry,
                                     preferredUnit: dataManager.settings?.preferredUnit ?? .kilograms,
                                     decimalPrecision: dataManager.settings?.decimalPrecision ?? 1,
                                     hideWeight: deviceSettings.presentation.hideWeights)
                        }
                        .accessibilityHint(Text(L10n.EntryFeatures.details))
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                deleteEntry(entry)
                            } label: {
                                Label(L10n.Common.deleteButton, systemImage: "trash")
                            }
                            .accessibilityLabel(Text(L10n.Common.deleteButton))
                            if entry.source == .manual {
                                Button {
                                    selection.selectedID = entry.id
                                    editingEntry = entry
                                } label: {
                                    Label(L10n.Common.editButton, systemImage: "pencil")
                                }
                                .tint(.accentColor)
                                .accessibilityLabel(Text(L10n.Common.editButton))
                            }
                        }
                    }
                } header: {
                    DayHeader(date: group.date, entries: group.entries,
                              preferredUnit: dataManager.settings?.preferredUnit ?? .kilograms,
                              decimalPrecision: dataManager.settings?.decimalPrecision ?? 1,
                              dailyAggregationMode: dataManager.settings?.dailyAggregationMode ?? .latest,
                              hideWeight: deviceSettings.presentation.hideWeights)
                }
            }
        }
        #if os(iOS)
        .tint(Color.accentColor.tintForWhiteText)
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: Text(L10n.EntryFeatures.search))
        #else
        .searchable(text: $searchText, prompt: Text(L10n.EntryFeatures.search))
        #endif
        .navigationTitle(Text(L10n.Timeline.navigationTitle))
        .toolbar {
            AddWeightToolbarItem(isPresented: $showingAddEntry)
            ToolbarItem {
                Button { showingFilters = true } label: {
                    Label(L10n.EntryFeatures.filters, systemImage: "line.3.horizontal.decrease")
                }
                .accessibilityLabel(Text(L10n.EntryFeatures.filters))
            }
        }
    }

    private var noMatches: some View {
        ContentUnavailableView(String(localized: L10n.EntryFeatures.noMatches), systemImage: "magnifyingglass",
                               description: Text(L10n.EntryFeatures.noMatchesHint))
    }

    private var filters: some View {
        NavigationStack {
            Form {
                Picker(selection: $sourceFilter) {
                    ForEach(EntrySourceFilter.allCases) { Text($0.title).tag($0) }
                } label: { Text(L10n.EntryFeatures.source) }
                .accessibilityLabel(Text(L10n.EntryFeatures.source))
                Toggle(isOn: $hiddenOnly) { Text(L10n.EntryFeatures.hiddenOnly) }
                    .accessibilityLabel(Text(L10n.EntryFeatures.hiddenOnly))
                Toggle(isOn: $notesOnly) { Text(L10n.EntryFeatures.notesOnly) }
                    .accessibilityLabel(Text(L10n.EntryFeatures.notesOnly))
                Toggle(isOn: $dateFilter) { Text(L10n.EntryFeatures.dateRange) }
                    .accessibilityLabel(Text(L10n.EntryFeatures.dateRange))
                if dateFilter {
                    DatePicker(selection: $startDate, in: ...Date(), displayedComponents: .date) { Text(L10n.EntryFeatures.from) }
                        .accessibilityLabel(Text(L10n.EntryFeatures.from))
                    DatePicker(selection: $endDate, in: ...Date(), displayedComponents: .date) { Text(L10n.EntryFeatures.through) }
                        .accessibilityLabel(Text(L10n.EntryFeatures.through))
                }
                Section {
                    DatePicker(selection: $jumpDate, in: ...Date(), displayedComponents: .date) { Text(L10n.EntryFeatures.day) }
                        .accessibilityLabel(Text(L10n.EntryFeatures.day))
                    Button(L10n.EntryFeatures.openDay) {
                        pendingDay = jumpDate
                        showingFilters = false
                    }
                    .accessibilityLabel(Text(L10n.EntryFeatures.openDay))
                }
                Button(L10n.EntryFeatures.clearFilters) {
                    searchText = ""
                    sourceFilter = .all
                    hiddenOnly = false
                    notesOnly = false
                    dateFilter = false
                }
                .accessibilityLabel(Text(L10n.EntryFeatures.clearFilters))
            }
            .navigationTitle(Text(L10n.EntryFeatures.filters))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.Common.doneButton) { showingFilters = false }
                        .accessibilityLabel(Text(L10n.Common.doneButton))
                }
            }
        }
    }

    @State private var pendingDay: Date?

    private var queryID: String {
        "\(searchText)|\(sourceFilter.rawValue)|\(hiddenOnly)|\(notesOnly)|\(dateFilter)|\(startDate)|\(endDate)"
    }

    private var groupedEntries: [DayGroup] {
        Dictionary(grouping: entries) { WeightEntry.normalizeDate($0.timestamp) }
            .map { DayGroup(date: $0.key, entries: $0.value.sorted { $0.timestamp > $1.timestamp }) }
            .sorted { $0.date > $1.date }
    }

    private var errorPresented: Binding<Bool> {
        Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })
    }

    private func reload(dataChanged: Bool = false) {
        do {
            let end = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: endDate))
            let results = try dataManager.fetchEntries(
                startDate: dateFilter ? Calendar.current.startOfDay(for: startDate) : nil,
                endDate: dateFilter ? end : nil, source: sourceFilter.source,
                includeHidden: hiddenOnly, notesOnly: notesOnly, searchText: searchText
            )
            entries = hiddenOnly ? results.filter(\.isHidden) : results
            // Filtering changes what can be selected, not which unsaved notes still exist.
            let storedIDs = dataChanged && !selection.drafts.isEmpty
                ? Set(try dataManager.fetchEntries(includeHidden: true).map(\.id)) : nil
            selection.reconcile(with: entries, storedIDs: storedIDs)
        } catch {
            entries = []
            selection.selectedID = nil
            errorMessage = error.localizedDescription
        }
    }

    private func deleteEntry(_ entry: WeightEntry) {
        guard dataManager.fetchAllEntries().count > 1 else {
            errorMessage = String(localized: L10n.Timeline.lastEntryMessage)
            return
        }
        do {
            try dataManager.deleteEntry(entry)
            removeFromHistory(entry)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func removeFromHistory(_ entry: WeightEntry) {
        entries.removeAll { $0 === entry }
        selection.reconcile(with: entries)
    }
}

struct TimelineSelection {
    var selectedID: UUID?
    var drafts: [UUID: String] = [:]

    /// Preview is never a list selection: collapse stays on history until someone taps or edits.
    func detail(in entries: [WeightEntry], wide: Bool, hideWeights: Bool) -> WeightEntry? {
        if let selectedID, let selected = entries.first(where: { $0.id == selectedID }) { return selected }
        return wide && !hideWeights ? entries.first { !$0.isHidden } : nil
    }

    mutating func reconcile(with entries: [WeightEntry], storedIDs: Set<UUID>? = nil) {
        if let selectedID, !entries.contains(where: { $0.id == selectedID }) { self.selectedID = nil }
        if let storedIDs { drafts = drafts.filter { storedIDs.contains($0.key) } }
    }
}

private enum EntrySourceFilter: String, CaseIterable, Identifiable {
    case all, manual, healthKit
    var id: String { rawValue }
    var source: EntrySource? {
        switch self {
        case .all: return nil
        case .manual: return .manual
        case .healthKit: return .healthKit
        }
    }
    var title: LocalizedStringResource {
        switch self {
        case .all: return L10n.EntryFeatures.allSources
        case .manual: return L10n.EntryFeatures.manual
        case .healthKit: return L10n.Timeline.healthKitLabel
        }
    }
}

struct DayGroup {
    let date: Date
    let entries: [WeightEntry]
}

struct DayHeader: View {
    let date: Date
    let entries: [WeightEntry]
    let preferredUnit: WeightUnit
    let decimalPrecision: Int
    let dailyAggregationMode: DailyAggregationMode
    var hideWeight = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(date, style: .date).font(.headline)
            if !hideWeight, let weight = WeightAnalytics.aggregateByDay(entries: entries, mode: dailyAggregationMode)[WeightEntry.normalizeDate(date)] {
                Text(L10n.Timeline.dailyValue("\(EntryInput.display(preferredUnit.convert(fromKg: weight), precision: decimalPrecision)) \(preferredUnit.symbol)"))
                    .font(.subheadline)
            }
        }
        .foregroundStyle(Color.cardCaption)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

struct EntryRow: View {
    @Environment(\.backgroundProminence) private var prominence
    let entry: WeightEntry
    let preferredUnit: WeightUnit
    let decimalPrecision: Int
    var hideWeight = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            let weight = Group {
                if hideWeight {
                    Label(L10n.Insights.privacyTitle, systemImage: "eye.slash")
                } else {
                    Text(InsightFormatting.weight(entry.weightKg, unit: preferredUnit, precision: decimalPrecision))
                        .font(.title3.bold()).monospacedDigit()
                }
            }
            let detailOpacity = prominence == .increased ? 1 : 0.72
            let time = Text(entry.timestamp, style: .time).opacity(detailOpacity)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) { weight; Spacer(); time }
                VStack(alignment: .leading) { weight; time }
            }
            if entry.source == .healthKit {
                Label(String(localized: L10n.Timeline.healthKitLabel), systemImage: "heart")
                    .font(.caption)
            }
            if entry.isHidden {
                Label(String(localized: L10n.EntryFeatures.hidden), systemImage: "eye.slash")
                    .font(.caption)
            }
            if !hideWeight, let notes = entry.notes, !notes.isEmpty {
                Text(notes).font(.caption).opacity(detailOpacity).lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
