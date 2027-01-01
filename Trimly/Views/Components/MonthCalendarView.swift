//
//  MonthCalendarView.swift
//  My Weight
//
//  Created by Trimly on 12/7/2025.
//

import SwiftUI

/// A compact calendar view showing the current month with indicators for days with weight entries
struct MonthCalendarView: View {
	let datesWithEntries: Set<Date>
	let weightTextProvider: (Date) -> String?

	private let currentMonth = Date()
	private let calendar = Calendar.current

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			Text(currentMonth, format: .dateTime.month(.wide).year())
				.font(.subheadline.weight(.semibold))
				.accessibilityAddTraits(.isHeader)

			let symbols = calendar.veryShortStandaloneWeekdaySymbols
			LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 0) {
				ForEach(0..<7) { offset in
					Text(symbols[(calendar.firstWeekday - 1 + offset) % 7])
						.font(.caption).foregroundStyle(Color.cardCaption)
						.accessibilityHidden(true)
				}
				ForEach(calendarDays, id: \.self) { date in
					let day = WeightEntry.normalizeDate(date)
					DayCell(date: date, isCurrentMonth: calendar.isDate(date, equalTo: currentMonth, toGranularity: .month),
							weight: datesWithEntries.contains(day) ? weightTextProvider(day) : nil)
				}
			}
		}
	}

	private var calendarDays: [Date] {
		guard let monthInterval = calendar.dateInterval(of: .month, for: currentMonth),
			  let monthFirstWeek = calendar.dateInterval(of: .weekOfMonth, for: monthInterval.start) else {
			return []
		}
		
		let start = monthFirstWeek.start
		let dayCount = calendar.dateComponents([.day], from: start, to: monthInterval.end).day ?? 0
		let weeks = (dayCount + 6) / 7
		return (0..<(weeks * 7)).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
	}
}

private struct DayCell: View {
	let date: Date
	let isCurrentMonth: Bool
	let weight: String?
	@State private var showingWeight = false

	var body: some View {
		Button { showingWeight = true } label: {
			VStack(spacing: 2) {
				Text(date, format: .dateTime.day())
					.font(.subheadline.monospacedDigit())
					.lineLimit(1).minimumScaleFactor(0.5)
					.foregroundStyle(isCurrentMonth ? .primary : .secondary)
					.frame(maxWidth: .infinity, minHeight: 32)
					.background {
						if Calendar.current.isDateInToday(date) {
							Circle().strokeBorder(Color.accentColor, lineWidth: 1.5)
						}
					}
				Circle().fill(weight == nil ? Color.clear : Color.green.cardTint).frame(width: 5, height: 5)
			}
			.frame(maxWidth: .infinity, minHeight: 44)
			.contentShape(Rectangle())
		}
		.buttonStyle(.plain)
		.disabled(weight == nil)
		.accessibilityLabel(Text(date, format: .dateTime.weekday(.wide).month().day().year()))
		.accessibilityValue(weight ?? String(localized: L10n.Calendar.noEntry))
		.popover(isPresented: $showingWeight) {
			VStack(alignment: .leading, spacing: 8) {
				Text(date, format: .dateTime.month().day().year()).font(.subheadline)
				Text(weight ?? String(localized: L10n.Calendar.noEntry)).font(.title3.bold())
			}
			.padding().fixedSize(horizontal: false, vertical: true)
			.presentationCompactAdaptation(.popover)
		}
	}
}

#Preview {
	VStack {
		MonthCalendarView(
			datesWithEntries: MonthCalendarPreviewData.sampleDates,
			weightTextProvider: { MonthCalendarPreviewData.sampleWeights[$0] }
		)
		.padding()
		.background(.thinMaterial)
		.clipShape(RoundedRectangle(cornerRadius: 16))
		.padding()
	}
}

private enum MonthCalendarPreviewData {
	static let sampleDates: Set<Date> = {
		let calendar = Calendar.current
		let today = Date()
		var dates = Set<Date>()
		
		for day in [0, 1, 3, 5, 7, 10, 12, 15, 18, 20, 25] {
			if let date = calendar.date(byAdding: .day, value: -day, to: today) {
				dates.insert(WeightEntry.normalizeDate(date))
			}
		}
		return dates
	}()

	static let sampleWeights: [Date: String] = {
		let calendar = Calendar.current
		let today = Date()
		var weights = [Date: String]()
		let values: [(Int, Double)] = [
			(0, 72.4), (1, 72.0), (3, 71.8), (5, 72.1), (7, 71.5),
			(10, 71.3), (12, 71.6), (15, 71.0), (18, 70.9), (20, 70.7), (25, 70.5)
		]
		for (day, weight) in values {
			if let date = calendar.date(byAdding: .day, value: -day, to: today) {
				weights[WeightEntry.normalizeDate(date)] = String(format: "%.1f kg", weight)
			}
		}
		return weights
	}()
}
