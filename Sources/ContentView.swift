import SwiftUI

enum ActivePopover: String {
    case none, brush, select, model3d, layers, view
}

enum HubTab: String, CaseIterable {
    case brushes = "แปรง Stock"
    case tools = "เครื่องมือ 100%"
    case model3d = "3D Models"
    case settings = "เชื่อมต่อ & ตั้งค่า"
}

struct StockItem: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let keyHint: String
    let cmd: String
}

struct ContentView: View {
    @StateObject private var client = TabletClient()
    @State private var activePop: ActivePopover = .none
    @State private var showHub: Bool = true
    @State private var hubTab: HubTab = .settings
    @State private var showFloatMenu: Bool = false
    @State private var pureLed: Bool = false
    @State private var selectedBrushLabel: String = "G-Pen"
    @State private var sizePct: Int = 50
    @State private var opacityBucket: Int = 10
    @State private var eyedropHeld: Bool = false

    private let stockBrushes: [(String, [StockItem])] = [
        ("1. หมวดปากกา (Pen · P)", [
            StockItem(title: "G-Pen", subtitle: "ตัดเส้นมังงะ คมชัด แรงกดละเอียด", keyHint: "P", cmd: "pen"),
            StockItem(title: "Real G-Pen", subtitle: "หัวปากกาคอแร้ง มีผิวกระดาษ", keyHint: "P", cmd: "pen"),
            StockItem(title: "Mapping Pen", subtitle: "เส้นเล็กคม เหมาะกับรายละเอียด", keyHint: "P", cmd: "pen"),
            StockItem(title: "Turnip Pen", subtitle: "เส้นนุ่มสม่ำเสมอ", keyHint: "P", cmd: "pen"),
            StockItem(title: "Textured Pen", subtitle: "เส้นหยาบสไตล์อิลลัสเตรชัน", keyHint: "P", cmd: "pen"),
            StockItem(title: "Calligraphy", subtitle: "หัวตัดเอียง เขียนอักษร", keyHint: "P", cmd: "pen")
        ]),
        ("2. หมวดดินสอ & สีไม้ (Pencil · P)", [
            StockItem(title: "Darker Pencil", subtitle: "ดินสอร่างภาพเข้ม คุมน้ำหนักง่าย", keyHint: "P", cmd: "pencil"),
            StockItem(title: "Real Pencil", subtitle: "รองรับการเอียง Apple Pencil แรเงา", keyHint: "P", cmd: "pencil"),
            StockItem(title: "Mechanical Pencil", subtitle: "ดินสอกดเส้นคมบาง", keyHint: "P", cmd: "pencil"),
            StockItem(title: "Colored Pencil / Pastel", subtitle: "สีไม้ ชอล์ก ชาโคล", keyHint: "P", cmd: "pencil")
        ]),
        ("3. หมวดพู่กัน สีน้ำ สีน้ำมัน แอร์บรัช (Brush · B)", [
            StockItem(title: "Transparent Watercolor", subtitle: "สีน้ำโปร่งแสง เกลี่ยทับชั้น", keyHint: "B", cmd: "brush"),
            StockItem(title: "Dense Watercolor", subtitle: "สีน้ำเข้มข้น ผสมสีบนกระดาษ", keyHint: "B", cmd: "brush"),
            StockItem(title: "Oil Paint / Flat Brush", subtitle: "สีน้ำมัน ลงสีหนา Impasto", keyHint: "B", cmd: "brush"),
            StockItem(title: "Gouache / India Ink", subtitle: "สีโปสเตอร์ & หมึกพู่กันญี่ปุ่น", keyHint: "B", cmd: "brush"),
            StockItem(title: "Soft / Hard Airbrush", subtitle: "แอร์บรัชฟุ้งนุ่ม ไล่แสงเงา", keyHint: "B", cmd: "airbrush"),
            StockItem(title: "Decoration Brushes", subtitle: "ใบไม้ ดอกไม้ โซ่ ประกายแสง", keyHint: "B", cmd: "decoration")
        ]),
        ("4. หมวดเกลี่ย Liquify & ยางลบ (J / E)", [
            StockItem(title: "Blend / Blur / Finger Tip", subtitle: "เกลี่ยสี เบลอ ปาดนิ้ว", keyHint: "J", cmd: "blend"),
            StockItem(title: "Liquify (Push/Expand)", subtitle: "ดัดสัดส่วนใบหน้าและร่างกาย", keyHint: "J", cmd: "liquify"),
            StockItem(title: "Hard / Soft / Vector Eraser", subtitle: "ยางลบคม นุ่ม และเวกเตอร์", keyHint: "E", cmd: "eraser")
        ])
    ]

