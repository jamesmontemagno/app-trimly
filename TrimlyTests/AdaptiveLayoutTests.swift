import CoreGraphics
import Foundation
import Testing
@testable import TrimTally

@MainActor
struct AdaptiveLayoutTests {
    @Test func bookGutterTracksTheFoldEvenWithWindowControlsOnEitherSide() throws {
        let size = CGSize(width: 940, height: 660)
        let fold = CGRect(x: 450, y: -40, width: 40, height: 760)
        for x: CGFloat in [0, 884] {
            let controls = CGRect(x: x, y: 120, width: 56, height: 280)
            let regions = PageRegions(size: size, division: fold, occlusions: [controls])
            let space = PageSpace(in: regions.available, book: regions.book, minimumColumnWidth: 320)
            let columns = try #require(space.columns)
            let start = regions.available.midX - space.width / 2
            #expect(start + columns.leading <= fold.minX)
            #expect(start + columns.leading + columns.gap >= fold.maxX)
            #expect(columns.leading + columns.gap + columns.trailing == space.width)
            #expect(regions.available.intersection(controls).isEmpty)
            #expect(regions.singlePane.intersection(fold).isEmpty)
        }
    }

    @Test func partialFoldsAndLargeTextFallBackToAUsablePane() {
        let size = CGSize(width: 760, height: 600)
        let fold = CGRect(x: -10, y: 250, width: 900, height: 40)
        let full = PageRegions(size: size, division: fold)
        #expect(full.horizontalGutter != nil)
        let short = PageRegions(size: CGSize(width: 760, height: 270), division: fold)
        #expect(short.horizontalGutter == nil)
        #expect(short.singlePane.maxY == fold.minY)
        let book = PageRegions(size: size, division: CGRect(x: 356, y: 0, width: 48, height: 660))
        #expect(PageSpace(in: book.available, book: book.book, minimumColumnWidth: 400).columns == nil)
        #expect(book.singlePane.width == 356)
        let outside = PageRegions(size: size, division: fold.offsetBy(dx: 820, dy: 0))
        #expect(outside.singlePane == outside.bounds)
    }

    @Test func dashboardPacksOnlyVisibleCardsWithoutReorderingThem() {
        func items(_ cards: [DashboardCard], privateMode: Bool = false) -> DashboardItems {
            DashboardItems(presentation: .init(dashboardCards: cards, hideWeights: privateMode),
                           showsConsistency: false, showsPlateau: false)
        }
        let featured = items(DashboardCard.allCases)
        #expect(featured.groupsProgress)
        #expect(featured.cards(in: .upper) == [.today])
        #expect(featured.cards(in: .lower) == [.sparkline, .trend, .calendar, .projection, .recap])
        let custom = items([.sparkline, .progress, .consistency, .today])
        #expect(!custom.groupsProgress)
        #expect(custom.cards == [.sparkline, .progress, .today])
        #expect(items([.today, .sparkline]).cards == [.today, .sparkline])
        #expect(items([.today, .progress, .sparkline], privateMode: true).cards == [.today, .progress, .sparkline])
    }

    @Test func timelineOnlyFollowsExplicitSelectionIntoCompactNavigation() {
        let hidden = WeightEntry(weightKg: 80, displayUnitAtEntry: .kilograms, isHidden: true)
        let latest = WeightEntry(weightKg: 81, displayUnitAtEntry: .kilograms)
        let entries = [hidden, latest]
        var selection = TimelineSelection()
        #expect(selection.detail(in: entries, wide: true, hideWeights: false)?.id == latest.id)
        #expect(selection.detail(in: entries, wide: true, hideWeights: true) == nil)
        #expect(selection.detail(in: entries, wide: false, hideWeights: false) == nil)
        #expect(selection.detail(in: [hidden], wide: true, hideWeights: false) == nil)

        selection.selectedID = latest.id
        selection.drafts[latest.id] = "Unsaved"
        let refreshed = WeightEntry(id: latest.id, weightKg: 82, displayUnitAtEntry: .kilograms)
        selection.reconcile(with: [refreshed])
        #expect(selection.detail(in: [refreshed], wide: false, hideWeights: true) === refreshed)
        #expect(selection.drafts[refreshed.id] == "Unsaved")
        selection.reconcile(with: [hidden])
        #expect(selection.selectedID == nil)
        #expect(selection.detail(in: [hidden], wide: false, hideWeights: false) == nil)
        #expect(selection.drafts[refreshed.id] == "Unsaved")
        selection.reconcile(with: [hidden], storedIDs: [hidden.id])
        #expect(selection.drafts.isEmpty)
    }
}
