//
//  Calculator3DView.swift
//  UzaoCalucurate
//
//  SceneKit の3D電卓を SwiftUI に置くためのラッパー。
//  タッチの判定（キー・ウザオ・ドラッグで回す）と、端末の傾きに合わせた視差をここで扱う。
//

import SwiftUI
import SceneKit
import CoreMotion

/// 画角を画面サイズに合わせ続ける SCNView
final class CalculatorSCNView: SCNView {
    var onLayout: ((CGSize) -> Void)?

    override func layoutSubviews() {
        super.layoutSubviews()
        onLayout?(bounds.size)
    }
}

struct Calculator3DView: UIViewRepresentable {
    let skin: Skin
    let message: String
    let isNewLine: Bool
    let value: String
    let status: String
    let reaction: UzaoReaction
    let tiltEnabled: Bool
    let reduceMotion: Bool
    let onKey: (String) -> Void
    let onPoke: () -> Void
    let onDragged: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> CalculatorSCNView {
        let view = CalculatorSCNView()
        view.backgroundColor = .clear
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.allowsCameraControl = false
        view.isAccessibilityElement = false

        let coordinator = context.coordinator
        coordinator.view = view
        coordinator.parent = self
        coordinator.installScene(skin: skin, reduceMotion: reduceMotion)
        view.onLayout = { [weak coordinator] size in
            guard size.height > 0 else { return }
            coordinator?.calculatorScene?.configureCamera(aspect: size.width / size.height)
        }

        let press = UILongPressGestureRecognizer(target: coordinator, action: #selector(Coordinator.handlePress(_:)))
        press.minimumPressDuration = 0
        press.allowableMovement = .greatestFiniteMagnitude
        view.addGestureRecognizer(press)
        return view
    }

    func updateUIView(_ view: CalculatorSCNView, context: Context) {
        let coordinator = context.coordinator
        coordinator.parent = self
        if coordinator.calculatorScene?.skin != skin || coordinator.installedReduceMotion != reduceMotion {
            coordinator.installScene(skin: skin, reduceMotion: reduceMotion)
        }
        coordinator.updateLCD(message: message, isNew: isNewLine, value: value, status: status)
        if reaction.id != coordinator.lastReactionID {
            coordinator.lastReactionID = reaction.id
            coordinator.calculatorScene?.play(reaction.mood, reduceMotion: reduceMotion)
        }
        coordinator.setMotion(enabled: tiltEnabled && !reduceMotion)
    }

    static func dismantleUIView(_ view: CalculatorSCNView, coordinator: Coordinator) {
        coordinator.setMotion(enabled: false)
    }

    final class Coordinator: NSObject {
        weak var view: CalculatorSCNView?
        var parent: Calculator3DView?
        private(set) var calculatorScene: CalculatorScene?
        private(set) var installedReduceMotion = false
        var lastReactionID = -1

        private var lastLCD: (String, Bool, String, String)?
        private let motion = CMMotionManager()
        private var motionActive = false
        private var smoothedPitch: Float = 0
        private var smoothedRoll: Float = 0

        // タッチの状態
        private var pressedKey: String?
        private var dragStart: CGPoint?
        private var isDragging = false

        func installScene(skin: Skin, reduceMotion: Bool) {
            let scene = CalculatorScene(skin: skin, reduceMotion: reduceMotion)
            calculatorScene = scene
            installedReduceMotion = reduceMotion
            view?.scene = scene.scene
            view?.pointOfView = scene.cameraNode
            if let size = view?.bounds.size, size.height > 0 {
                scene.configureCamera(aspect: size.width / size.height)
            }
            lastLCD = nil
            if let parent {
                updateLCD(message: parent.message, isNew: parent.isNewLine, value: parent.value, status: parent.status)
            }
        }

        func updateLCD(message: String, isNew: Bool, value: String, status: String) {
            if let last = lastLCD, last == (message, isNew, value, status) { return }
            lastLCD = (message, isNew, value, status)
            calculatorScene?.setLCD(message: message, isNew: isNew, value: value, status: status)
        }

        // MARK: Touch

        @objc func handlePress(_ recognizer: UILongPressGestureRecognizer) {
            guard let view, let scene = calculatorScene else { return }
            let point = recognizer.location(in: view)

            switch recognizer.state {
            case .began:
                dragStart = point
                isDragging = false
                pressedKey = nil
                switch hitTarget(at: point, in: view, scene: scene) {
                case .key(let key):
                    pressedKey = key
                    scene.pressKey(key)
                    parent?.onKey(key)
                case .uzao:
                    scene.squashUzao()
                    parent?.onPoke()
                case nil:
                    break
                }

            case .changed:
                // キー以外から指を動かした時だけ、電卓を回す
                guard pressedKey == nil, let start = dragStart else { return }
                let dx = Float(point.x - start.x)
                let dy = Float(point.y - start.y)
                if !isDragging && hypot(dx, dy) > 12 {
                    isDragging = true
                    parent?.onDragged()
                }
                if isDragging {
                    let yaw = max(-0.7, min(0.7, dx * 0.006))
                    let pitch = max(-0.45, min(0.45, dy * 0.004))
                    scene.setDrag(x: pitch, y: yaw)
                }

            case .ended, .cancelled, .failed:
                if isDragging {
                    scene.releaseDrag(reduceMotion: parent?.reduceMotion ?? false)
                }
                pressedKey = nil
                dragStart = nil
                isDragging = false

            default:
                break
            }
        }

        private func hitTarget(at point: CGPoint, in view: SCNView, scene: CalculatorScene) -> CalculatorHitTarget? {
            let options: [SCNHitTestOption: Any] = [.searchMode: SCNHitTestSearchMode.closest.rawValue]
            for result in view.hitTest(point, options: options) {
                if let target = scene.target(for: result.node) {
                    return target
                }
            }
            return nil
        }

        // MARK: Motion（端末の傾きで少しだけ回る）

        func setMotion(enabled: Bool) {
            guard enabled != motionActive else { return }
            motionActive = enabled
            if enabled, motion.isDeviceMotionAvailable {
                motion.deviceMotionUpdateInterval = 1.0 / 30.0
                motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
                    guard let self, let data else { return }
                    // 持っている角度との差分ではなく、絶対角度を弱めて使う（立てて持った時に正面を向くよう、ピッチは中心をずらす）
                    let pitch = Float(max(-0.35, min(0.35, (data.attitude.pitch - 0.9) * 0.25)))
                    let roll = Float(max(-0.35, min(0.35, data.attitude.roll * 0.25)))
                    self.smoothedPitch += (pitch - self.smoothedPitch) * 0.15
                    self.smoothedRoll += (roll - self.smoothedRoll) * 0.15
                    self.calculatorScene?.setTilt(pitch: -self.smoothedPitch, roll: self.smoothedRoll)
                }
            } else {
                motion.stopDeviceMotionUpdates()
                smoothedPitch = 0
                smoothedRoll = 0
                calculatorScene?.setTilt(pitch: 0, roll: 0)
            }
        }
    }
}
