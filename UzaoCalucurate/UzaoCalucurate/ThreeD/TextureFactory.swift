//
//  TextureFactory.swift
//  UzaoCalucurate
//
//  3D電卓に貼る画像（キーの文字・液晶・背景）をコードで描く。画像素材は使わない。
//

import UIKit

enum TextureFactory {

    /// キーの表面（文字入り）
    static func keyFace(label: String, background: UIColor, foreground: UIColor,
                        size: CGSize = CGSize(width: 256, height: 232), wide: Bool = false) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let rect = CGRect(origin: .zero, size: size)
            background.setFill()
            context.fill(rect)

            // 上から光が当たっているような、ごく弱いグラデーション
            let colors = [UIColor.white.withAlphaComponent(0.18).cgColor, UIColor.black.withAlphaComponent(0.10).cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                context.cgContext.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0),
                                                     end: CGPoint(x: 0, y: size.height), options: [])
            }

            let fontSize = size.height * (label.count > 1 ? 0.42 : 0.5)
            let font = UIFont.systemFont(ofSize: fontSize, weight: .semibold).rounded()
            let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: foreground]
            let textSize = (label as NSString).size(withAttributes: attributes)
            let x = wide ? size.width * 0.25 - textSize.width / 2 : (size.width - textSize.width) / 2
            let origin = CGPoint(x: x, y: (size.height - textSize.height) / 2)
            (label as NSString).draw(at: origin, withAttributes: attributes)
        }
    }

    /// 下段の液晶（計算結果）
    static func mainLCD(value: String, status: String, background: UIColor, foreground: UIColor,
                        size: CGSize = CGSize(width: 1024, height: 366)) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let rect = CGRect(origin: .zero, size: size)
            background.setFill()
            context.fill(rect)
            drawInnerShadow(in: context.cgContext, rect: rect)

            // 値は収まるまで文字を小さくする
            var fontSize: CGFloat = 200
            var font = UIFont.monospacedSystemFont(ofSize: fontSize, weight: .light)
            let maxWidth = rect.width - 80
            while (value as NSString).size(withAttributes: [.font: font]).width > maxWidth && fontSize > 60 {
                fontSize -= 8
                font = UIFont.monospacedSystemFont(ofSize: fontSize, weight: .light)
            }

            // 液晶の残像（88888…）。今の文字の大きさで、幅いっぱいに
            let charWidth = max(1, ("8" as NSString).size(withAttributes: [.font: font]).width)
            let ghost = String(repeating: "8", count: max(1, Int(maxWidth / charWidth)))
            drawRightAligned(ghost, font: font, color: foreground.withAlphaComponent(0.07),
                             in: rect.insetBy(dx: 40, dy: 0), baselineFromBottom: 50)

            drawRightAligned(value, font: font, color: foreground, in: rect.insetBy(dx: 40, dy: 0), baselineFromBottom: 50)

            if !status.isEmpty {
                let statusFont = UIFont.systemFont(ofSize: 44, weight: .bold)
                (status as NSString).draw(at: CGPoint(x: 36, y: 22),
                                          withAttributes: [.font: statusFont, .foregroundColor: foreground.withAlphaComponent(0.85)])
            }
        }
    }

    /// 上段の液晶（ウザオのひとこと）
    static func messageLCD(text: String, isNew: Bool, background: UIColor, foreground: UIColor,
                           size: CGSize = CGSize(width: 1024, height: 220)) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let rect = CGRect(origin: .zero, size: size)
            background.setFill()
            context.fill(rect)
            drawInnerShadow(in: context.cgContext, rect: rect)

            let textRect = rect.insetBy(dx: 32, dy: 20).inset(by: UIEdgeInsets(top: 0, left: 0, bottom: 0, right: isNew ? 110 : 0))
            var fontSize: CGFloat = 56
            var attributes = messageAttributes(size: fontSize, color: foreground)
            while fontSize > 26 {
                let bounds = (text as NSString).boundingRect(with: CGSize(width: textRect.width, height: .greatestFiniteMagnitude),
                                                             options: [.usesLineFragmentOrigin], attributes: attributes, context: nil)
                if bounds.height <= textRect.height { break }
                fontSize -= 4
                attributes = messageAttributes(size: fontSize, color: foreground)
            }
            (text as NSString).draw(with: textRect, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
                                    attributes: attributes, context: nil)

            if isNew {
                let badgeRect = CGRect(x: rect.maxX - 124, y: 18, width: 100, height: 52)
                let path = UIBezierPath(roundedRect: badgeRect, cornerRadius: 14)
                UIColor(red: 0.95, green: 0.25, blue: 0.3, alpha: 1).setFill()
                path.fill()
                let font = UIFont.systemFont(ofSize: 32, weight: .heavy)
                let label = "NEW" as NSString
                let labelSize = label.size(withAttributes: [.font: font])
                label.draw(at: CGPoint(x: badgeRect.midX - labelSize.width / 2, y: badgeRect.midY - labelSize.height / 2),
                           withAttributes: [.font: font, .foregroundColor: UIColor.white])
            }
        }
    }

    /// 電卓の下に印字するロゴ
    static func brandPlate(color: UIColor, size: CGSize = CGSize(width: 512, height: 64)) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            let font = UIFont.systemFont(ofSize: 40, weight: .heavy).rounded()
            let text = "UzaCal 3D" as NSString
            let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color, .kern: 6]
            let textSize = text.size(withAttributes: attributes)
            text.draw(at: CGPoint(x: (size.width - textSize.width) / 2, y: (size.height - textSize.height) / 2),
                      withAttributes: attributes)
        }
    }

    /// 背景と、金属の映り込み用の縦グラデーション
    static func verticalGradient(top: UIColor, bottom: UIColor, size: CGSize = CGSize(width: 16, height: 512)) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let colors = [top.cgColor, bottom.cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                context.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
        }
    }

    // MARK: - Helpers

    private static func messageAttributes(size: CGFloat, color: UIColor) -> [NSAttributedString.Key: Any] {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byCharWrapping
        paragraph.lineSpacing = 4
        return [
            .font: UIFont.systemFont(ofSize: size, weight: .medium),
            .foregroundColor: color,
            .paragraphStyle: paragraph,
        ]
    }

    private static func drawRightAligned(_ text: String, font: UIFont, color: UIColor, in rect: CGRect, baselineFromBottom: CGFloat) {
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        let size = (text as NSString).size(withAttributes: attributes)
        let origin = CGPoint(x: rect.maxX - size.width, y: rect.maxY - size.height - baselineFromBottom * 0.5)
        (text as NSString).draw(at: origin, withAttributes: attributes)
    }

    private static func drawInnerShadow(in context: CGContext, rect: CGRect) {
        let colors = [UIColor.black.withAlphaComponent(0.22).cgColor, UIColor.clear.cgColor] as CFArray
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) else { return }
        context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: rect.height * 0.35), options: [])
        context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: rect.width * 0.05, y: 0), options: [])
    }
}

private extension UIFont {
    /// 丸ゴシック風（SF Rounded）
    func rounded() -> UIFont {
        guard let descriptor = fontDescriptor.withDesign(.rounded) else { return self }
        return UIFont(descriptor: descriptor, size: pointSize)
    }
}
