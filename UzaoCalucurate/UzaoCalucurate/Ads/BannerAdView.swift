//
//  BannerAdView.swift
//  UzaoCalucurate
//
//  AdMob バナー広告 (320x50) の SwiftUI ラッパー。
//

import SwiftUI
import GoogleMobileAds

struct BannerAdView: UIViewRepresentable {
    let makeRequest: () -> Request

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = AdConfig.bannerUnitID
        banner.rootViewController = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first?.rootViewController
        banner.load(makeRequest())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {}
}