    private let allTools: [StockItem] = [
        StockItem(title: "เทสี / ไล่เฉด", subtitle: "Fill & Gradient", keyHint: "G", cmd: "fill"),
        StockItem(title: "ดูดสี", subtitle: "Eyedropper", keyHint: "I / Alt", cmd: "eyedropper"),
        StockItem(title: "เลือกพื้นที่", subtitle: "Selection Area", keyHint: "M", cmd: "select"),
        StockItem(title: "ไม้คฑาวิเศษ", subtitle: "Auto Select", keyHint: "W", cmd: "wand"),
        StockItem(title: "ย่อขยาย/หมุน", subtitle: "Transform", keyHint: "Ctrl+T", cmd: "transform"),
        StockItem(title: "ดัดอิสระ", subtitle: "Free Transform", keyHint: "Ctrl+Shift+T", cmd: "free_transform"),
        StockItem(title: "รูปทรง & ไม้บรรทัด", subtitle: "Figure / Ruler", keyHint: "U", cmd: "figure"),
        StockItem(title: "ข้อความ & บอลลูน", subtitle: "Text / Balloon", keyHint: "T", cmd: "text_tool"),
        StockItem(title: "สลับสีหลัก/รอง", subtitle: "Swap Color", keyHint: "X", cmd: "color_swap"),
        StockItem(title: "สีโปร่งใส", subtitle: "Transparent Color", keyHint: "C", cmd: "color_transparent"),
        StockItem(title: "เพิ่มเลเยอร์ใหม่", subtitle: "New Layer", keyHint: "Ctrl+Shift+N", cmd: "new_layer"),
        StockItem(title: "Clip เลเยอร์ล่าง", subtitle: "Clip to Below", keyHint: "Ctrl+Alt+G", cmd: "clip_layer"),
        StockItem(title: "รวมเลเยอร์ลง", subtitle: "Merge Down", keyHint: "Ctrl+E", cmd: "merge_layer"),
        StockItem(title: "ย้ายเลเยอร์", subtitle: "Move Layer", keyHint: "K", cmd: "move_layer"),
        StockItem(title: "บันทึกงาน", subtitle: "Save", keyHint: "Ctrl+S", cmd: "save"),
        StockItem(title: "กระดาษเต็มจอ", subtitle: "ซ่อนพาเนล CSP", keyHint: "Tab", cmd: "toggle_canvas")
    ]

    private let stock3D: [StockItem] = [
        StockItem(title: "3D Drawing Figure (ชาย)", subtitle: "หุ่นอนาโตมีชาย จัดท่าอิสระ", keyHint: "Material > 3D", cmd: "material_3d"),
        StockItem(title: "3D Drawing Figure (หญิง)", subtitle: "หุ่นอนาโตมีหญิง ปรับสัดส่วน", keyHint: "Material > 3D", cmd: "material_3d"),
        StockItem(title: "3D Head Model (หัว 3D)", subtitle: "อนิเมะ / สมจริง / จิบิ", keyHint: "Material > 3D", cmd: "material_3d"),
        StockItem(title: "3D Hand & Pose Presets", subtitle: "ท่ามือและท่าโพสสำเร็จรูป", keyHint: "Material > 3D", cmd: "material_3d"),
        StockItem(title: "3D Primitives (รูปทรง)", subtitle: "Cube / Sphere / Prism / Plane", keyHint: "Material > 3D", cmd: "material_3d"),
        StockItem(title: "3D Backgrounds & Objects", subtitle: "ห้องเรียน ห้องนอน เมือง พร็อพ", keyHint: "Material > 3D", cmd: "material_3d")
    ]

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // พื้นที่จอวาดภาพ Native Apple Pencil
            PencilCanvasView(
                client: client,
                onCanvasTapToDismiss: {
                    let hadOpen = (activePop != .none) || showFloatMenu || showHub
                    if hadOpen {
                        activePop = .none
                        showFloatMenu = false
                        showHub = false
                    }
                    return hadOpen
                },
                onFourFingerTap: {
                    showFloatMenu.toggle()
                }
            )
            .saturation(client.colorProfile == .p3 ? 1.18 : (client.colorProfile == .gray ? 0.0 : 1.0))
            .colorMultiply(client.colorProfile == .warm ? Color(red: 1.0, green: 0.94, blue: 0.85) : .white)
            .ignoresSafeArea()

