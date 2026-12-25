//
//  UzaoMood.swift
//  UzaoCalucurate
//
//  ウザオ（3Dキャラクター）の表情・動き。セリフごとに1つ付く。
//

import Foundation

nonisolated enum UzaoMood: String, Codable, CaseIterable, Sendable {
    case neutral    // ふつう（ゆらゆら）
    case smug       // ドヤ顔（首をかしげて半目）
    case impressed  // 感心（ジャンプして一回転）
    case shocked    // びっくり（目が大きくなって震える）
    case bored      // 退屈（うなだれる）
    case happy      // ごきげん（2回はねる）
    case annoyed    // イラッ（左右に首を振って赤くなる）
    case sleepy     // 眠い（ゆっくり傾いて目を閉じる）
}

/// 3D側に「この表情をもう一度やって」と伝えるためのイベント。id が変わるたびに再生する
nonisolated struct UzaoReaction: Equatable, Sendable {
    var mood: UzaoMood
    var id: Int
}
