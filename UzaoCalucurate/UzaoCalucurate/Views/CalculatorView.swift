//
//  CalculatorView.swift
//  UzaoCalculator
//
//  メイン画面。上：レベルと経験値、遊び方の切り替え／中：3D電卓／下：広告。
//

import SwiftUI
import Combine

struct CalculatorView: View {
    @StateObject private var brain = UzaoBrain()
    @StateObject private var consent = AdConsentManager()

    @AppStorage(SettingsKey.use3D) private var use3D = true
    @AppStorage(SettingsKey.tilt) private var tiltEnabled = true
    @AppStorage(SettingsKey.skin) private var skinID = Skin.default.id
    @AppStorage(SettingsKey.onboarded) private var hasSeenOnboarding = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled

    @State private var activeSheet: ActiveSheet?
    @State private var clock = Date()
    @State private var popup: VerdictEvent?
    @State private var floatingXP: XPGain?

    private let ticker = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()

    enum ActiveSheet: String, Identifiable {
        case badges, settings, skins, records, dex, onboarding
        var id: String { rawValue }
    }

    /// 選んだ着せ替え（まだ解放されていなければクラシック）
    private var skin: Skin {
        let selected = Skin.skin(id: skinID)
        return selected.isUnlocked(atLevel: brain.level) ? selected : .default
    }

    private var show3D: Bool { use3D && !voiceOverEnabled }

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [skin.background.color.opacity(0.85), skin.background.color],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HeaderView(brain: brain,
                           onDex: { activeSheet = .dex },
                           onBadges: { activeSheet = .badges },
                           onSettings: { activeSheet = .settings },
                           onRecords: { activeSheet = .records })
                ModeBar(brain: brain)

                ZStack {
                    if show3D {
                        Calculator3DView(
                            skin: skin,
                            message: brain.uzaoMessage,
                            isNewLine: brain.isNewLine,
                            value: brain.displayValue,
                            status: status,
                            reaction: brain.reaction,
                            tiltEnabled: tiltEnabled,
                            reduceMotion: reduceMotion,
                            onKey: { key in
                                Feedback.keyTap()
                                brain.input(key: key)
                            },
                            onPoke: {
                                Feedback.poke()
                                brain.poke()
                            },
                            onDragged: {}
                        )
                        .accessibilityHidden(true)
                    } else {
                        ClassicCalculatorView(brain: brain, skin: skin, status: status)
                    }

                    VerdictPopupView(event: popup, floatingXP: floatingXP)
                        .allowsHitTesting(false)
                }

