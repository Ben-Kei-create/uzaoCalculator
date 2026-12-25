//
//  SkinPickerView.swift
//  UzaoCalucurate
//
//  着せ替え（10種類）。レベルが上がると解放される。
//

import SwiftUI

struct SkinPickerView: View {
    let level: Int
    @Binding var selectedID: String
    let onChanged: () -> Void

    var body: some View {
        SheetContainer(title: "着せ替え") {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 14)], spacing: 14) {
                    ForEach(Skin.all) { skin in
                        let unlocked = skin.isUnlocked(atLevel: level)
                        Button {
                            guard unlocked, selectedID != skin.id else { return }
                            selectedID = skin.id
                            onChanged()
                        } label: {
                            SkinCard(skin: skin, unlocked: unlocked, selected: selectedID == skin.id)
                        }
                        .buttonStyle(.plain)
                        .disabled(!unlocked)
                    }
                }
                .padding()
            }
        }
    }
}

private struct SkinCard: View {
    let skin: Skin
    let unlocked: Bool
    let selected: Bool

    var body: some View {
        VStack(spacing: 8) {
            // ミニ電卓のプレビュー
            VStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 3).fill(skin.lcd.color).frame(height: 18)
                ForEach(0..<3, id: \.self) { row in
                    HStack(spacing: 4) {
                        ForEach(0..<4, id: \.self) { column in
                            RoundedRectangle(cornerRadius: 3)
                                .fill(column == 3 ? skin.operatorKey.color : (row == 0 ? skin.functionKey.color : skin.numberKey.color))
                                .frame(height: 14)
                        }
                    }
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(skin.body.color))
            .overlay(alignment: .topTrailing) {
                Circle().fill(skin.uzao.color).frame(width: 18, height: 18).offset(x: 4, y: -8)
            }
            .opacity(unlocked ? 1 : 0.35)
            .overlay {
                if !unlocked {
                    Image(systemName: "lock.fill").font(.system(size: 22)).foregroundColor(.white)
                }
            }

            Text(skin.name)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
            Text(unlocked ? (selected ? "使用中" : "タップで変更") : "Lv\(skin.unlockLevel)で解放")
                .font(.system(size: 11))
                .foregroundColor(selected ? SheetStyle.accent : .gray)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14).fill(SheetStyle.card))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(selected ? SheetStyle.accent : .clear, lineWidth: 2))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(skin.name)、\(unlocked ? (selected ? "使用中" : "使用できます") : "レベル\(skin.unlockLevel)で解放")")
    }
}
