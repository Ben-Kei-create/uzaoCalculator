//
//  AdConsentManager.swift
//  UzaoCalucurate
//
//  同意取得 (Google UMP) → ATT 許可リクエスト → AdMob SDK 初期化 の順に実行する。
//  子ども向けではない一般向けアプリとして扱い、ATT が拒否されたら非パーソナライズ広告に切り替える。
//

import SwiftUI
import Combine
import GoogleMobileAds
import UserMessagingPlatform
import AppTrackingTransparency
import UIKit

@MainActor
final class AdConsentManager: ObservableObject {
    /// true になったらバナー広告を読み込んでよい
    @Published private(set) var canShowAds = false
    /// ATT が許可されたときだけ true。拒否・制限時は非パーソナライズ広告
    @Published private(set) var allowsPersonalizedAds = false
    /// EEA などで、設定から同意をやり直す入口が必要なとき true
    @Published private(set) var isPrivacyOptionsRequired = false

    private var hasStarted = false

    func gatherConsentAndStartAds() async {
        guard !hasStarted else { return }
        hasStarted = true

        // 一般向け（子ども向けアプリではない）。COPPA / TFUA はオフ。
        let parameters = RequestParameters()
        parameters.isTaggedForUnderAgeOfConsent = false
        do {
            try await ConsentInformation.shared.requestConsentInfoUpdate(with: parameters)
            try await ConsentForm.loadAndPresentIfRequired(from: nil)
        } catch {
            // 取得に失敗しても、前回までの同意状態で canRequestAds を判定する
        }

        refreshPrivacyOptionsFlag()

        guard ConsentInformation.shared.canRequestAds else { return }

        await waitUntilAppIsActive()

        // ATT: 未決定のときだけダイアログが出る。拒否しても広告と電卓機能は続ける。
        let status = await ATTrackingManager.requestTrackingAuthorization()
        allowsPersonalizedAds = (status == .authorized)

        applyRequestConfiguration()
        await MobileAds.shared.start()
        canShowAds = true
    }

    func presentPrivacyOptions() async {
        do {
            try await ConsentForm.presentPrivacyOptionsForm(from: nil)
        } catch {
            // フォームを出せなくても、既存の同意状態のまま続ける
        }
        refreshPrivacyOptionsFlag()
    }

    /// バナー読み込み用。ATT 拒否時は npa=1 で非パーソナライズ広告を要求する。
    func makeAdRequest() -> Request {
        let request = Request()
        if !allowsPersonalizedAds {
            let extras = Extras()
            extras.additionalParameters = ["npa": "1"]
            request.register(extras)
        }
        return request
    }

    private func applyRequestConfiguration() {
        let configuration = MobileAds.shared.requestConfiguration
        // 子ども向けアプリではない。対象は中高生を含む一般ユーザー。
        configuration.ageRestrictedTreatment = .unspecified
        configuration.maxAdContentRating = .teen
        if !allowsPersonalizedAds {
            configuration.publisherPrivacyPersonalizationState = .disabled
        } else {
            configuration.publisherPrivacyPersonalizationState = .enabled
        }
    }

    private func refreshPrivacyOptionsFlag() {
        isPrivacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }

    /// ATT はアプリが前面のときだけ出せる
    private func waitUntilAppIsActive() async {
        if UIApplication.shared.applicationState == .active { return }
        for await _ in NotificationCenter.default.notifications(named: UIApplication.didBecomeActiveNotification) {
            if UIApplication.shared.applicationState == .active { return }
        }
    }
}