                // AdMob バナー (320x50)
                Group {
                    if consent.canShowAds {
                        BannerAdView(makeRequest: { consent.makeAdRequest() })
                    } else {
                        Color.clear
                    }
                }
                .frame(width: 320, height: 50)
            }

            if let toast = brain.toast {
                ToastView(toast: toast)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .id(toast.id)
                    .onTapGesture { brain.dismissToast() }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: brain.toast)
        .task {
            await consent.gatherConsentAndStartAds()
        }
        .onAppear {
            if !hasSeenOnboarding { activeSheet = .onboarding }
        }
        .onChange(of: hasSeenOnboarding) { _, seen in
            // 設定の「説明をもう一度見る」
            guard !seen else { return }
            activeSheet = nil
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 450_000_000)
                activeSheet = .onboarding
            }
        }
        .onReceive(ticker) { date in
            if brain.mode == .timeAttack {
                clock = date
                brain.tick()
            }
        }
        .onChange(of: brain.verdictEvent) { _, event in
            guard let event else { return }
            Feedback.verdict(event.verdict)
            showPopup(event)
        }
        .onChange(of: brain.xpGain) { _, gain in
            floatingXP = gain
        }
        .onChange(of: brain.toast) { _, toast in
            guard let toast else { return }
            Feedback.celebrate()
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 2_600_000_000)
                if brain.toast?.id == toast.id { brain.dismissToast() }
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .badges:
                BadgeListView(badges: brain.badges)
            case .settings:
                SettingsView(brain: brain, consent: consent, onSkins: {
                    activeSheet = nil
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 450_000_000)
                        activeSheet = .skins
                    }
                })
            case .skins:
                SkinPickerView(level: brain.level, selectedID: $skinID) { brain.didChangeSkin() }
            case .records:
                RecordsView(brain: brain)
            case .dex:
                LineDexView(seenIDs: brain.progress.seenLineIDs)
            case .onboarding:
                OnboardingView { hasSeenOnboarding = true; activeSheet = nil }
                    .interactiveDismissDisabled()
            }
        }
        .sheet(item: $brain.sessionResult) { result in
            SessionResultView(result: result,
                              onRetry: { brain.sessionResult = nil; brain.retry() },
                              onClose: { brain.sessionResult = nil; brain.exitSession() })
                .interactiveDismissDisabled()
        }
    }

    /// 下段液晶の左上に出す小さな表示
    private var status: String {
        switch brain.mode {
        case .timeAttack:
            let remaining = max(0, Int(ceil((brain.timeAttackDeadline ?? clock).timeIntervalSince(clock))))
            return "残り\(remaining)秒　○\(brain.sessionPasses)"
        case .drill, .daily:
            let number = min(brain.sessionIndex + 1, brain.sessionTotal)
            return "\(brain.mode.label)　\(number)/\(brain.sessionTotal)　○\(brain.sessionPasses)"
        case .calculator:
            if brain.isEstimating { return "見積もり中" }
            if brain.combo >= 2 { return "\(brain.combo)コンボ" }
            return brain.estimateModeEnabled ? "見積もりON" : ""
        }
    }

    private func showPopup(_ event: VerdictEvent) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { popup = event }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_100_000_000)
            if popup?.id == event.id {
                withAnimation(.easeOut(duration: 0.3)) { popup = nil }
            }
        }
    }
}

// MARK: - Header

private struct HeaderView: View {
    @ObservedObject var brain: UzaoBrain
    let onDex: () -> Void
    let onBadges: () -> Void
    let onSettings: () -> Void
    let onRecords: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onRecords) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle().stroke(Color.white.opacity(0.15), lineWidth: 5)
                        Circle()
                            .trim(from: 0, to: brain.levelProgress)
                            .stroke(Color.orange, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .animation(.easeOut(duration: 0.4), value: brain.levelProgress)
                        VStack(spacing: -2) {
                            Text("Lv").font(.system(size: 9, weight: .bold))
                            Text("\(brain.level)").font(.system(size: 17, weight: .heavy, design: .rounded))
                        }
                        .foregroundColor(.white)
                    }
                    .frame(width: 46, height: 46)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(brain.levelTitle)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text(brain.stats.summary)
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.7))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("レベル\(brain.level)、\(brain.levelTitle)。記録を見る")

            Spacer(minLength: 4)

            HeaderIconButton(symbol: "book.fill", count: nil, label: "セリフ図鑑", action: onDex)
            HeaderIconButton(symbol: "rosette", count: brain.unlockedBadgeCount, label: "バッジ一覧", action: onBadges)
            HeaderIconButton(symbol: "gearshape.fill", count: nil, label: "設定", action: onSettings)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
}

private struct HeaderIconButton: View {
    let symbol: String
    let count: Int?
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Color.white.opacity(0.12)))
                .overlay(alignment: .topTrailing) {
                    if let count, count > 0 {
                        Text("\(count)")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundColor(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(Color.orange))
                            .offset(x: 6, y: -4)
                    }
                }
        }
        .accessibilityLabel(label)
    }
}

// MARK: - Mode bar

