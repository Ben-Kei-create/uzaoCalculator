//
//  CalculatorScene.swift
//  UzaoCalucurate
//
//  SceneKit で組み立てる3D電卓と3Dウザオ。形はすべてコードの基本図形（箱・球・円柱）で作る。
//  アニメーションは SCNAction だけで動かす（描画スレッドで呼ばれるブロックは使わない）。
//

import SceneKit
import UIKit

enum CalculatorHitTarget: Equatable {
    case key(String)
    case uzao
}

final class CalculatorScene {
    let scene = SCNScene()
    let cameraNode = SCNNode()
    private(set) var skin: Skin

    static let keyRows: [[String]] = [
        ["C", "±", "%", "÷"],
        ["7", "8", "9", "×"],
        ["4", "5", "6", "-"],
        ["1", "2", "3", "+"],
        ["0", ".", "="],
    ]

    // 配置（シーンの単位）
    private let bodyWidth: CGFloat = 3.4
    private let bodyHeight: CGFloat = 6.0
    private let bodyDepth: CGFloat = 0.5
    private let keyWidth: CGFloat = 0.62
    private let keyHeight: CGFloat = 0.56
    private let keyDepth: CGFloat = 0.22
    private let columnX: [Float] = [-1.08, -0.36, 0.36, 1.08]
    private let rowY: [Float] = [0.45, -0.21, -0.87, -1.53, -2.19]
    private let keyRestZ: Float = 0.31
    private let keyPressedZ: Float = 0.22

    private let tiltNode = SCNNode()
    private let dragNode = SCNNode()
    private let bodyRoot = SCNNode()
    private var keyNodes: [String: SCNNode] = [:]
    private let subLCDMaterial = SCNMaterial()
    private let mainLCDMaterial = SCNMaterial()

    // ウザオ
    private let uzaoNode = SCNNode()
    private let headNode = SCNNode()
    private let eyeNodes = [SCNNode(), SCNNode()]
    private let pupilNodes = [SCNNode(), SCNNode()]
    private let lidNodes = [SCNNode(), SCNNode()]
    private let mouthNode = SCNNode()
    private let flashNode = SCNNode()
    private let lidRestY: Float = 0.30
    private let lidRestZ: Float = 0.42
    private let eyeX: Float = 0.17

    init(skin: Skin, reduceMotion: Bool) {
        self.skin = skin
        buildEnvironment()
        buildBody()
        buildKeys()
        buildUzao(reduceMotion: reduceMotion)
    }

    // MARK: - Build

    private func buildEnvironment() {
        let top = UIColor(red: skin.background.r + 0.12, green: skin.background.g + 0.12, blue: skin.background.b + 0.14, alpha: 1)
        scene.background.contents = TextureFactory.verticalGradient(top: top, bottom: skin.background.uiColor)
        scene.lightingEnvironment.contents = TextureFactory.verticalGradient(top: UIColor(white: 1, alpha: 1), bottom: UIColor(white: 0.15, alpha: 1))
        scene.lightingEnvironment.intensity = 1.3

        let camera = SCNCamera()
        camera.fieldOfView = 37
        camera.zNear = 0.1
        camera.zFar = 100
        camera.wantsHDR = false
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 0.62, 12)
        scene.rootNode.addChildNode(cameraNode)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 380
        scene.rootNode.addChildNode(ambient)

        let key = SCNNode()
        let keyLight = SCNLight()
        keyLight.type = .directional
        keyLight.intensity = 1100
        keyLight.castsShadow = true
        keyLight.shadowRadius = 5
        keyLight.shadowSampleCount = 8
        keyLight.shadowMapSize = CGSize(width: 2048, height: 2048)
        keyLight.orthographicScale = 6
        keyLight.shadowColor = UIColor(white: 0, alpha: 0.4)
        key.light = keyLight
        key.eulerAngles = SCNVector3(-0.7, -0.45, 0)
        scene.rootNode.addChildNode(key)

        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light?.type = .omni
        fill.light?.intensity = 280
        fill.position = SCNVector3(4, 2, 8)
        scene.rootNode.addChildNode(fill)

