//
//  OnboardingView.swift
//  UzaoCalucurate
//
//  はじめて開いた時の説明（3ページ）。
//

import SwiftUI

struct OnboardingView: View {
    let onDone: () -> Void
    @State private var page = 0

    private let pages: [(String, String, String)] = [
        ("cube.transparent", "電卓が3Dになりました",
         "キーを押すと本当に沈みます。電卓のまわりをなぞると回せます。上に乗っているウザオは、つつくと反応します。"),
        ("eye", "答えの前に、見積もる",
         "大きめの計算は、答えを見る前に「だいたい幾つ？」と聞かれます。誤差20%以内で合格。連続で合格するとコンボになり、経験値が増えます。"),
        ("flame", "毎日ちょっとずつ",
         "今日の5問・60秒チャレンジ・ドリルで腕試し。レベルが上がると称号と着せ替えが増え、セリフ図鑑とバッジも集まります。"),
    ]

    var body: some View {
        ZStack {
            SheetStyle.background.ignoresSafeArea()
            VStack(spacing: 24) {
                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { index in
                        VStack(spacing: 20) {
                            Image(systemName: pages[index].0)
                                .font(.system(size: 64, weight: .semibold))
                                .foregroundColor(SheetStyle.accent)
                            Text(pages[index].1)
                                .font(.system(size: 24, weight: .heavy))
                                .foregroundColor(.white)
                                .multilineTextAlignment(.center)
                            Text(pages[index].2)
                                .font(.system(size: 15))
                                .foregroundColor(.white.opacity(0.85))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 28)
                        }
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                Button {
                    if page < pages.count - 1 {
                        withAnimation { page += 1 }
                    } else {
                        onDone()
                    }
                } label: {
                    Text(page < pages.count - 1 ? "次へ" : "はじめる")
                        .font(.system(size: 17, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(SheetStyle.accent))
                        .foregroundColor(.black)
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 24)
            }
        }
        .preferredColorScheme(.dark)
    }
}