private struct ModeBar: View {
    @ObservedObject var brain: UzaoBrain

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if brain.mode.isSession {
                    Chip(title: "やめる", symbol: "xmark", isActive: false, dot: false) {
                        brain.exitSession()
                    }
                    Text(brain.mode.label)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 4)
                } else {
                    Chip(title: brain.estimateModeEnabled ? "見積もりON" : "見積もりOFF",
                         symbol: brain.estimateModeEnabled ? "eye.fill" : "eye.slash",
                         isActive: brain.estimateModeEnabled, dot: false) {
                        brain.estimateModeEnabled.toggle()
                    }
                    .accessibilityIdentifier("estimateModeToggle")
                    Chip(title: brain.hasPlayedDailyToday ? "今日の5問 済" : "今日の5問",
                         symbol: "calendar", isActive: false, dot: !brain.hasPlayedDailyToday) {
                        brain.start(.daily)
                    }
                    Chip(title: "60秒チャレンジ", symbol: "timer", isActive: false, dot: false) {
                        brain.start(.timeAttack)
                    }
                    Menu {
                        ForEach(DrillLevel.allCases) { level in
                            Button {
                                brain.start(.drill(level))
                            } label: {
                                let best = brain.progress.drillBest[level.rawValue] ?? 0
                                Text("\(level.label)（ベスト \(best)/10）")
                            }
                        }
                    } label: {
                        ChipLabel(title: "ドリル", symbol: "book.closed", isActive: false, dot: false)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }
}

private struct Chip: View {
    let title: String
    let symbol: String
    let isActive: Bool
    let dot: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ChipLabel(title: title, symbol: symbol, isActive: isActive, dot: dot)
        }
        .buttonStyle(.plain)
    }
}

private struct ChipLabel: View {
    let title: String
    let symbol: String
    let isActive: Bool
    let dot: Bool

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: symbol)
            Text(title)
        }
        .font(.system(size: 13, weight: .semibold))
        .foregroundColor(isActive ? .black : .white)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Capsule().fill(isActive ? Color.orange : Color.white.opacity(0.14)))
        .overlay(alignment: .topTrailing) {
            if dot {
                Circle().fill(Color.red).frame(width: 9, height: 9).offset(x: 2, y: -2)
                    .accessibilityLabel("未挑戦")
            }
        }
    }
}

// MARK: - Overlays

private struct VerdictPopupView: View {
    let event: VerdictEvent?
    let floatingXP: XPGain?

    var body: some View {
        VStack(spacing: 6) {
            if let event {
                Text(event.verdict.label + (event.verdict.isPass ? "！" : ""))
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .foregroundColor(color(for: event.verdict))
                    .shadow(color: .black.opacity(0.5), radius: 6, x: 0, y: 3)
                if event.combo >= 2 {
                    Text("\(event.combo) COMBO")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundColor(.yellow)
                        .shadow(color: .orange, radius: 8)
                }
            }
            if let floatingXP {
                XPFloatText(gain: floatingXP)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .padding(.bottom, 120)
        .transition(.scale.combined(with: .opacity))
    }

    private func color(for verdict: EstimateVerdict) -> Color {
        switch verdict {
        case .exact: return .yellow
        case .close: return .green
        case .fair: return .mint
        case .rough: return .orange
        case .off: return .red
        }
    }
}

/// 「+12 XP」がふわっと上がって消える
private struct XPFloatText: View {
    let gain: XPGain
    @State private var lifted = false

    var body: some View {
        Text("+\(gain.amount) XP")
            .font(.system(size: 16, weight: .heavy, design: .rounded))
            .foregroundColor(.orange)
            .shadow(color: .black.opacity(0.4), radius: 3)
            .offset(y: lifted ? -40 : 0)
            .opacity(lifted ? 0 : 1)
            .id(gain.id)
            .onAppear {
                lifted = false
                withAnimation(.easeOut(duration: 0.9)) { lifted = true }
            }
            .onChange(of: gain.id) { _, _ in
                lifted = false
                withAnimation(.easeOut(duration: 0.9)) { lifted = true }
            }
    }
}

private struct ToastView: View {
    let toast: GameToast

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: toast.icon)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(.orange)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Color.white.opacity(0.12)))
            VStack(alignment: .leading, spacing: 2) {
                Text(toast.title)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundColor(.white)
                Text(toast.detail)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.85))
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.85)))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.orange.opacity(0.6), lineWidth: 1))
        .padding(.horizontal, 16)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    CalculatorView()
}
