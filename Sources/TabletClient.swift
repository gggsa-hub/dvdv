import Foundation
import UIKit
import Combine

struct RemoteWindowItem: Identifiable, Hashable {
    let id: String
    let title: String
}

struct RemoteMonitorItem: Identifiable, Hashable {
    let id: Int
    let name: String
}

enum QualityPreset: String, CaseIterable, Identifiable {
    case stable720_30 = "1280,74,30"
    case smooth720_60 = "1280,70,60"
    case smooth900_rt = "1600,72,0"
    case hd1080_rt = "1920,76,0"
    case sharp1080_60 = "1920,88,60"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .stable720_30: return "720p · 30 FPS คงที่ (นิ่งสุด ไม่หลุด)"
        case .smooth720_60: return "720p · 60 FPS คงที่"
        case .smooth900_rt: return "900p · Real-Time ลื่นไว"
        case .hd1080_rt: return "1080p · Real-Time เท่าจอคอม"
        case .sharp1080_60: return "1080p · คมชัดพิเศษ (60 FPS)"
        }
    }

    var params: (width: Int, quality: Int, fps: Int) {
        let p = rawValue.split(separator: ",").compactMap { Int($0) }
        if p.count == 3 { return (p[0], p[1], p[2]) }
        return (1280, 74, 30)
    }
}

enum ColorProfile: String, CaseIterable, Identifiable {
    case srgb = "Standard (sRGB)"
    case p3 = "Vivid (Display P3)"
    case warm = "ถนอมสายตา (Low Blue)"
    case gray = "ขาวดำ (เช็กค่าน้ำหนัก)"

    var id: String { rawValue }
}

final class TabletClient: NSObject, ObservableObject {
    @Published var hostAddress: String {
        didSet { UserDefaults.standard.set(hostAddress, forKey: "prostudio_host") }
    }
    @Published var isConnected: Bool = false
    @Published var statusText: String = "ยังไม่เชื่อมต่อ"
    @Published var connModeLabel: String = "ออฟไลน์"
    @Published var currentFps: Int = 0
    @Published var pcRefreshHz: Int = 60
    @Published var screenAspect: CGFloat = 16.0 / 9.0
    @Published var frameImage: UIImage?

    @Published var windows: [RemoteWindowItem] = []
    @Published var lockedHwnd: String = "0"
    @Published var monitors: [RemoteMonitorItem] = []
    @Published var activeMonitorId: Int = 0

    @Published var qualityPreset: QualityPreset = .stable720_30 {
        didSet { pushMirrorSettings() }
    }
    @Published var colorProfile: ColorProfile = .srgb
    @Published var pressureGamma: Double = 1.0
    @Published var xTouchEnabled: Bool = true
    @Published var fillScreen: Bool = false
    @Published var showTipRing: Bool = true
    @Published var leftHanded: Bool = false
    @Published var toastMessage: String?

    private var session: URLSession!
    private var wsTask: URLSessionWebSocketTask?
    private let decodeQueue = DispatchQueue(label: "com.prostudio.decode", qos: .userInteractive)
    private var frameCounter: Int = 0
    private var fpsTimer: Timer?
    private var pingTimer: Timer?
    private var reconnectWorkItem: DispatchWorkItem?
    private var shouldStayConnected: Bool = false
    private var toastWorkItem: DispatchWorkItem?