            // แถบสถานะด้านบน
            VStack {
                topPillView
                    .padding(.top, 8)
                Spacer()
            }

            // แถบเครื่องมือซ้าย-ขวา (สลับฝั่งได้ตามโหมดคนถนัดซ้าย)
            if !pureLed {
                HStack {
                    if client.leftHanded {
                        rightDockView.padding(.leading, 10)
                        Spacer()
                        leftDockView.padding(.trailing, 10)
                    } else {
                        leftDockView.padding(.leading, 10)
                        Spacer()
                        rightDockView.padding(.trailing, 10)
                    }
                }
            }

            // ป๊อปอัปเครื่องมือย่อย (มีปุ่ม ✕ ปิดทุกหน้าต่าง และเปิดค้างตอนเลือกแปรง)
            if activePop != .none {
                HStack {
                    if client.leftHanded {
                        popoverView.padding(.leading, 76)
                        Spacer()
                    } else {
                        Spacer()
                        popoverView.padding(.trailing, 76)
                    }
                }
            }

            // เมนูลอย 4 นิ้ว (X-Touch)
            if showFloatMenu {
                floatMenuView
            }

            // หน้าต่างคลัง Stock 100% & ตั้งค่าการเชื่อมต่อ
            if showHub {
                hubOverlayView
            }

