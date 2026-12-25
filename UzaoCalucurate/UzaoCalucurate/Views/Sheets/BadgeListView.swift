//
//  BadgeListView.swift
//  UzaoCalucurate
//
//  バッジ一覧（44種類、グループ別）。取っていないものは条件をヒントとして見せる。
//

import SwiftUI

struct BadgeListView: View {
    let badges: [Badge]

    private var unlockedCount: Int { badges.filter(\.isUnlocked).count }

    var body: some View {
        SheetContainer(title: "バッジ一覧") {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(unlockedCount) / \(badges.count)")
                            .font(.system(size: 28, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                        ProgressView(value: Double(unlockedCount), total: Double(max(badges.count, 1)))
                            .tint(SheetStyle.accent)
                    }
                    .padding(.horizontal)

                    ForEach(BadgeGroup.allCases, id: \.self) { group in
                        let items = badges.filter { $0.type.group == group }
                        VStack(alignment: .leading, spacing: 10) {
                            Text("\(group.rawValue)　\(items.filter(\.isUnlocked).count)/\(items.count)")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white.opacity(0.85))
                                .padding(.horizontal)
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 12)], spacing: 12) {
                                ForEach(items) { badge in
                                    BadgeCell(badge: badge)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
                .padding(.vertical)
            }
        }
    }
}

private struct BadgeCell: View {
    let badge: Badge

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(badge.isUnlocked ? SheetStyle.accent : Color.gray.opacity(0.25))
                    .frame(width: 58, height: 58)
                Image(systemName: badge.isUnlocked ? badge.type.symbol : "lock.fill")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(badge.isUnlocked ? .white : .gray)
            }
            Text(badge.type.displayName)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(badge.isUnlocked ? badge.unlockedMessage : badge.type.description)
                .font(.system(size: 10))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineLimit(3)
        }
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .top)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12).fill(SheetStyle.card))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(badge.type.displayName)、\(badge.isUnlocked ? "獲得済み" : "未獲得。\(badge.type.description)")")
    }
}
