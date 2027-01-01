import SwiftUI

extension Color {
	static let cardCaption = Color.primary.opacity(0.72)
	var cardTint: Color { Color(CardTint(color: self)) }
	var tintForWhiteText: Color { Color(CardTint(color: self, behindWhiteText: true)) }
}

private nonisolated struct CardTint: Hashable, ShapeStyle {
	let color: Color
	var behindWhiteText = false

	func resolve(in environment: EnvironmentValues) -> Color.Resolved {
		var tint = color.resolve(in: environment)
		guard environment.colorScheme == .light || behindWhiteText else { return tint }
		// Keep system hues but cap luminance for contrast with light cards or white selection text.
		let luminance = 0.2126 * tint.linearRed + 0.7152 * tint.linearGreen + 0.0722 * tint.linearBlue
		if luminance > 0.14 {
			let scale = 0.14 / luminance
			tint.linearRed *= scale
			tint.linearGreen *= scale
			tint.linearBlue *= scale
		}
		return tint
	}
}

enum WeighCardStyle {
	case surface
	case elevated
	case popup
    
	var backgroundColor: Color {
		#if os(macOS)
		let base = Color(nsColor: .windowBackgroundColor)
		#else
		let base = Color(.secondarySystemBackground)
		#endif
		switch self {
		case .surface:
			return base
		case .elevated:
			return base.opacity(0.98)
		case .popup:
			return base
		}
	}
    
	var borderColor: Color? {
		switch self {
		case .surface:
			return nil
		case .elevated:
			return Color.white.opacity(0.04)
		case .popup:
			return Color.white.opacity(0.08)
		}
	}
    
	var borderWidth: CGFloat {
		borderColor == nil ? 0 : 1
	}
    
	var shadow: (color: Color, radius: CGFloat, x: CGFloat, y: CGFloat) {
		switch self {
		case .surface:
			return (.clear, 0, 0, 0)
		case .elevated:
			return (Color.black.opacity(0.08), 18, 0, 10)
		case .popup:
			return (Color.black.opacity(0.12), 20, 0, 12)
		}
	}
    
	var cornerRadius: CGFloat {
		switch self {
		case .popup:
			return 20
		default:
			return 24
		}
	}
    
	var defaultPadding: CGFloat {
		switch self {
		case .popup:
			return 18
		default:
			return 20
		}
	}
    
	var defaultContentSpacing: CGFloat {
		switch self {
		case .popup:
			return 10
		default:
			return 12
		}
	}
    
	var titleFont: Font {
		switch self {
		case .popup:
			return .headline
		default:
			return .title3.weight(.semibold)
		}
	}
    
	var descriptionFont: Font {
		switch self {
		case .popup:
			return .subheadline
		default:
			return .callout
		}
	}
}

struct WeighCardContainer<Content: View>: View {
	private let style: WeighCardStyle
	private let contentPadding: CGFloat?
	@ViewBuilder private let contentBuilder: () -> Content
    
	init(style: WeighCardStyle = .surface, padding: CGFloat? = nil, @ViewBuilder content: @escaping () -> Content) {
		self.style = style
		self.contentPadding = padding
		self.contentBuilder = content
	}
    
	var body: some View {
		contentBuilder()
			.padding(contentPadding ?? style.defaultPadding)
			.background(
				RoundedRectangle(cornerRadius: style.cornerRadius, style: .continuous)
					.fill(style.backgroundColor)
			)
			.overlay {
				if let borderColor = style.borderColor {
					RoundedRectangle(cornerRadius: style.cornerRadius, style: .continuous)
						.stroke(borderColor, lineWidth: style.borderWidth)
				}
			}
			.shadow(color: style.shadow.color,
				radius: style.shadow.radius,
				x: style.shadow.x,
				y: style.shadow.y)
	}
}

struct WeighCardSection<Content: View>: View {
	private let title: String
	private let description: String?
	private let style: WeighCardStyle
	private let spacing: CGFloat
	@ViewBuilder private let contentBuilder: () -> Content
    
	init(title: String, description: String? = nil, style: WeighCardStyle = .surface, spacing: CGFloat? = nil, @ViewBuilder content: @escaping () -> Content) {
		self.title = title
		self.description = description
		self.style = style
		self.spacing = spacing ?? style.defaultContentSpacing
		self.contentBuilder = content
	}
    
	var body: some View {
		WeighCardContainer(style: style) {
			VStack(alignment: .leading, spacing: spacing) {
				Text(title)
					.font(style.titleFont)
				if let description {
					Text(description)
						.font(style.descriptionFont)
						.foregroundStyle(.secondary)
				}
				contentBuilder()
			}
			.frame(maxWidth: .infinity, alignment: .leading)
		}
	}
}