            // Toast แจ้งเตือนสั้นๆ
            if let msg = client.toastMessage {
                VStack {
                    Spacer()
                    Text(msg)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color(red: 0.08, green: 0.1, blue: 0.15).opacity(0.95))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.15), lineWidth: 1))
                        .padding(.bottom, 22)
                }
                .allowsHitTesting(false)
            }
        }
        .onAppear {
            client.connect()
        }
    }

    private var topPillView: some View {
        let targetFps = client.qualityPreset.params.fps > 0 ? client.qualityPreset.params.fps : client.pcRefreshHz
        return HStack(spacing: 8) {
            Circle()
                .fill(client.isConnected ? Color.green : Color.red)
                .frame(width: 8, height: 8)

            if !pureLed {
                Text(client.connModeLabel)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(client.isConnected ? Color(red: 0.53, green: 0.94, blue: 0.67) : Color(red: 0.58, green: 0.77, blue: 0.99))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.white.opacity(0.09))
                    .clipShape(Capsule())

                Text("\(client.currentFps) / \(targetFps) FPS")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)

                Button("คลัง Stock 100%") {
                    activePop = .none
                    hubTab = .brushes
                    showHub = true
                }
                .buttonStyle(PillButtonStyle(highlight: true))

                Button("กระดาษเต็มจอ (Tab)") {
                    client.sendKey("toggle_canvas")
                    client.showToast("สลับกระดาษเต็มจอ (Tab)")
                }
                .buttonStyle(PillButtonStyle(highlight: false))

                Button(client.xTouchEnabled ? "X-Touch" : "X-Touch ปิด") {
                    client.xTouchEnabled.toggle()
                }
                .buttonStyle(PillButtonStyle(highlight: client.xTouchEnabled))
            }

            Button(pureLed ? "แสดงแถบ" : "ซ่อนแถบ") {
                pureLed.toggle()
                if pureLed { activePop = .none }
            }
            .buttonStyle(PillButtonStyle(highlight: false))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color(red: 0.08, green: 0.1, blue: 0.15).opacity(pureLed ? 0.35 : 0.88))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
    }

    private var leftDockView: some View {
        VStack(spacing: 9) {
            // สไลเดอร์ขนาดหัวแปรง
            VerticalStepSlider(title: "ขนาด", valueText: "\(sizePct)%", fillFraction: CGFloat(sizePct) / 100.0) { delta in
                if delta > 0 { client.sendKey("size_up"); sizePct = min(100, sizePct + 4) }
                else if delta < 0 { client.sendKey("size_down"); sizePct = max(5, sizePct - 4) }
            }

            // ปุ่มกดค้างดูดสี (Alt)
            Image(systemName: "eyedropper")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 36, height: 36)
                .background(eyedropHeld ? Color.blue : Color.white.opacity(0.12))
                .cornerRadius(10)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in
                            if !eyedropHeld {
                                eyedropHeld = true
                                client.sendKey("alt_down")
                            }
                        }
                        .onEnded { _ in
                            if eyedropHeld {
                                eyedropHeld = false
                                client.sendKey("alt_up")
                            }
                        }
                )

            // สไลเดอร์ Opacity
            VerticalStepSlider(title: "เข้ม", valueText: "\(opacityBucket * 10)%", fillFraction: CGFloat(opacityBucket) / 10.0) { delta in
                let next = max(1, min(10, opacityBucket + (delta > 0 ? 1 : -1)))
                if next != opacityBucket {
                    opacityBucket = next
                    let digit = next == 10 ? "0" : "\(next)"
                    client.sendKey("opacity_\(digit)")
                }
            }

            Button("X สี") { client.sendKey("color_swap"); client.showToast("สลับสีหลัก/รอง") }
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 38, height: 28)
                .background(Color.white.opacity(0.08))
                .cornerRadius(8)

            Button("C ใส") { client.sendKey("color_transparent"); client.showToast("สีโปร่งใส") }
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 38, height: 28)
                .background(Color.white.opacity(0.08))
                .cornerRadius(8)

            Button { client.sendKey("undo"); client.showToast("Undo") } label: {
                Image(systemName: "arrow.uturn.backward").frame(width: 38, height: 32)
            }.foregroundColor(.white)

            Button { client.sendKey("redo"); client.showToast("Redo") } label: {
                Image(systemName: "arrow.uturn.forward").frame(width: 38, height: 32)
            }.foregroundColor(.white)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 6)
        .background(Color(red: 0.08, green: 0.1, blue: 0.15).opacity(0.88))
        .cornerRadius(26)
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.white.opacity(0.14), lineWidth: 1))
    }

    private var rightDockView: some View {
        VStack(spacing: 5) {
            dockToolBtn(icon: "paintbrush.pointed", label: "แปรง", isActive: activePop == .brush) {
                activePop = (activePop == .brush) ? .none : .brush
                client.sendKey("brush")
            }
            dockToolBtn(icon: "eraser", label: "ยางลบ", isActive: false) {
                activePop = .none; client.sendKey("eraser"); client.showToast("ยางลบ")
            }
            dockToolBtn(icon: "drop.halffull", label: "เกลี่ย", isActive: false) {
                activePop = .none; client.sendKey("blend"); client.showToast("เกลี่ยสี")
            }
            dockToolBtn(icon: "paintpalette", label: "เทสี", isActive: false) {
                activePop = .none; client.sendKey("fill"); client.showToast("เทสี")
            }
            dockToolBtn(icon: "selection.pin.in.out", label: "เลือก", isActive: activePop == .select) {
                activePop = (activePop == .select) ? .none : .select
            }
            dockToolBtn(icon: "cube", label: "3D/วัสดุ", isActive: activePop == .model3d, tint: Color(red: 0.49, green: 0.83, blue: 0.99)) {
                activePop = (activePop == .model3d) ? .none : .model3d
            }
            dockToolBtn(icon: "square.3.layers.3d", label: "เลเยอร์", isActive: activePop == .layers) {
                activePop = (activePop == .layers) ? .none : .layers
            }
            dockToolBtn(icon: "magnifyingglass", label: "มุมมอง", isActive: activePop == .view) {
                activePop = (activePop == .view) ? .none : .view
            }
            dockToolBtn(icon: "gearshape", label: "ตั้งค่า", isActive: false) {
                activePop = .none; hubTab = .settings; showHub = true; client.refreshWindows()
            }
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 5)
        .background(Color(red: 0.08, green: 0.1, blue: 0.15).opacity(0.88))
        .cornerRadius(28)
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.white.opacity(0.14), lineWidth: 1))
    }

    private func dockToolBtn(icon: String, label: String, isActive: Bool, tint: Color = .white, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon).font(.system(size: 16, weight: .semibold))
                Text(label).font(.system(size: 8.5, weight: .semibold))
            }
            .foregroundColor(isActive ? .white : tint)
            .frame(width: 44, height: 42)
            .background(isActive ? Color.blue : Color.clear)
            .cornerRadius(13)
        }
    }

    private var popoverView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(popoverTitle)
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
                if activePop == .brush {
                    Button("Stock") { activePop = .none; hubTab = .brushes; showHub = true }
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Color.white.opacity(0.12)).cornerRadius(8).foregroundColor(.white)
                } else if activePop == .model3d {
                    Button("ดู 3D") { activePop = .none; hubTab = .model3d; showHub = true }
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Color.white.opacity(0.12)).cornerRadius(8).foregroundColor(.white)
                }
                Button { activePop = .none } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 26, height: 26)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                }
            }

            let cols = [GridItem(.flexible()), GridItem(.flexible())]
            LazyVGrid(columns: cols, spacing: 7) {
                ForEach(popoverItems) { item in
                    Button {
                        client.sendKey(item.cmd)
                        client.showToast(item.title)
                        if activePop == .brush {
                            selectedBrushLabel = item.title
                        }
                    } label: {
                        VStack(spacing: 2) {
                            Text(item.title).font(.system(size: 11, weight: .semibold)).lineLimit(1)
                            Text(item.keyHint).font(.system(size: 9)).foregroundColor(.gray)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .padding(.horizontal, 6)
                        .background((activePop == .brush && selectedBrushLabel == item.title) ? Color.blue : Color.white.opacity(0.08))
                        .cornerRadius(10)
                    }
                }
            }
        }
        .padding(12)
        .frame(width: 270)
        .background(Color(red: 0.09, green: 0.11, blue: 0.16).opacity(0.97))
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.15), lineWidth: 1))
        .shadow(radius: 20)
    }

    private var popoverTitle: String {
        switch activePop {
        case .brush: return "แปรงใน Stock & ปากกา"
        case .select: return "เลือกพื้นที่ & ดัดรูป"
        case .model3d: return "3D Models & คลังวัสดุ"
        case .layers: return "เลเยอร์ & บันทึกงาน"
        case .view: return "ขยายจอ & มุมมอง"
        case .none: return ""
        }
    }

    private var popoverItems: [StockItem] {
        switch activePop {
        case .brush:
            return [
                StockItem(title: "ปากกา (G-Pen)", subtitle: "", keyHint: "P", cmd: "pen"),
                StockItem(title: "ดินสอ / สีไม้", subtitle: "", keyHint: "P", cmd: "pencil"),
                StockItem(title: "พู่กัน / สีน้ำ", subtitle: "", keyHint: "B", cmd: "brush"),
                StockItem(title: "แอร์บรัช / ตกแต่ง", subtitle: "", keyHint: "B", cmd: "airbrush"),
                StockItem(title: "◀ แปรงก่อนหน้า", subtitle: "", keyHint: ", (Sub Tool)", cmd: "subtool_prev"),
                StockItem(title: "แปรงถัดไป ▶", subtitle: "", keyHint: ". (Sub Tool)", cmd: "subtool_next"),
                StockItem(title: "เกลี่ย / Liquify", subtitle: "", keyHint: "J", cmd: "blend"),
                StockItem(title: "รูปทรง / ไม้บรรทัด", subtitle: "", keyHint: "U", cmd: "figure")
            ]
        case .select:
            return [
                StockItem(title: "เลือกพื้นที่", subtitle: "", keyHint: "M", cmd: "select"),
                StockItem(title: "ไม้คฑาวิเศษ", subtitle: "", keyHint: "W", cmd: "wand"),
                StockItem(title: "ย่อขยาย/หมุน", subtitle: "", keyHint: "Ctrl+T", cmd: "transform"),
                StockItem(title: "ดัดอิสระ", subtitle: "", keyHint: "Ctrl+Shift+T", cmd: "free_transform"),
                StockItem(title: "ยกเลิกเลือก", subtitle: "", keyHint: "Ctrl+D", cmd: "deselect"),
                StockItem(title: "Copy", subtitle: "", keyHint: "Ctrl+C", cmd: "copy"),
                StockItem(title: "Paste", subtitle: "", keyHint: "Ctrl+V", cmd: "paste"),
                StockItem(title: "Cut", subtitle: "", keyHint: "Ctrl+X", cmd: "cut")
            ]
        case .model3d:
            return [
                StockItem(title: "จัดท่า / กล้อง 3D", subtitle: "", keyHint: "O (Object)", cmd: "object_3d"),
                StockItem(title: "เปิดคลัง 3D", subtitle: "", keyHint: "Ctrl+Shift+M", cmd: "material_3d"),
                StockItem(title: "เปิด/ซ่อนแถบ CSP", subtitle: "", keyHint: "Tab", cmd: "toggle_canvas"),
                StockItem(title: "ย้ายโมเดล 3D", subtitle: "", keyHint: "K", cmd: "move_layer")
            ]
        case .layers:
            return [
                StockItem(title: "เพิ่มเลเยอร์ใหม่", subtitle: "", keyHint: "Ctrl+Shift+N", cmd: "new_layer"),
                StockItem(title: "Clip เลเยอร์ล่าง", subtitle: "", keyHint: "Ctrl+Alt+G", cmd: "clip_layer"),
                StockItem(title: "รวมเลเยอร์ลง", subtitle: "", keyHint: "Ctrl+E", cmd: "merge_layer"),
                StockItem(title: "ย้ายเลเยอร์", subtitle: "", keyHint: "K", cmd: "move_layer"),
                StockItem(title: "ล้างเลเยอร์", subtitle: "", keyHint: "Delete", cmd: "delete"),
                StockItem(title: "บันทึกงาน", subtitle: "", keyHint: "Ctrl+S", cmd: "save")
            ]
        case .view:
            return [
                StockItem(title: "ขยาย +", subtitle: "", keyHint: "Ctrl++", cmd: "zoom_in"),
                StockItem(title: "ย่อ -", subtitle: "", keyHint: "Ctrl+-", cmd: "zoom_out"),
                StockItem(title: "พอดีหน้าจอ", subtitle: "", keyHint: "Ctrl+0", cmd: "zoom_fit"),
                StockItem(title: "ขนาดจริง 100%", subtitle: "", keyHint: "Ctrl+Alt+0", cmd: "zoom_100"),
                StockItem(title: "กระดาษเต็มจอ", subtitle: "", keyHint: "Tab", cmd: "toggle_canvas"),
                StockItem(title: "ซ่อนแถบชื่อ", subtitle: "", keyHint: "Shift+Tab", cmd: "toggle_titlebar")
            ]
        case .none:
            return []
        }
    }

    private var floatMenuView: some View {
        let items: [(String, String, String)] = [
            ("Copy", "Ctrl+C", "copy"), ("Paste", "Ctrl+V", "paste"), ("Cut", "Ctrl+X", "cut"),
            ("Undo", "Ctrl+Z", "undo"), ("Redo", "Ctrl+Y", "redo"), ("Delete", "Del", "delete"),
            ("เต็มจอ", "Tab", "toggle_canvas"), ("Save", "Ctrl+S", "save"), ("ปิด ✕", "ESC", "close")
        ]
        return LazyVGrid(columns: [GridItem(.fixed(82)), GridItem(.fixed(82)), GridItem(.fixed(82))], spacing: 8) {
            ForEach(items, id: \.0) { title, sub, cmd in
                Button {
                    showFloatMenu = false
                    if cmd != "close" { client.sendKey(cmd); client.showToast(title) }
                } label: {
                    VStack(spacing: 2) {
                        Text(title).font(.system(size: 11.5, weight: .bold))
                        Text(sub).font(.system(size: 9)).foregroundColor(.gray)
                    }
                    .foregroundColor(.white)
                    .frame(width: 82, height: 48)
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(10)
                }
            }
        }
        .padding(12)
        .background(Color(red: 0.09, green: 0.11, blue: 0.16).opacity(0.97))
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.16), lineWidth: 1))
    }

    private var hubOverlayView: some View {
        ZStack {
            Color.black.opacity(0.72)
                .ignoresSafeArea()
                .onTapGesture { showHub = false }

            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Pro Studio Tablet · คลังแปรง Stock, เครื่องมือ, 3D & ตั้งค่า 100%")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                        Text(client.statusText)
                            .font(.system(size: 12))
                            .foregroundColor(client.isConnected ? .green : Color(red: 0.58, green: 0.77, blue: 0.99))
                    }
                    Spacer()
                    Button { showHub = false } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 30, height: 30)
                            .background(Color.white.opacity(0.14))
                            .clipShape(Circle())
                    }
                }
                .padding(14)

                Divider().background(Color.white.opacity(0.14))

                HStack(spacing: 8) {
                    ForEach(HubTab.allCases, id: \.self) { tab in
                        Button(tab.rawValue) {
                            hubTab = tab
                            if tab == .settings { client.refreshWindows() }
                        }
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(hubTab == tab ? .white : .gray)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(hubTab == tab ? Color.blue : Color.white.opacity(0.07))
                        .clipShape(Capsule())
                    }
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

                Divider().background(Color.white.opacity(0.14))

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        if hubTab == .brushes {
                            HStack(spacing: 8) {
                                Button("◀ สลับแปรงก่อนหน้า (,)") { client.sendKey("subtool_prev"); client.showToast("แปรงก่อนหน้า") }
                                    .buttonStyle(PillButtonStyle(highlight: false))
                                Button("สลับแปรงถัดไป (.) ▶") { client.sendKey("subtool_next"); client.showToast("แปรงถัดไป") }
                                    .buttonStyle(PillButtonStyle(highlight: false))
                            }
                            ForEach(stockBrushes, id: \.0) { category, items in
                                Text(category).font(.system(size: 12.5, weight: .bold)).foregroundColor(Color(red: 0.49, green: 0.83, blue: 0.99))
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 155), spacing: 8)], spacing: 8) {
                                    ForEach(items) { item in
                                        Button {
                                            selectedBrushLabel = item.title
                                            client.sendKey(item.cmd)
                                            client.showToast("เลือกแปรง: \(item.title)")
                                        } label: {
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(item.title).font(.system(size: 12.5, weight: .bold)).foregroundColor(.white)
                                                Text(item.subtitle).font(.system(size: 10.5)).foregroundColor(.gray).lineLimit(2)
                                                Text("คีย์ \(item.keyHint)").font(.system(size: 10, weight: .semibold)).foregroundColor(Color(red: 0.58, green: 0.77, blue: 0.99))
                                            }
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .padding(10)
                                            .background(selectedBrushLabel == item.title ? Color.blue : Color.white.opacity(0.07))
                                            .cornerRadius(11)
                                        }
                                    }
                                }
                            }
                        } else if hubTab == .tools {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 155), spacing: 8)], spacing: 8) {
                                ForEach(allTools) { item in
                                    Button {
                                        client.sendKey(item.cmd)
                                        client.showToast(item.title)
                                        showHub = false
                                    } label: {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(item.title).font(.system(size: 12.5, weight: .bold)).foregroundColor(.white)
                                            Text(item.subtitle).font(.system(size: 10.5)).foregroundColor(.gray)
                                            Text(item.keyHint).font(.system(size: 10, weight: .semibold)).foregroundColor(Color(red: 0.58, green: 0.77, blue: 0.99))
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(10)
                                        .background(Color.white.opacity(0.07))
                                        .cornerRadius(11)
                                    }
                                }
                            }
                        } else if hubTab == .model3d {
                            HStack(spacing: 8) {
                                Button("เปิดคลัง 3D (Ctrl+Shift+M)") { client.sendKey("material_3d"); showHub = false }
                                    .buttonStyle(PillButtonStyle(highlight: true))
                                Button("จัดท่า 3D (O)") { client.sendKey("object_3d"); showHub = false }
                                    .buttonStyle(PillButtonStyle(highlight: false))
                                Button("เปิด/ซ่อนแถบ CSP (Tab)") { client.sendKey("toggle_canvas"); showHub = false }
                                    .buttonStyle(PillButtonStyle(highlight: false))
                            }
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 170), spacing: 8)], spacing: 8) {
                                ForEach(stock3D) { item in
                                    Button {
                                        client.sendKey(item.cmd)
                                        client.showToast(item.title)
                                        showHub = false
                                    } label: {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(item.title).font(.system(size: 12.5, weight: .bold)).foregroundColor(.white)
                                            Text(item.subtitle).font(.system(size: 10.5)).foregroundColor(.gray)
                                            Text(item.keyHint).font(.system(size: 10, weight: .semibold)).foregroundColor(Color(red: 0.49, green: 0.83, blue: 0.99))
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(10)
                                        .background(Color.white.opacity(0.07))
                                        .cornerRadius(11)
                                    }
                                }
                            }
                        } else {
                            // แท็บเชื่อมต่อ & ตั้งค่า
                            VStack(alignment: .leading, spacing: 12) {
                                Text("ที่อยู่ IP คอมพิวเตอร์ Windows (เช่น 192.168.137.1:8765 หรือ IP Wi-Fi)")
                                    .font(.system(size: 12, weight: .semibold)).foregroundColor(.gray)
                                HStack {
                                    TextField("192.168.137.1:8765", text: $client.hostAddress)
                                        .textFieldStyle(.roundedBorder)
                                        .autocapitalization(.none)
                                        .disableAutocorrection(true)
                                    Button(client.isConnected ? "เชื่อมใหม่" : "เชื่อมต่อ") {
                                        client.connect()
                                    }
                                    .buttonStyle(PillButtonStyle(highlight: true))
                                }

                                Picker("ความคมชัด & FPS", selection: $client.qualityPreset) {
                                    ForEach(QualityPreset.allCases) { q in
                                        Text(q.label).tag(q)
                                    }
                                }
                                .pickerStyle(.menu)

                                if !client.windows.isEmpty {
                                    HStack {
                                        Picker("ล็อกเฉพาะโปรแกรมวาดรูป", selection: Binding(
                                            get: { client.lockedHwnd },
                                            set: { client.selectWindow(hwnd: $0) }
                                        )) {
                                            ForEach(client.windows) { w in
                                                Text(w.title).tag(w.id)
                                            }
                                        }
                                        .pickerStyle(.menu)
                                        Button("หาแอป") { client.refreshWindows() }
                                            .buttonStyle(PillButtonStyle(highlight: false))
                                    }
                                }

                                Picker("โหมดสีจอ (ColorMaster)", selection: $client.colorProfile) {
                                    ForEach(ColorProfile.allCases) { c in
                                        Text(c.rawValue).tag(c)
                                    }
                                }
                                .pickerStyle(.menu)

                                VStack(alignment: .leading) {
                                    Text(String(format: "ความไวแรงกดปากกา: %.1f", client.pressureGamma))
                                        .font(.system(size: 12)).foregroundColor(.gray)
                                    Slider(value: $client.pressureGamma, in: 0.5...1.8, step: 0.1)
                                }

                                Toggle("ขยายภาพเต็มพื้นที่ iPad (Fill Screen)", isOn: $client.fillScreen)
                                Toggle("วงพรีวิวปลายปากกา (Tip Ring)", isOn: $client.showTipRing)
                                Toggle("โหมดคนถนัดซ้าย (สลับแถบซ้าย-ขวา)", isOn: $client.leftHanded)
                            }
                            .foregroundColor(.white)
                        }
                    }
                    .padding(14)
                }

                Divider().background(Color.white.opacity(0.14))

                HStack {
                    Text("แตะพื้นหลังหรือกด ✕ เพื่อปิดหน้านี้")
                        .font(.system(size: 11)).foregroundColor(.gray)
                    Spacer()
                    Button("เริ่มวาดเลย (เข้าสู่กระดาษเต็มจอ)") {
                        showHub = false
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 9)
                    .background(Color.blue)
                    .cornerRadius(12)
                }
                .padding(12)
            }
            .frame(maxWidth: 740, maxHeight: 580)
            .background(Color(red: 0.08, green: 0.1, blue: 0.15))
            .cornerRadius(20)
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.16), lineWidth: 1))
            .padding(18)
        }
    }
}

struct PillButtonStyle: ButtonStyle {
    let highlight: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(highlight ? Color.blue : Color.white.opacity(0.1))
            .clipShape(Capsule())
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
    }
}

struct VerticalStepSlider: View {
    let title: String
    let valueText: String
    let fillFraction: CGFloat
    let onStep: (Int) -> Void

    @State private var lastY: CGFloat?

    var body: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.08))
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.blue.opacity(0.45))
                .frame(height: max(12, 92 * max(0.05, min(1.0, fillFraction))))
            VStack {
                Text(title).font(.system(size: 9, weight: .bold)).foregroundColor(.white)
                Spacer()
                Text(valueText).font(.system(size: 8.5, weight: .semibold)).foregroundColor(Color(red: 0.58, green: 0.77, blue: 0.99))
            }
            .padding(.vertical, 6)
        }
        .frame(width: 36, height: 92)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.14), lineWidth: 1))
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { val in
                    if let prev = lastY {
                        let dy = prev - val.location.y
                        if abs(dy) >= 10 {
                            onStep(dy > 0 ? 1 : -1)
                            lastY = val.location.y
                        }
                    } else {
                        lastY = val.location.y
                    }
                }
                .onEnded { _ in lastY = nil }
        )
    }
}
