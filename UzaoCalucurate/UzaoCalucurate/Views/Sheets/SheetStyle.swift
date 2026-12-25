//
//  SheetStyle.swift
//  UzaoCalucurate
//
//  シート画面で共通の見た目。
//

import SwiftUI

enum SheetStyle {
    static let background = Color(red: 0.12, green: 0.12, blue: 0.14)
    static let card = Color.white.opacity(0.07)
    static let accent = Color.orange
}

/// 閉じるボタン付きのナビゲーション（シート共通）
struct SheetContainer<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                SheetStyle.background.ignoresSafeArea()
                content()
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(SheetStyle.background, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { dismiss() }
                        .foregroundColor(.white)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
