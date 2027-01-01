import AppKit
import CoreText
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let files = FileManager.default
guard let sRGB = CGColorSpace(name: CGColorSpace.sRGB) else { fatalError("Missing sRGB color space") }

enum Display: String {
    case inner = "iphone-duo-open", outer = "iphone-duo-closed", iPad = "ipad-13"

    var size: CGSize {
        switch self {
        case .inner: return CGSize(width: 2853, height: 2007)
        case .outer: return CGSize(width: 1398, height: 2034)
        case .iPad: return CGSize(width: 2752, height: 2064)
        }
    }

    func capture(_ scene: String) -> CGImage {
        let url = root.appendingPathComponent("screenshots/en-US/\(rawValue)/\(scene).png")
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            fatalError("Cannot read \(url.path)")
        }
        let actual = CGSize(width: image.width, height: image.height)
        let portrait = CGSize(width: size.height, height: size.width)
        precondition(actual == size || (self == .iPad && actual == portrait), "Unexpected size for \(url.path)")
        return image
    }
}

typealias Palette = (top: Int, base: Int, dial: Int, accent: Int)
let blue: Palette = (0x1133A3, 0x007AF5, 0x4AD5FF, 0xAAF2FF)
let teal: Palette = (0x004850, 0x00878F, 0x40DCAF, 0x9EFFD9)
let indigo: Palette = (0x282783, 0x4F55D8, 0x899DFF, 0xC4DCFF)
let violet: Palette = (0x521B8B, 0x9843C3, 0xFE80AE, 0xFFD3E8)
let orange: Palette = (0x982916, 0xED541B, 0xFFBE28, 0xFFE991)

func color(_ hex: Int, alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat((hex >> 8) & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: alpha)
}

func backdrop(_ context: CGContext, size: CGSize, palette: Palette, headlineOnLeft: Bool) {
    let w = size.width, h = size.height
    func gradient(_ a: Int, _ b: Int, from y: CGFloat) {
        guard let fill = CGGradient(colorsSpace: sRGB, colors: [color(a), color(b)] as CFArray, locations: nil) else {
            fatalError("Cannot create background")
        }
        context.drawLinearGradient(fill, start: CGPoint(x: 0, y: y), end: .zero, options: .drawsBeforeStartLocation)
    }
    gradient(palette.top, palette.base, from: h)

    // The alternating long and short marks echo the scale dial in the app icon.
    let peak = h * (headlineOnLeft ? 0.38 : 0.65)
    let radius = max(peak, w * (headlineOnLeft ? 1.05 : 0.63))
    let center = CGPoint(x: w * (headlineOnLeft ? 0.65 : 0.5), y: peak - radius)
    context.saveGState()
    context.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius))
    context.clip()
    gradient(palette.dial, palette.base, from: peak)
    context.translateBy(x: center.x, y: center.y)
    context.setLineCap(.round)
    context.setStrokeColor(color(0xFFFFFF, alpha: 0.55))
    for tick in -40...40 {
        let angle = CGFloat(tick) * 65 / radius
        if !headlineOnLeft && abs(angle) < 0.3 { continue } // Keep the gap between displays clear.
        let major = tick.isMultiple(of: 2)
        context.setLineWidth(major ? 8 : 5)
        context.move(to: CGPoint(x: (radius - 38) * sin(angle), y: (radius - 38) * cos(angle)))
        let end = radius - (major ? 138 : 88)
        context.addLine(to: CGPoint(x: end * sin(angle), y: end * cos(angle)))
        context.strokePath()
    }
    context.restoreGState()
}

func headline(_ context: CGContext, _ lead: String, _ emphasis: String, accent: Int,
              x: CGFloat, y: CGFloat, width: CGFloat, typeSize: CGFloat, leftAligned: Bool = false) {
    guard let font = NSFont(name: "AvenirNext-Bold", size: typeSize) else { fatalError("Missing Avenir Next Bold") }
    let ink = kCTForegroundColorAttributeName as NSAttributedString.Key
    let words = NSMutableAttributedString(string: lead + emphasis, attributes: [
        .font: font, .kern: -0.02 * typeSize, ink: color(0xFFFFFF)
    ])
    words.addAttribute(ink, value: color(accent), range: NSRange(location: lead.utf16.count, length: emphasis.utf16.count))
    var offset = 0
    let lines = words.string.components(separatedBy: "\n").map { text in
        let range = NSRange(location: offset, length: text.utf16.count)
        offset += range.length + 1
        return CTLineCreateWithAttributedString(words.attributedSubstring(from: range))
    }
    let bounds = lines.map { CTLineGetBoundsWithOptions($0, .useGlyphPathBounds) }
    guard let widest = bounds.map(\.width).max(), widest > 0 else { fatalError("Missing headline") }
    let scale = min(1, width / widest)
    context.saveGState()
    context.translateBy(x: x, y: y)
    context.scaleBy(x: scale, y: scale)
    for (index, line) in lines.enumerated() {
        let row = CGFloat(lines.count - 1) / 2 - CGFloat(index)
        context.textPosition = CGPoint(x: leftAligned ? -bounds[index].minX : -bounds[index].midX,
                                       y: typeSize * 1.11 * row - font.capHeight * 0.4)
        CTLineDraw(line, context)
    }
    context.restoreGState()
}

