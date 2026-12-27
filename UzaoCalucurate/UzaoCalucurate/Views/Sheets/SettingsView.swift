//
//  SettingsView.swift
//  UzaoCalucurate
//

import SwiftUI

struct SettingsView: View {
    @ObservedObject var brain: UzaoBrain
    @ObservedObject var consent: AdConsentManager
    let onSkins: () -> Void

    @AppStorage(SettingsKey.use3D) private var use3D = true
    @AppStorage(SettingsKey.tilt) private var tiltEnabled = true
    @AppStorage(SettingsKey.haptics) private var hapticsEnabled = true
    @AppStorage(SettingsKey.keySound) private var keySoundEnabled = false
    @AppStorage(SettingsKey.onboarded) private var hasSeenOnboarding = true
    @State private var confirmReset = false

    var body: some View {
        SheetContainer(title: "設定") {
            Form {
                Section("遊び方") {
                    Toggle("見積もりモード", isOn: $brain.estimateModeEnabled)
                    Text("×÷で2桁以上、＋−で3桁以上の計算は、答えの前に予想を入力します。誤差20%以内で合格です。")
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                }
                .listRowBackground(SheetStyle.card)

                Section("見た目") {
                    Button(action: onSkins) {
                        HStack {
                            Text("着せ替え")
                            Spacer()
                            Image(systemName: "chevron.right").foregroundColor(.gray)
                        }
                    }
                    .foregroundColor(.white)
                    Toggle("3D表示", isOn: $use3D)
                    Toggle("傾けると電卓が動く", isOn: $tiltEnabled)
                        .disabled(!use3D)
                    Text("VoiceOver を使っている時と、3D表示を切った時は2Dの電卓になります。「視差効果を減らす」がオンの時は、大きな動きを止めます。")
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                }
                .listRowBackground(SheetStyle.card)

                Section("手ごたえ") {
                    Toggle("振動", isOn: $hapticsEnabled)
                    Toggle("キーの音", isOn: $keySoundEnabled)
                }
                .listRowBackground(SheetStyle.card)

                Section("その他") {
                    Button("遊び方の説明をもう一度見る") { hasSeenOnboarding = false }
                        .foregroundColor(.white)
                    if consent.isPrivacyOptionsRequired {
                        Button("広告のプライバシー設定") {
                            Task { await consent.presentPrivacyOptions() }
                        }
                        .foregroundColor(.white)
                    }
                    Button("記録をすべてリセット", role: .destructive) { confirmReset = true }
                }
                .listRowBackground(SheetStyle.card)
            }
            .scrollContentBackground(.hidden)
            .confirmationDialog("レベル・バッジ・図鑑・成績をすべて消します。元に戻せません。", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("すべて消す", role: .destructive) { brain.resetAllRecords() }
                Button("やめる", role: .cancel) {}
            }
        }
    }
}
