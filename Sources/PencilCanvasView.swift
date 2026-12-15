import SwiftUI
import UIKit

struct PencilCanvasView: UIViewRepresentable {
    @ObservedObject var client: TabletClient
    var onCanvasTapToDismiss: () -> Bool
    var onFourFingerTap: () -> Void

    func makeUIView(context: Context) -> PencilCanvasUIView {
        let view = PencilCanvasUIView()
        view.client = client
        view.onCanvasTapToDismiss = onCanvasTapToDismiss
        view.onFourFingerTap = onFourFingerTap
        return view
    }

    func updateUIView(_ uiView: PencilCanvasUIView, context: Context) {
        uiView.client = client
        uiView.onCanvasTapToDismiss = onCanvasTapToDismiss
        uiView.onFourFingerTap = onFourFingerTap
        uiView.updateFrame(image: client.frameImage, fill: client.fillScreen)
    }
}

final class PencilCanvasUIView: UIView {
    weak var client: TabletClient?
    var onCanvasTapToDismiss: (() -> Bool)?
    var onFourFingerTap: (() -> Void)?

    private let imageView = UIImageView()
    private let tipRingLayer = CAShapeLayer()

    private var activePencilTouch: UITouch?
    private var lastPencilTime: TimeInterval = 0
    private var fingerTouches: [UITouch: CGPoint] = [:]
    private var maxFingers: Int = 0
    private var touchStartTime: TimeInterval = 0
    private var touchMoved: Bool = false
    private var gestureMode: String = ""
    private var startDist: CGFloat = 0
    private var lastZoomDist: CGFloat = 0
    private var startAngle: CGFloat = 0
    private var startMid: CGPoint = .zero

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        isMultipleTouchEnabled = true

        imageView.contentMode = .scaleAspectFit
        imageView.backgroundColor = .black
        addSubview(imageView)

        tipRingLayer.fillColor = UIColor.clear.cgColor
        tipRingLayer.strokeColor = UIColor.systemBlue.withAlphaComponent(0.9).cgColor
        tipRingLayer.lineWidth = 1.4
        tipRingLayer.isHidden = true
        layer.addSublayer(tipRingLayer)

