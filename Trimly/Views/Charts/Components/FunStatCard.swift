//
//  FunStatCard.swift
//  My Weight
//
//  Created by Trimly on 12/7/2025.
//

import SwiftUI

struct FunStatCard: View {
	let icon: String
	let title: String
	let value: String
	let color: Color
	
	var body: some View {
		HStack(spacing: 12) {
			Image(systemName: icon)
				.font(.title2)
				.foregroundStyle(color)
				.frame(width: 40, height: 40)
				.background(color.opacity(0.1))
				.clipShape(Circle())
				.dynamicTypeSize(...DynamicTypeSize.xLarge)
				.accessibilityHidden(true)

			VStack(alignment: .leading, spacing: 2) {
				Text(title).font(.caption).foregroundStyle(Color.cardCaption)
				Text(value).font(.subheadline.bold()).monospacedDigit()
			}
			.fixedSize(horizontal: false, vertical: true)
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
		.padding(12)
		.background(Color.secondary.opacity(0.1))
		.clipShape(RoundedRectangle(cornerRadius: 12))
		.accessibilityElement(children: .combine)
		.accessibilityLabel(title)
		.accessibilityValue(value)
	}
}
