import SwiftUI

/// All frames are local to the safe viewport, before scrolling.
nonisolated struct PageRegions {
    let bounds: CGRect
    let available: CGRect
    let book: CGRect?
    let tabletop: CGRect?

    init(size: CGSize, division: CGRect? = nil, occlusions: [CGRect] = []) {
        bounds = CGRect(origin: .zero, size: size)
        available = occlusions.reduce(bounds) { $0.avoiding($1) }
        if let division, division.intersects(available), !division.intersection(available).isEmpty {
            let fold = division.intersection(available)
            book = division.height > division.width ? fold : nil
            tabletop = division.height <= division.width ? fold : nil
        } else {
            book = nil
            tabletop = nil
        }
    }

    var horizontalGutter: CGRect? {
        guard let tabletop, min(tabletop.minY - available.minY, available.maxY - tabletop.maxY) >= 160 else { return nil }
        return tabletop
    }

    var singlePane: CGRect {
        guard let fold = book ?? tabletop else { return available }
        return available.avoiding(fold)
    }

    func insets(to rect: CGRect) -> EdgeInsets {
        EdgeInsets(top: rect.minY, leading: rect.minX,
                   bottom: bounds.maxY - rect.maxY, trailing: bounds.maxX - rect.maxX)
    }
}

private nonisolated extension CGRect {
    // Window controls can intersect any edge, not just the top like a camera.
    func avoiding(_ region: CGRect) -> CGRect {
        let overlap = intersection(region)
        guard !overlap.isEmpty else { return self }
        let candidates = [
            CGRect(x: minX, y: overlap.maxY, width: width, height: maxY - overlap.maxY),
            CGRect(x: minX, y: minY, width: width, height: overlap.minY - minY),
            CGRect(x: minX, y: minY, width: overlap.minX - minX, height: height),
            CGRect(x: overlap.maxX, y: minY, width: maxX - overlap.maxX, height: height)
        ]
        let largest = candidates.max { $0.width * $0.height < $1.width * $1.height }
        guard let largest, !largest.isEmpty else { return self }
        return largest
    }
}

extension GeometryProxy {
    var pageRegions: PageRegions {
        #if os(iOS) && compiler(>=6.4)
        if #available(iOS 27.1, *) {
            return PageRegions(size: size, division: reservedRegions(kind: .division).first?.frame,
                               occlusions: reservedRegions(kind: .occlusion).map(\.frame))
        }
        #endif
        return PageRegions(size: size)
    }
}

nonisolated struct PageSpace {
    enum Pane { case whole, upper, lower }

    struct Columns {
        let leading: CGFloat
        let trailing: CGFloat
        let gap: CGFloat
        let isDivided: Bool
    }

    let width: CGFloat
    let height: CGFloat
    let pane: Pane
    let columns: Columns?

    init(in rect: CGRect, pane: Pane = .whole, book: CGRect? = nil, minimumColumnWidth: CGFloat) {
        self.pane = pane
        height = rect.height
        width = min(1180, max(0, rect.width - 32))
        let gap = max(16, book?.width ?? 0)
        let offset = book.map { $0.midX - rect.midX } ?? 0
        let half = (width - gap) / 2
        columns = half - abs(offset) >= minimumColumnWidth
            ? Columns(leading: half + offset, trailing: half - offset, gap: gap, isDivided: book != nil)
            : nil
    }

    var headingWidth: CGFloat {
        if let columns, columns.isDivided { return columns.leading }
        return width
    }
}

/// Scroll continuously when flat. Only an active horizontal fold separates the two scroll surfaces.
struct AdaptivePage<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var minimumWidth: CGFloat = 328
    var separatesTabletop = false
    @ViewBuilder let content: (PageSpace) -> Content

    var body: some View {
        GeometryReader { proxy in
            let regions = proxy.pageRegions
            let minimum = typeSize.isAccessibilitySize ? CGFloat.infinity : minimumWidth
            let whole = PageSpace(in: regions.available, book: regions.book, minimumColumnWidth: minimum)
            let fold = separatesTabletop ? regions.horizontalGutter : nil
            let useSinglePane = (regions.book != nil && whole.columns == nil) || (regions.tabletop != nil && fold == nil)
            let rect = useSinglePane ? regions.singlePane : regions.available
            let bottom = fold.map { CGRect(x: rect.minX, y: $0.maxY, width: rect.width, height: rect.maxY - $0.maxY) }
            VStack(spacing: 0) {
                if let fold {
                    let top = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: fold.minY - rect.minY)
                    scroll(PageSpace(in: top, pane: .upper, minimumColumnWidth: minimum))
                        .frame(height: top.height)
                        .clipped()
                        .padding(.bottom, fold.height)
                }
                scroll(bottom.map { PageSpace(in: $0, pane: .lower, minimumColumnWidth: minimum) }
                       ?? (useSinglePane ? PageSpace(in: rect, minimumColumnWidth: minimum) : whole))
            }
            .padding(regions.insets(to: rect))
        }
    }

    private func scroll(_ space: PageSpace) -> some View {
        ScrollView {
            content(space)
                .frame(width: space.width)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity)
        }
    }
}

extension View {
    /// Center a single, uninterrupted surface, such as a form or onboarding flow.
    func readablePane(maxWidth: CGFloat, maxHeight: CGFloat = .infinity) -> some View {
        GeometryReader { proxy in
            let regions = proxy.pageRegions
            self.frame(maxWidth: maxWidth, maxHeight: maxHeight)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(regions.insets(to: regions.singlePane))
        }
    }
}

/// Measure each pair at its column widths, then offer both cards the taller height.
struct CardRows: Layout {
    let space: PageSpace
    var spacing: CGFloat = 16

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: space.width, height: frames(subviews).last?.maxY ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, frame) in zip(subviews, frames(subviews)) {
            view.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                       proposal: ProposedViewSize(frame.size))
        }
    }

    private func frames(_ views: Subviews) -> [CGRect] {
        var result = [CGRect]()
        var y: CGFloat = 0
        for index in stride(from: 0, to: views.count, by: space.columns == nil ? 1 : 2) {
            if let columns = space.columns, index + 1 < views.count {
                let left = views[index].sizeThatFits(ProposedViewSize(width: columns.leading, height: nil))
                let right = views[index + 1].sizeThatFits(ProposedViewSize(width: columns.trailing, height: nil))
                let height = max(left.height, right.height)
                result.append(CGRect(x: 0, y: y, width: columns.leading, height: height))
                result.append(CGRect(x: columns.leading + columns.gap, y: y, width: columns.trailing, height: height))
                y += height + spacing
            } else {
                let width = space.headingWidth
                let height = views[index].sizeThatFits(ProposedViewSize(width: width, height: nil)).height
                result.append(CGRect(x: 0, y: y, width: width, height: height))
                y += height + spacing
            }
        }
        return result
    }
}