    override init() {
        self.hostAddress = UserDefaults.standard.string(forKey: "prostudio_host") ?? "192.168.137.1:8765"
        super.init()
        let cfg = URLSessionConfiguration.default
        cfg.waitsForConnectivity = false
        cfg.timeoutIntervalForRequest = 8
        self.session = URLSession(configuration: cfg, delegate: nil, delegateQueue: OperationQueue())

        fpsTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            let count = self.frameCounter
            self.frameCounter = 0
            DispatchQueue.main.async {
                self.currentFps = count
            }
        }
    }

    deinit {
        fpsTimer?.invalidate()
        pingTimer?.invalidate()
        disconnect()
    }

    func showToast(_ msg: String) {
        DispatchQueue.main.async {
            self.toastMessage = msg
            self.toastWorkItem?.cancel()
            let item = DispatchWorkItem { [weak self] in
                self?.toastMessage = nil
            }
            self.toastWorkItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.25, execute: item)
        }
    }

    func connect() {
        shouldStayConnected = true
        reconnectWorkItem?.cancel()
        wsTask?.cancel(with: .goingAway, reason: nil)

        var cleaned = hostAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        cleaned = cleaned.replacingOccurrences(of: "http://", with: "")
        cleaned = cleaned.replacingOccurrences(of: "https://", with: "")
        cleaned = cleaned.replacingOccurrences(of: "ws://", with: "")
        cleaned = cleaned.replacingOccurrences(of: "/ws", with: "")
        if !cleaned.contains(":") { cleaned += ":8765" }

        guard let url = URL(string: "ws://\(cleaned)/ws") else {
            DispatchQueue.main.async {
                self.statusText = "รูปแบบ IP ไม่ถูกต้อง"
                self.isConnected = false
            }
            return
        }

        DispatchQueue.main.async {
            self.statusText = "กำลังเชื่อม \(cleaned)..."
        }

        let task = session.webSocketTask(with: url)
        task.maximumMessageSize = 8 * 1024 * 1024
        self.wsTask = task
        task.resume()

        startPingLoop()
        receiveLoop(for: task)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            self?.pushMirrorSettings()
            self?.sendAck()
        }
    }

    func disconnect() {
        shouldStayConnected = false
        reconnectWorkItem?.cancel()
        pingTimer?.invalidate()
        pingTimer = nil
        wsTask?.cancel(with: .normalClosure, reason: nil)
        wsTask = nil
        DispatchQueue.main.async {
            self.isConnected = false
            self.connModeLabel = "ออฟไลน์"
            self.statusText = "ตัดการเชื่อมต่อแล้ว"
        }
    }

    private func startPingLoop() {
        DispatchQueue.main.async {
            self.pingTimer?.invalidate()
            self.pingTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
                self?.wsTask?.sendPing { [weak self] err in
                    if err != nil {
                        self?.handleDrop()
                    }
                }
            }
        }
    }

    private func handleDrop() {
        DispatchQueue.main.async {
            if self.isConnected {
                self.isConnected = false
                self.connModeLabel = "ต่อใหม่..."
                self.statusText = "กำลังเชื่อมต่อใหม่..."
            }
            guard self.shouldStayConnected else { return }
            self.reconnectWorkItem?.cancel()
            let item = DispatchWorkItem { [weak self] in
                self?.connect()
            }
            self.reconnectWorkItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: item)
        }
    }

    private func receiveLoop(for task: URLSessionWebSocketTask) {
        task.receive { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .failure:
                self.handleDrop()
            case .success(let message):
                if !self.isConnected {
                    DispatchQueue.main.async {
                        self.isConnected = true
                        self.statusText = "เชื่อมต่อคอมพิวเตอร์แล้ว"
                    }
                }
                switch message {
                case .data(let data):
                    self.decodeQueue.async {
                        if let img = UIImage(data: data) {
                            self.frameCounter += 1
                            DispatchQueue.main.async {
                                self.frameImage = img
                            }
                        }
                        self.sendAck()
                    }
                case .string(let text):
                    self.handleControlJson(text)
                @unknown default:
                    break
                }
                self.receiveLoop(for: task)
            }
        }
    }

    private func handleControlJson(_ text: String) {
        guard let data = text.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = obj["type"] as? String else { return }

        DispatchQueue.main.async {
            if type == "config" {
                if let hz = obj["pc_refresh_hz"] as? Int, hz > 0 { self.pcRefreshHz = hz }
                if let mode = obj["conn_mode"] as? String {
                    if mode == "usb" { self.connModeLabel = "USB \(self.pcRefreshHz)Hz" }
                    else if mode == "hotspot" { self.connModeLabel = "Hotspot \(self.pcRefreshHz)Hz" }
                    else { self.connModeLabel = "Wi-Fi \(self.pcRefreshHz)Hz" }
                }
                if let w = obj["width"] as? Double, let h = obj["height"] as? Double, h > 0 {
                    self.screenAspect = CGFloat(w / h)
                }
                if let rawWins = obj["windows"] as? [[String: Any]] {
                    self.windows = rawWins.compactMap { dict in
                        guard let hwnd = dict["hwnd"] as? String, let title = dict["title"] as? String else { return nil }
                        return RemoteWindowItem(id: hwnd, title: title)
                    }
                }
                if let lh = obj["locked_hwnd"] as? String { self.lockedHwnd = lh }
                if let rawMons = obj["monitors"] as? [[String: Any]] {
                    self.monitors = rawMons.compactMap { dict in
                        guard let id = dict["id"] as? Int, let name = dict["name"] as? String else { return nil }
                        return RemoteMonitorItem(id: id, name: name)
                    }
                }
                if let aid = obj["active_id"] as? Int { self.activeMonitorId = aid }
            } else if type == "bounds" {
                if let hz = obj["pc_refresh_hz"] as? Int, hz > 0 { self.pcRefreshHz = hz }
                if let w = obj["width"] as? Double, let h = obj["height"] as? Double, h > 0 {
                    self.screenAspect = CGFloat(w / h)
                }
            }
        }
    }

    func sendDict(_ dict: [String: Any]) {
        guard let task = wsTask,
              let data = try? JSONSerialization.data(withJSONObject: dict),
              let str = String(data: data, encoding: .utf8) else { return }
        task.send(.string(str)) { _ in }
    }

    func sendAck() {
        wsTask?.send(.string("{\"type\":\"ack\"}")) { _ in }
    }

    func sendKey(_ name: String) {
        sendDict(["type": "key", "name": name])
    }

    func sendPen(action: String, nx: Double, ny: Double, pressure: Double, tiltX: Int, tiltY: Int) {
        let mapped = pow(max(0.0, min(1.0, pressure)), pressureGamma)
        sendDict([
            "type": "pen",
            "action": action,
            "x": nx,
            "y": ny,
            "pressure": mapped,
            "tiltX": tiltX,
            "tiltY": tiltY
        ])
    }

    func sendGesture(mode: String, phase: String, nx: Double = 0.5, ny: Double = 0.5, angle: Double = 0.0) {
        sendDict([
            "type": "gesture",
            "mode": mode,
            "phase": phase,
            "x": nx,
            "y": ny,
            "angle": angle
        ])
    }

    func pushMirrorSettings() {
        let p = qualityPreset.params
        sendDict([
            "type": "mirror",
            "enabled": true,
            "width": p.width,
            "quality": p.quality,
            "fps": p.fps
        ])
    }

    func refreshWindows() {
        sendDict(["type": "refresh_windows"])
    }

    func selectWindow(hwnd: String) {
        lockedHwnd = hwnd
        let title = windows.first(where: { $0.id == hwnd })?.title ?? ""
        sendDict(["type": "set_window", "hwnd": hwnd, "title": title])
        showToast(hwnd == "0" ? "แสดงทั้งหน้าจอ" : "ล็อกเฉพาะโปรแกรมแล้ว")
    }

    func selectMonitor(id: Int) {
        activeMonitorId = id
        sendDict(["type": "set_monitor", "id": id])
    }
}