func screen(_ context: CGContext, _ image: CGImage, x: CGFloat, y: CGFloat, height: CGFloat, tablet: Bool = false) {
    let width = (height * CGFloat(image.width) / CGFloat(image.height)).rounded()
    let rect = CGRect(x: (x - width / 2).rounded(), y: (y - height / 2).rounded(), width: width, height: height.rounded())
    let radius = min(width, height) * (tablet ? 0.018 : 0.055)
    func outline(_ inset: CGFloat) -> CGPath {
        CGPath(roundedRect: rect.insetBy(dx: -inset, dy: -inset), cornerWidth: radius + inset,
               cornerHeight: radius + inset, transform: nil)
    }
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -20), blur: 52, color: color(0x0C102B, alpha: 0.45))
    context.addPath(outline(tablet ? 28 : 22))
    context.setFillColor(color(0x181923))
    context.setStrokeColor(color(0xAEB6CE))
    context.setLineWidth(4)
    context.drawPath(using: .fillStroke)
    context.restoreGState()
    context.saveGState()
    context.addPath(outline(0))
    context.clip()
    context.interpolationQuality = .high
    context.draw(image, in: rect)
    context.restoreGState()
}

func render(_ display: Display, _ filename: String, _ source: String, _ palette: Palette,
            _ lead: String, _ emphasis: String, paired: Bool = false) throws {
    let w = display.size.width, h = display.size.height
    guard let context = CGContext(data: nil, width: Int(w), height: Int(h), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: sRGB, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
        fatalError("Cannot allocate canvas for \(filename)")
    }
    let capture = display.capture(source)
    let tallTablet = display == .iPad && capture.height > capture.width
    backdrop(context, size: display.size, palette: palette, headlineOnLeft: tallTablet)
    if paired {
        let folded = Display.outer.capture(source)
        screen(context, folded, x: w * 0.182, y: h * 0.415, height: h * 0.60)
        screen(context, capture, x: w * 0.663, y: h * 0.415, height: h * 0.60)
        headline(context, lead, "", accent: palette.accent, x: w * 0.182, y: h * 0.843, width: w * 0.30, typeSize: 190)
        headline(context, "", emphasis, accent: palette.accent, x: w * 0.663, y: h * 0.843, width: w * 0.60, typeSize: 190)
    } else if tallTablet {
        screen(context, capture, x: w * 0.696, y: h * 0.5, height: h * 0.945, tablet: true)
        headline(context, lead, emphasis, accent: palette.accent, x: w * 0.046, y: h * 0.57,
                 width: w * 0.35, typeSize: 205, leftAligned: true)
    } else {
        let outer = display == .outer
        screen(context, capture, x: w / 2, y: h * (outer ? 0.41 : 0.44), height: h * (outer ? 0.75 : 0.80), tablet: display == .iPad)
        headline(context, lead, emphasis, accent: palette.accent, x: w / 2, y: h * (outer ? 0.898 : 0.924),
                 width: w * 0.91, typeSize: outer ? 151 : 184)
    }

    let directory = root.appendingPathComponent("promotional/en-US/\(display.rawValue)")
    try files.createDirectory(at: directory, withIntermediateDirectories: true)
    let png = NSMutableData()
    guard let image = context.makeImage(),
          let output = CGImageDestinationCreateWithData(png, UTType.png.identifier as CFString, 1, nil) else {
        fatalError("Cannot render \(filename)")
    }
    CGImageDestinationAddImage(output, image, nil)
    guard CGImageDestinationFinalize(output) else { fatalError("Cannot encode \(filename)") }
    try (png as Data).write(to: directory.appendingPathComponent("\(filename).png"), options: .atomic)
}

try render(.inner, "01-today", "today-dark", blue, "Weigh in.", "Unfold your week.", paired: true)
try render(.inner, "02-trend", "chart-month-light", teal, "Look past ", "daily swings.")
try render(.inner, "03-details", "chart-entry-dark", indigo, "Tap a point ", "for details.")
try render(.inner, "04-timeline", "timeline-light", violet, "Search your ", "weigh-in notes.")
try render(.inner, "05-achievements", "achievements-dark", orange, "Celebrate ", "your streaks.")
try render(.outer, "01-today", "today-light", blue, "Your weight\n", "at a glance.")

try render(.iPad, "01-today", "today-light", blue, "Your weight ", "at a glance.")
try render(.iPad, "02-trend", "chart-month-portrait-dark", teal, "Look past\n", "daily\nswings.")
try render(.iPad, "03-timeline", "timeline-light", violet, "Search your ", "weigh-in notes.")
try render(.iPad, "04-recap", "today-portrait-dark", indigo, "Compare\n", "weekly\naverages.")
try render(.iPad, "05-achievements", "achievements-light", orange, "Celebrate ", "your streaks.")