        if #available(iOS 13.4, *) {
            let hover = UIHoverGestureRecognizer(target: self, action: #selector(handleHover(_:)))
            addGestureRecognizer(hover)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    override func layoutSubviews() {
        super.layoutSubviews()
        imageView.frame = bounds
    }

    func updateFrame(image: UIImage?, fill: Bool) {
        imageView.contentMode = fill ? .scaleToFill : .scaleAspectFit
        if imageView.image !== image {
            imageView.image = image
        }
    }

    private func activeImageRect() -> CGRect {
        guard let c = client, !c.fillScreen else { return bounds }
        let aspect = max(0.2, c.screenAspect)
        var w = bounds.width
        var h = w / aspect
        if h > bounds.height {
            h = bounds.height
            w = h * aspect
        }
        let x = (bounds.width - w) * 0.5
        let y = (bounds.height - h) * 0.5
        return CGRect(x: x, y: y, width: max(1, w), height: max(1, h))
    }

    private func normalizedPoint(from pt: CGPoint) -> (Double, Double) {
        let r = activeImageRect()
        let nx = Double(max(0, min(1, (pt.x - r.minX) / r.width)))
        let ny = Double(max(0, min(1, (pt.y - r.minY) / r.height)))
        return (nx, ny)
    }

    private func computeTilt(for touch: UITouch) -> (Int, Int) {
        let alt = touch.altitudeAngle // pi/2 = vertical, 0 = flat
        let tiltMag = max(0.0, min(90.0, (Double.pi / 2.0 - Double(alt)) * 180.0 / Double.pi))
        let vec = touch.azimuthUnitVector(in: self)
        let tx = Int((Double(vec.dx) * tiltMag).rounded())
        let ty = Int((Double(vec.dy) * tiltMag).rounded())
        return (max(-90, min(90, tx)), max(-90, min(90, ty)))
    }

    private func showTipRing(at pt: CGPoint?, pressure: Double, isHover: Bool) {
        guard let c = client, c.showTipRing, let pt = pt else {
            tipRingLayer.isHidden = true
            return
        }
        let radius: CGFloat = isHover ? 6 : CGFloat(max(4.0, 4.0 + pressure * 10.0))
        tipRingLayer.path = UIBezierPath(ovalIn: CGRect(x: pt.x - radius, y: pt.y - radius, width: radius * 2, height: radius * 2)).cgPath
        tipRingLayer.strokeColor = (isHover ? UIColor.white.withAlphaComponent(0.65) : UIColor.systemBlue.withAlphaComponent(0.9)).cgColor
        tipRingLayer.isHidden = false
    }

    private func isPalmBlocked() -> Bool {
        return activePencilTouch != nil || (CACurrentMediaTime() - lastPencilTime < 0.32)
    }

    private func endActiveGesture() {
        if gestureMode == "pan" || gestureMode == "rotate" {
            client?.sendGesture(mode: gestureMode, phase: "end")
        }
        gestureMode = ""
    }

    @available(iOS 13.4, *)
    @objc private func handleHover(_ gr: UIHoverGestureRecognizer) {
        guard activePencilTouch == nil else { return }
        if gr.state == .began || gr.state == .changed {
            let pt = gr.location(in: self)
            let (nx, ny) = normalizedPoint(from: pt)
            showTipRing(at: pt, pressure: 0, isHover: true)
            client?.sendPen(action: "hover", nx: nx, ny: ny, pressure: 0, tiltX: 0, tiltY: 0)
        } else {
            showTipRing(at: nil, pressure: 0, isHover: false)
        }
    }

    private func twoFingerStats() -> (mid: CGPoint, dist: CGFloat, angle: CGFloat)? {
        let pts = Array(fingerTouches.keys).map { $0.location(in: self) }
        guard pts.count >= 2 else { return nil }
        let dx = pts[1].x - pts[0].x
        let dy = pts[1].y - pts[0].y
        return (CGPoint(x: (pts[0].x + pts[1].x) * 0.5, y: (pts[0].y + pts[1].y) * 0.5), hypot(dx, dy), atan2(dy, dx))
    }

    private func normAngleDiff(_ a: CGFloat, _ b: CGFloat) -> CGFloat {
        var d = a - b
        while d > .pi { d -= .pi * 2 }
        while d < -.pi { d += .pi * 2 }
        return d
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        let dismissedMenu = onCanvasTapToDismiss?() ?? false

        for touch in touches {
            if touch.type == .pencil {
                endActiveGesture()
                fingerTouches.removeAll()
                activePencilTouch = touch
                lastPencilTime = CACurrentMediaTime()
                let pt = touch.location(in: self)
                let (nx, ny) = normalizedPoint(from: pt)
                let p = touch.maximumPossibleForce > 0 ? Double(touch.force / touch.maximumPossibleForce) : 0.5
                let (tx, ty) = computeTilt(for: touch)
                showTipRing(at: pt, pressure: p, isHover: false)
                client?.sendPen(action: "down", nx: nx, ny: ny, pressure: max(0.02, p), tiltX: tx, tiltY: ty)
            } else {
                if dismissedMenu { return }
                guard let c = client, c.xTouchEnabled, !isPalmBlocked() else { continue }
                if fingerTouches.isEmpty {
                    maxFingers = 0
                    touchStartTime = CACurrentMediaTime()
                    touchMoved = false
                    gestureMode = ""
                }
                fingerTouches[touch] = touch.location(in: self)
                maxFingers = max(maxFingers, fingerTouches.count)
                if fingerTouches.count == 2, let st = twoFingerStats() {
                    startDist = st.dist
                    lastZoomDist = st.dist
                    startAngle = st.angle
                    startMid = st.mid
                }
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            if touch === activePencilTouch {
                lastPencilTime = CACurrentMediaTime()
                let coalesced = event?.coalescedTouches(for: touch) ?? [touch]
                for ct in coalesced {
                    let pt = ct.location(in: self)
                    let (nx, ny) = normalizedPoint(from: pt)
                    let p = ct.maximumPossibleForce > 0 ? Double(ct.force / ct.maximumPossibleForce) : 0.5
                    let (tx, ty) = computeTilt(for: ct)
                    showTipRing(at: pt, pressure: p, isHover: false)
                    client?.sendPen(action: "move", nx: nx, ny: ny, pressure: max(0.02, p), tiltX: tx, tiltY: ty)
                }
            } else if fingerTouches[touch] != nil {
                guard let c = client, c.xTouchEnabled, !isPalmBlocked() else { continue }
                let cur = touch.location(in: self)
                if let start = fingerTouches[touch], hypot(cur.x - start.x, cur.y - start.y) > 14 {
                    touchMoved = true
                }
                if fingerTouches.count == 2, let st = twoFingerStats() {
                    let midMove = hypot(st.mid.x - startMid.x, st.mid.y - startMid.y)
                    let distDiff = abs(st.dist - startDist)
                    let angDiff = abs(normAngleDiff(st.angle, startAngle))
                    if gestureMode.isEmpty {
                        if distDiff > 30 { gestureMode = "zoom" }
                        else if angDiff > 0.16 {
                            gestureMode = "rotate"
                            c.sendGesture(mode: "rotate", phase: "start", angle: Double(st.angle))
                        } else if midMove > 14 {
                            gestureMode = "pan"
                            let (nx, ny) = normalizedPoint(from: st.mid)
                            c.sendGesture(mode: "pan", phase: "start", nx: nx, ny: ny)
                        }
                    }
                    if gestureMode == "pan" {
                        let (nx, ny) = normalizedPoint(from: st.mid)
                        c.sendGesture(mode: "pan", phase: "move", nx: nx, ny: ny)
                    } else if gestureMode == "rotate" {
                        c.sendGesture(mode: "rotate", phase: "move", angle: Double(st.angle))
                    } else if gestureMode == "zoom" {
                        let step = st.dist - lastZoomDist
                        if step > 32 { c.sendKey("zoom_in"); lastZoomDist = st.dist }
                        else if step < -32 { c.sendKey("zoom_out"); lastZoomDist = st.dist }
                    }
                }
            }
        }
    }

    private func finishTouches(_ touches: Set<UITouch>) {
        for touch in touches {
            if touch === activePencilTouch {
                activePencilTouch = nil
                lastPencilTime = CACurrentMediaTime()
                showTipRing(at: nil, pressure: 0, isHover: false)
                let pt = touch.location(in: self)
                let (nx, ny) = normalizedPoint(from: pt)
                client?.sendPen(action: "up", nx: nx, ny: ny, pressure: 0, tiltX: 0, tiltY: 0)
            } else if fingerTouches.removeValue(forKey: touch) != nil {
                if fingerTouches.count < 2 && !gestureMode.isEmpty {
                    endActiveGesture()
                }
                if let c = client, c.xTouchEnabled, !isPalmBlocked(),
                   fingerTouches.isEmpty, !touchMoved,
                   (CACurrentMediaTime() - touchStartTime) < 0.30 {
                    if maxFingers == 2 { c.sendKey("undo"); c.showToast("Undo") }
                    else if maxFingers == 3 { c.sendKey("redo"); c.showToast("Redo") }
                    else if maxFingers >= 4 { onFourFingerTap?() }
                }
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { finishTouches(touches) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { finishTouches(touches) }
}