        scene.rootNode.addChildNode(tiltNode)
        tiltNode.addChildNode(dragNode)
        dragNode.addChildNode(bodyRoot)
        // 少し後ろに倒して、机に立てかけたように見せる
        bodyRoot.eulerAngles = SCNVector3(-0.12, 0, 0)
    }

    private func pbr(_ color: RGB, metalness: Double? = nil, roughness: Double? = nil) -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = color.uiColor
        material.metalness.contents = NSNumber(value: metalness ?? skin.metalness)
        material.roughness.contents = NSNumber(value: roughness ?? skin.roughness)
        return material
    }

    private func buildBody() {
        let box = SCNBox(width: bodyWidth, height: bodyHeight, length: bodyDepth, chamferRadius: 0.3)
        box.chamferSegmentCount = 6
        box.materials = [pbr(skin.body)]
        let body = SCNNode(geometry: box)
        body.name = "body"
        bodyRoot.addChildNode(body)

        // 液晶の枠
        let bezelBox = SCNBox(width: 3.0, height: 1.95, length: 0.06, chamferRadius: 0.1)
        bezelBox.materials = [pbr(RGB(0.08, 0.08, 0.09), metalness: 0.2, roughness: 0.4)]
        let bezel = SCNNode(geometry: bezelBox)
        bezel.position = SCNVector3(0, 1.95, 0.25)
        bodyRoot.addChildNode(bezel)

        for (material, height, y) in [(subLCDMaterial, CGFloat(0.6), Float(2.5)), (mainLCDMaterial, CGFloat(1.0), Float(1.55))] {
            material.lightingModel = .constant
            material.diffuse.contents = skin.lcd.uiColor
            let plane = SCNPlane(width: 2.8, height: height)
            plane.cornerRadius = 0.05
            plane.materials = [material]
            let node = SCNNode(geometry: plane)
            node.position = SCNVector3(0, y, 0.285)
            bodyRoot.addChildNode(node)
        }

        let brand = SCNPlane(width: 1.4, height: 0.175)
        let brandMaterial = pbr(RGB(1, 1, 1), metalness: 0, roughness: 0.6)
        let isDarkBody = (skin.body.r + skin.body.g + skin.body.b) / 3 < 0.5
        brandMaterial.diffuse.contents = TextureFactory.brandPlate(color: isDarkBody ? UIColor(white: 1, alpha: 0.55) : UIColor(white: 0, alpha: 0.45))
        brand.materials = [brandMaterial]
        let brandNode = SCNNode(geometry: brand)
        brandNode.position = SCNVector3(0, -2.72, 0.253)
        bodyRoot.addChildNode(brandNode)
    }

    private func keyColors(for key: String) -> (RGB, RGB) {
        switch key {
        case "+", "-", "×", "÷", "=": return (skin.operatorKey, skin.operatorLabel)
        case "C", "±", "%": return (skin.functionKey, skin.functionLabel)
        default: return (skin.numberKey, skin.numberLabel)
        }
    }

    private func buildKeys() {
        for (rowIndex, row) in Self.keyRows.enumerated() {
            var column = 0
            for key in row {
                let isWide = key == "0"
                let width = isWide ? keyWidth * 2 + 0.1 : keyWidth
                let x = isWide ? (columnX[0] + columnX[1]) / 2 : columnX[column]
                column += isWide ? 2 : 1

                let (background, foreground) = keyColors(for: key)
                let box = SCNBox(width: width, height: keyHeight, length: keyDepth, chamferRadius: 0.08)
                box.chamferSegmentCount = 4
                let side = pbr(background)
                let face = pbr(background)
                let label = key == "-" ? "−" : key
                let faceSize = isWide ? CGSize(width: 552, height: 232) : CGSize(width: 256, height: 232)
                let image = TextureFactory.keyFace(label: label, background: background.uiColor,
                                                   foreground: foreground.uiColor, size: faceSize, wide: isWide)
                face.diffuse.contents = image
                if skin.glow {
                    face.emission.contents = image
                    face.emission.intensity = 0.55
                }
                // SCNBox の面の順番: 前・右・後・左・上・下
                box.materials = [face, side, side, side, side, side]

                let node = SCNNode(geometry: box)
                node.name = "key:\(key)"
                node.position = SCNVector3(x, rowY[rowIndex], keyRestZ)
                node.castsShadow = true
                bodyRoot.addChildNode(node)
                keyNodes[key] = node
            }
        }
    }

    private func buildUzao(reduceMotion: Bool) {
        uzaoNode.name = "uzao"
        uzaoNode.position = SCNVector3(1.0, 3.45, 0.05)
        bodyRoot.addChildNode(uzaoNode)
        uzaoNode.addChildNode(headNode)

        let headMaterial = pbr(skin.uzao, metalness: 0.05, roughness: 0.35)
        let head = SCNSphere(radius: 0.48)
        head.segmentCount = 48
        head.materials = [headMaterial]
        headNode.geometry = head

        // 赤くなる演出用の膜
        let flash = SCNSphere(radius: 0.495)
        let flashMaterial = SCNMaterial()
        flashMaterial.lightingModel = .constant
        flashMaterial.diffuse.contents = UIColor(red: 1, green: 0.15, blue: 0.1, alpha: 1)
        flash.materials = [flashMaterial]
        flashNode.geometry = flash
        flashNode.opacity = 0
        headNode.addChildNode(flashNode)

        let white = pbr(RGB(1, 1, 1), metalness: 0, roughness: 0.2)
        let black = pbr(RGB(0.05, 0.05, 0.06), metalness: 0, roughness: 0.15)
        let darker = RGB(skin.uzao.r * 0.6, skin.uzao.g * 0.6, skin.uzao.b * 0.6)
        let lidMaterial = pbr(darker, metalness: 0.05, roughness: 0.4)

        for index in 0..<2 {
            let sign: Float = index == 0 ? -1 : 1
            let eye = SCNSphere(radius: 0.12)
            eye.materials = [white]
            eyeNodes[index].geometry = eye
            eyeNodes[index].position = SCNVector3(sign * eyeX, 0.08, 0.40)
            headNode.addChildNode(eyeNodes[index])

            let pupil = SCNSphere(radius: 0.06)
            pupil.materials = [black]
            pupilNodes[index].geometry = pupil
            pupilNodes[index].position = SCNVector3(0, 0, 0.09)
            eyeNodes[index].addChildNode(pupilNodes[index])

            // まぶた兼まゆげ（下ろすと半目になる）
            let lid = SCNBox(width: 0.28, height: 0.12, length: 0.08, chamferRadius: 0.04)
            lid.materials = [lidMaterial]
            lidNodes[index].geometry = lid
            lidNodes[index].position = SCNVector3(sign * eyeX, lidRestY, lidRestZ)
            headNode.addChildNode(lidNodes[index])
        }

        let mouth = SCNBox(width: 0.2, height: 0.045, length: 0.05, chamferRadius: 0.02)
        mouth.materials = [black]
        mouthNode.geometry = mouth
        mouthNode.position = SCNVector3(0, -0.2, 0.43)
        headNode.addChildNode(mouthNode)

        let stick = SCNCylinder(radius: 0.018, height: 0.28)
        stick.materials = [black]
        let stickNode = SCNNode(geometry: stick)
        stickNode.position = SCNVector3(0, 0.58, 0)
        headNode.addChildNode(stickNode)

        let ball = SCNSphere(radius: 0.07)
        ball.materials = [pbr(skin.operatorKey, metalness: 0.2, roughness: 0.3)]
        let ballNode = SCNNode(geometry: ball)
        ballNode.position = SCNVector3(0, 0.75, 0)
        headNode.addChildNode(ballNode)

        // 電卓のふちをつかむ手
        for sign: Float in [-1, 1] {
            let hand = SCNSphere(radius: 0.11)
            hand.materials = [headMaterial]
            let handNode = SCNNode(geometry: hand)
            handNode.position = SCNVector3(sign * 0.3, -0.42, 0.25)
            uzaoNode.addChildNode(handNode)
        }

        if !reduceMotion {
            let up = SCNAction.moveBy(x: 0, y: 0.06, z: 0, duration: 1.4)
            up.timingMode = .easeInEaseOut
            let bob = SCNAction.repeatForever(.sequence([up, up.reversed()]))
            uzaoNode.runAction(bob, forKey: "idle")

            let left = SCNAction.rotateTo(x: 0, y: 0.05, z: 0, duration: 4, usesShortestUnitArc: true)
            left.timingMode = .easeInEaseOut
            let right = SCNAction.rotateTo(x: 0, y: -0.05, z: 0, duration: 4, usesShortestUnitArc: true)
            right.timingMode = .easeInEaseOut
            dragNode.runAction(.repeatForever(.sequence([left, right])), forKey: "drift")
        }
    }

    // MARK: - Camera

    /// 画面の縦横比に合わせて、電卓全体が入るように画角を決める
    func configureCamera(aspect: CGFloat) {
        guard let camera = cameraNode.camera, aspect > 0 else { return }
        let verticalFOV: CGFloat = 37
        let minimumHorizontalFOV: CGFloat = 20
        let halfVertical = verticalFOV / 2 * .pi / 180
        let impliedHorizontal = 2 * atan(tan(halfVertical) * aspect) * 180 / .pi
        if impliedHorizontal < minimumHorizontalFOV {
            camera.projectionDirection = .horizontal
            camera.fieldOfView = minimumHorizontalFOV
        } else {
            camera.projectionDirection = .vertical
            camera.fieldOfView = verticalFOV
        }
    }

    // MARK: - Hit test

    func target(for node: SCNNode) -> CalculatorHitTarget? {
        var current: SCNNode? = node
        while let candidate = current {
            if let name = candidate.name {
                if name.hasPrefix("key:") { return .key(String(name.dropFirst(4))) }
                if name == "uzao" { return .uzao }
            }
            current = candidate.parent
        }
        return nil
    }

    // MARK: - Updates

    func setLCD(message: String, isNew: Bool, value: String, status: String) {
        subLCDMaterial.diffuse.contents = TextureFactory.messageLCD(text: message, isNew: isNew,
                                                                    background: skin.lcd.uiColor, foreground: skin.lcdText.uiColor)
        mainLCDMaterial.diffuse.contents = TextureFactory.mainLCD(value: value, status: status,
                                                                  background: skin.lcd.uiColor, foreground: skin.lcdText.uiColor)
    }

    func pressKey(_ key: String) {
        guard let node = keyNodes[key] else { return }
        node.removeAction(forKey: "press")
        let rest = SCNVector3(node.position.x, node.position.y, keyRestZ)
        let pressed = SCNVector3(node.position.x, node.position.y, keyPressedZ)
        let down = SCNAction.move(to: pressed, duration: 0.04)
        let up = SCNAction.move(to: rest, duration: 0.16)
        up.timingMode = .easeOut
        node.runAction(.sequence([down, up]), forKey: "press")
    }

    func setTilt(pitch: Float, roll: Float) {
        tiltNode.eulerAngles = SCNVector3(pitch, roll, 0)
    }

    func setDrag(x: Float, y: Float) {
        dragNode.removeAction(forKey: "drift")
        dragNode.removeAction(forKey: "release")
        dragNode.eulerAngles = SCNVector3(x, y, 0)
    }

    func releaseDrag(reduceMotion: Bool) {
        let back = SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: reduceMotion ? 0.15 : 0.6, usesShortestUnitArc: true)
        back.timingMode = .easeOut
        dragNode.runAction(back, forKey: "release")
    }

    // MARK: - Uzao moods

    private func resetFace() {
        for node in [headNode, mouthNode, flashNode] + eyeNodes + pupilNodes + lidNodes {
            node.removeAction(forKey: "mood")
        }
        headNode.position = SCNVector3Zero
        headNode.eulerAngles = SCNVector3Zero
        headNode.scale = SCNVector3(1, 1, 1)
        mouthNode.scale = SCNVector3(1, 1, 1)
        flashNode.opacity = 0
        for index in 0..<2 {
            let sign: Float = index == 0 ? -1 : 1
            eyeNodes[index].scale = SCNVector3(1, 1, 1)
            pupilNodes[index].scale = SCNVector3(1, 1, 1)
            pupilNodes[index].position = SCNVector3(0, 0, 0.09)
            lidNodes[index].position = SCNVector3(sign * eyeX, lidRestY, lidRestZ)
            lidNodes[index].eulerAngles = SCNVector3Zero
        }
    }

    private func run(_ node: SCNNode, _ action: SCNAction) {
        node.runAction(action, forKey: "mood")
    }

    /// まぶたを下げて、しばらくして戻す
    private func lids(toY y: Float, z: Float, hold: TimeInterval, tilt: Float = 0) {
        for index in 0..<2 {
            let sign: Float = index == 0 ? -1 : 1
            let rest = SCNVector3(sign * eyeX, lidRestY, lidRestZ)
            let target = SCNVector3(sign * eyeX, y, z)
            let down = SCNAction.group([.move(to: target, duration: 0.15),
                                        .rotateTo(x: 0, y: 0, z: CGFloat(tilt * sign * -1), duration: 0.15)])
            let up = SCNAction.group([.move(to: rest, duration: 0.25),
                                      .rotateTo(x: 0, y: 0, z: 0, duration: 0.25)])
            run(lidNodes[index], .sequence([down, .wait(duration: hold), up]))
        }
    }

    private func eyes(scale: CGFloat, hold: TimeInterval) {
        for eye in eyeNodes {
            run(eye, .sequence([.scale(to: scale, duration: 0.12), .wait(duration: hold), .scale(to: 1, duration: 0.2)]))
        }
    }

    func play(_ mood: UzaoMood, reduceMotion: Bool) {
        resetFace()
        if reduceMotion {
            // 動きを減らす設定では、大きく動かさず表情だけ変える
            switch mood {
            case .smug, .bored: lids(toY: 0.13, z: 0.52, hold: 1.2)
            case .sleepy: eyes(scale: 0.3, hold: 1.5)
            case .annoyed: lids(toY: 0.22, z: 0.5, hold: 1.0, tilt: 0.4)
            case .shocked: eyes(scale: 1.25, hold: 0.8)
            default: break
            }
            return
        }

        switch mood {
        case .neutral:
            let a = SCNAction.rotateTo(x: 0, y: 0.25, z: 0, duration: 0.25, usesShortestUnitArc: true)
            let b = SCNAction.rotateTo(x: 0, y: -0.25, z: 0, duration: 0.35, usesShortestUnitArc: true)
            let c = SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.25, usesShortestUnitArc: true)
            run(headNode, .sequence([a, b, c]))

        case .smug:
            let tilt = SCNAction.rotateTo(x: 0, y: -0.2, z: 0.3, duration: 0.2, usesShortestUnitArc: true)
            let back = SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.3, usesShortestUnitArc: true)
            run(headNode, .sequence([tilt, .wait(duration: 1.3), back]))
            lids(toY: 0.13, z: 0.52, hold: 1.3)
            for pupil in pupilNodes {
                run(pupil, .sequence([.move(to: SCNVector3(0.035, 0, 0.09), duration: 0.15), .wait(duration: 1.3),
                                      .move(to: SCNVector3(0, 0, 0.09), duration: 0.2)]))
            }

        case .impressed:
            let jumpUp = SCNAction.moveBy(x: 0, y: 0.55, z: 0, duration: 0.22)
            jumpUp.timingMode = .easeOut
            let jumpDown = SCNAction.moveBy(x: 0, y: -0.55, z: 0, duration: 0.25)
            jumpDown.timingMode = .easeIn
            let spin = SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 0.47)
            run(headNode, .group([.sequence([jumpUp, jumpDown]), spin]))
            eyes(scale: 1.15, hold: 0.8)

        case .shocked:
            let pop = SCNAction.scale(to: 1.25, duration: 0.08)
            let shakes = SCNAction.sequence([
                .moveBy(x: 0.06, y: 0, z: 0, duration: 0.04), .moveBy(x: -0.12, y: 0, z: 0, duration: 0.06),
                .moveBy(x: 0.12, y: 0, z: 0, duration: 0.06), .moveBy(x: -0.06, y: 0, z: 0, duration: 0.04),
            ])
            run(headNode, .sequence([pop, shakes, .wait(duration: 0.5), .scale(to: 1, duration: 0.2)]))
            lids(toY: 0.36, z: lidRestZ, hold: 0.8)
            for pupil in pupilNodes {
                run(pupil, .sequence([.scale(to: 0.55, duration: 0.08), .wait(duration: 0.9), .scale(to: 1, duration: 0.2)]))
            }
            run(mouthNode, .sequence([.scale(to: 1.8, duration: 0.08), .wait(duration: 0.9), .scale(to: 1, duration: 0.2)]))

        case .bored:
            let droop = SCNAction.rotateTo(x: 0.35, y: 0, z: 0.1, duration: 0.5, usesShortestUnitArc: true)
            droop.timingMode = .easeInEaseOut
            let back = SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.5, usesShortestUnitArc: true)
            run(headNode, .sequence([droop, .wait(duration: 1.4), back]))
            lids(toY: 0.12, z: 0.52, hold: 1.7)

        case .happy:
            let hop = SCNAction.moveBy(x: 0, y: 0.25, z: 0, duration: 0.14)
            hop.timingMode = .easeOut
            let land = SCNAction.moveBy(x: 0, y: -0.25, z: 0, duration: 0.14)
            land.timingMode = .easeIn
            run(headNode, .sequence([hop, land, hop, land]))
            run(mouthNode, .sequence([.scale(to: 1.5, duration: 0.1), .wait(duration: 0.8), .scale(to: 1, duration: 0.2)]))

        case .annoyed:
            let shake = SCNAction.sequence([
                .rotateTo(x: 0, y: 0.35, z: 0, duration: 0.07, usesShortestUnitArc: true),
                .rotateTo(x: 0, y: -0.35, z: 0, duration: 0.1, usesShortestUnitArc: true),
                .rotateTo(x: 0, y: 0.35, z: 0, duration: 0.1, usesShortestUnitArc: true),
                .rotateTo(x: 0, y: -0.35, z: 0, duration: 0.1, usesShortestUnitArc: true),
                .rotateTo(x: 0, y: 0, z: 0, duration: 0.08, usesShortestUnitArc: true),
            ])
            run(headNode, shake)
            run(flashNode, .sequence([.fadeOpacity(to: 0.45, duration: 0.12), .wait(duration: 0.5), .fadeOpacity(to: 0, duration: 0.4)]))
            lids(toY: 0.22, z: 0.5, hold: 1.0, tilt: 0.4)

        case .sleepy:
            let lean = SCNAction.rotateTo(x: 0.1, y: 0, z: 0.4, duration: 0.9, usesShortestUnitArc: true)
            lean.timingMode = .easeInEaseOut
            let back = SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.5, usesShortestUnitArc: true)
            run(headNode, .sequence([lean, .wait(duration: 1.6), back]))
            eyes(scale: 0.3, hold: 2.2)
            lids(toY: 0.12, z: 0.52, hold: 2.2)
        }
    }

    /// タップされた瞬間のつぶれ
    func squashUzao() {
        let squash = SCNAction.scale(to: 0.85, duration: 0.05)
        let back = SCNAction.scale(to: 1.0, duration: 0.18)
        back.timingMode = .easeOut
        uzaoNode.runAction(.sequence([squash, back]), forKey: "squash")
    }
}
