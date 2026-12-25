//
//  LineDexView.swift
//  UzaoCalucurate
//
//  セリフ図鑑。一度見たセリフが埋まっていく。見ていないものは「？？？」。
//

import SwiftUI

struct LineDexView: View {
    let seenIDs: Set<String>
    @State private var category: UzaoLineCategory?

    private var lines: [UzaoLine] {
        guard let category else { return UzaoLines.all }
        return UzaoLines.all.filter { $0.category == category }
    }

    var body: some View {
        SheetContainer(title: "セリフ図鑑") {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        let seen = UzaoLines.all.filter { seenIDs.contains($0.id) }.count
                        Text("\(seen) / \(UzaoLines.totalCount)")
                            .font(.system(size: 26, weight: .heavy, design: .rounded))
                        ProgressView(value: Double(seen), total: Double(max(UzaoLines.totalCount, 1)))
                            .tint(SheetStyle.accent)
                        Text("計算・見積もり・ドリル・ウザオをつつく、で集まります。")
                            .font(.system(size: 12))
                            .foregroundColor(.gray)
                    }
                    Picker("分類", selection: $category) {
                        Text("すべて").tag(UzaoLineCategory?.none)
                        ForEach(UzaoLineCategory.allCases, id: \.self) { item in
                            Text(item.rawValue).tag(UzaoLineCategory?.some(item))
                        }
                    }
                }
                .listRowBackground(SheetStyle.card)

                Section {
                    ForEach(Array(lines.enumerated()), id: \.element.id) { index, line in
                        let isSeen = seenIDs.contains(line.id)
                        HStack(alignment: .top, spacing: 10) {
                            Text(String(format: "%03d", index + 1))
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundColor(.gray)
                                .frame(width: 32, alignment: .leading)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(isSeen ? line.text : "？？？")
                                    .font(.system(size: 14))
                                    .foregroundColor(isSeen ? .white : .gray)
                                Text(line.category.rawValue)
                                    .font(.system(size: 10))
                                    .foregroundColor(.gray)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .listRowBackground(SheetStyle.card)
            }
            .scrollContentBackground(.hidden)
        }
    }
}
