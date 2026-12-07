
// MARK: - 방과후 오락실 (iPad mini 2, iOS 12, 1024x768pt 가로) — 말끔이 v2 (12/7)
// 빌드 때 PVGameLibraryViewController.swift 끝에 붙는다(같은 모듈, 프로젝트 파일 수정 없음). import ImageIO·CoreImage 는 빌드 단계가 파일 머리에 넣는다.
// 재료: 앱 문서 폴더 Documents/오락실/ (모딩 세션 export_ipad.py 내보내기: games.json + images/ + systems/ [+ pad_profiles.json])
// 설계: 드라이브 23_스마트폰모딩/아이패드미니2/98_AI저장소/2026-12/오락실_재료/README_아이패드_화면설계.md (★ 대표 추가 지시 포함)
// 규칙: 그림은 비율 그대로(늘리기·찌그러뜨리기 금지), 패드가 있으면 패드 버튼 표시·패드 조작, 없으면 터치.

// MARK: 배치 값(시안 확정 전 잠정 — 여기만 고치면 된다)

enum ArcadeLayout {
    static let topBar: CGFloat = 44
    static let shelfHeight: CGFloat = 192
    static let hintHeight: CGFloat = 26
    static let coverHeight: CGFloat = 125      // 가운데 표지는 ×1.2 = 150
    static let coverGap: CGFloat = 20
    static let coverMinW: CGFloat = 70
    static let coverMaxW: CGFloat = 200
    static let textLeft: CGFloat = 32
    static let titleSize: CGFloat = 39
    static let lineSize: CGFloat = 18
    static let descSize: CGFloat = 17
    static let descWidth: CGFloat = 590
    static let logoMax = CGSize(width: 310, height: 115)
    static let fade: TimeInterval = 0.25
    static let insertTime: TimeInterval = 1.2
    static let gold = UIColor(red: 0.96, green: 0.78, blue: 0.42, alpha: 1)
    static let green = UIColor(red: 0.18, green: 0.80, blue: 0.36, alpha: 1)
    static let ink = UIColor(red: 0.04, green: 0.04, blue: 0.07, alpha: 1)
}

// MARK: 재료 읽기

struct ArcadeSystem {
    let id: String
    let name: String
    let provenanceID: String
    let images: [String: String]
}

struct ArcadeEntry {
    let game: PVGame
    let title: String
    let line: String
    let desc: String
    let images: [String: String]
    let sizes: [String: CGSize]
    var members: [(label: String, game: PVGame)] = []   // 같은 게임 묶음(디스크 1~4·본편/EX). 비어 있으면 혼자
    var groupKind: String = ""
}

struct ArcadeTab {
    let name: String
    let id: String
    let sys: ArcadeSystem?
}

final class ArcadeStore {
    static var root: URL {
        let docs = PVEmulatorConfiguration.documentsPath
        for name in ["오락실", "Arcade", "ipad_export", "내보내기_ipad_export"] {
            let u = docs.appendingPathComponent(name, isDirectory: true)
            if FileManager.default.fileExists(atPath: u.appendingPathComponent("games.json").path) { return u }
        }
        return docs.appendingPathComponent("오락실", isDirectory: true)
    }

    var systems: [ArcadeSystem] = []
    var groups: [(kind: String, items: [(key: String, label: String)])] = []
    private var metaByMD5: [String: [String: Any]] = [:]
    private var metaByRom: [String: [String: Any]] = [:]

    init() {
        guard let data = try? Data(contentsOf: ArcadeStore.root.appendingPathComponent("games.json")),
              let obj = (try? JSONSerialization.jsonObject(with: data, options: [])) as? [String: Any] else { return }
        for s in (obj["systems"] as? [[String: Any]]) ?? [] {
            var imgs: [String: String] = [:]
            for (k, v) in (s["images"] as? [String: Any]) ?? [:] {
                if let f = (v as? [String: Any])?["file"] as? String { imgs[k] = f }
            }
            systems.append(ArcadeSystem(id: s["id"] as? String ?? "", name: s["name"] as? String ?? "",
                                        provenanceID: s["provenance_system"] as? String ?? "", images: imgs))
        }
        for gr in (obj["groups"] as? [[String: Any]]) ?? [] {
            let items = ((gr["items"] as? [[String: Any]]) ?? []).compactMap { it -> (key: String, label: String)? in
                guard let r = it["rom"] as? String else { return nil }
                return (key: ArcadeStore.key(r), label: it["label"] as? String ?? "")
            }
            if items.count > 1 { groups.append((kind: gr["kind"] as? String ?? "", items: items)) }
        }
        for g in (obj["games"] as? [[String: Any]]) ?? [] {
            if let m = g["rom_md5"] as? String, !m.isEmpty { metaByMD5[m.uppercased()] = g }
            if let r = g["rom"] as? String { metaByRom[ArcadeStore.key(r)] = g }
            if let r = g["rom_import_name"] as? String { metaByRom[ArcadeStore.key(r)] = g }
        }
    }

    static func key(_ path: String) -> String {
        return ((path as NSString).lastPathComponent as NSString).deletingPathExtension.precomposedStringWithCanonicalMapping.lowercased()
    }

    func entry(for g: PVGame) -> ArcadeEntry {
        let m = metaByMD5[g.md5Hash.uppercased()] ?? metaByRom[ArcadeStore.key(g.romPath)]
        var imgs: [String: String] = [:]
        var sizes: [String: CGSize] = [:]
        for (k, v) in (m?["images"] as? [String: Any]) ?? [:] {
            guard let d = v as? [String: Any], let f = d["file"] as? String else { continue }
            imgs[k] = f
            if let s = d["size"] as? [Any], s.count == 2, let w = (s[0] as? NSNumber)?.doubleValue, let h = (s[1] as? NSNumber)?.doubleValue {
                sizes[k] = CGSize(width: w, height: h)
            }
        }
        if let v = m?["manual"] as? String { imgs["manual"] = v }
        let title = (m?["title"] as? String) ?? g.title
        let parts: [String] = [(m?["genre"] as? String) ?? (g.genres ?? ""),
                               (m?["year"] as? String) ?? (g.publishDate ?? ""),
                               (m?["maker"] as? String) ?? (g.publisher ?? g.developer ?? "")]
        let desc = (m?["desc"] as? String) ?? (g.gameDescription ?? "")
        return ArcadeEntry(game: g, title: title, line: parts.filter { !$0.isEmpty }.joined(separator: " · "),
                           desc: desc, images: imgs, sizes: sizes)
    }

    // 묶음의 첫 판 한 칸만 남기고 나머지는 그 칸의 members 로 넣는다
    func collapse(_ list: [ArcadeEntry]) -> [ArcadeEntry] {
        var out = list
        for gr in groups {
            var found: [(label: String, idx: Int)] = []
            for it in gr.items {
                if let i = out.firstIndex(where: { ArcadeStore.key($0.game.romPath) == it.key }) { found.append((label: it.label, idx: i)) }
            }
            guard found.count > 1 else { continue }
            var head = out[found[0].idx]
            head.members = found.map { (label: $0.label, game: out[$0.idx].game) }
            head.groupKind = gr.kind
            out[found[0].idx] = head
            let drop = Set(found.dropFirst().map { $0.idx })
            out = out.enumerated().filter { !drop.contains($0.offset) }.map { $0.element }
        }
        return out
    }

    func url(_ rel: String?) -> URL? {
        guard let rel = rel, !rel.isEmpty else { return nil }
        let u = ArcadeStore.root.appendingPathComponent(rel)
        return FileManager.default.fileExists(atPath: u.path) ? u : nil
    }

    // 그림을 화면 크기로 줄여 읽는다(RAM 1GB). 원본보다 크게 만들지 않는다.
    static func thumb(_ url: URL?, maxPixel: Int) -> UIImage? {
        guard let url = url, let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let opts: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                     kCGImageSourceCreateThumbnailWithTransform: true,
                                     kCGImageSourceShouldCacheImmediately: true,
                                     kCGImageSourceThumbnailMaxPixelSize: maxPixel]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else { return nil }
        return UIImage(cgImage: cg, scale: UIScreen.main.scale, orientation: .up)
    }
}

// MARK: 팩 그림 톤(한 곳에서만) — 노트20 팩 꽂기 연출과 같은 바랜 색

enum PackTone {
    static let context = CIContext(options: nil)
    static func apply(_ img: UIImage?) -> UIImage? {
        guard let img = img, let cg = img.cgImage else { return img }
        var ci = CIImage(cgImage: cg)
        if let f = CIFilter(name: "CIColorControls") {
            f.setValue(ci, forKey: kCIInputImageKey)
            f.setValue(0.82, forKey: kCIInputSaturationKey)
            f.setValue(0.96, forKey: kCIInputContrastKey)
            if let o = f.outputImage { ci = o }
        }
        if let f = CIFilter(name: "CISepiaTone") {
            f.setValue(ci, forKey: kCIInputImageKey)
            f.setValue(0.12, forKey: kCIInputIntensityKey)
            if let o = f.outputImage { ci = o }
        }
        guard let out = context.createCGImage(ci, from: ci.extent) else { return img }
        return UIImage(cgImage: out, scale: img.scale, orientation: .up)
    }
}

// MARK: 비율 그대로 놓기

enum ArcadeFit {
    // box 안에 비율 그대로 가장 크게. bottom = 아래에 붙이기
    static func rect(_ size: CGSize, in box: CGRect, bottom: Bool = false) -> CGRect {
        guard size.width > 0, size.height > 0 else { return box }
        let s = min(box.width / size.width, box.height / size.height)
        let w = size.width * s, h = size.height * s
        let x = box.midX - w / 2
        let y = bottom ? box.maxY - h : box.midY - h / 2
        return CGRect(x: x, y: y, width: w, height: h)
    }
}

// MARK: 패드 (MFi — iOS 12 는 MFi 패드만 GameController 로 잡힌다)

enum PadButton { case a, b, x, y, lb, rb, menu, left, right, up, down, zoomIn, zoomOut, rotL, rotR }

protocol ArcadePadTarget: AnyObject { func pad(_ b: PadButton) }

final class ArcadePad {
    static let shared = ArcadePad()
    weak var target: ArcadePadTarget?
    var onChange: (() -> Void)?
    private var lastX: Float = 0, lastY: Float = 0, lastRX: Float = 0, lastRY: Float = 0
    // 기본 = 리드조이 BLADE PLUS(스위치 배치: 오른쪽 A·아래 B·위 X·왼쪽 Y, 12/7 대표). 
    // iOS 는 위치로 읽는다(아래=buttonA, 오른쪽=buttonB, 왼쪽=buttonX, 위=buttonY) → 스위치 배치면 글자에 맞춰 바꿔 잇는다.
    var labels: [String: String] = ["a": "A", "b": "B", "x": "X", "y": "Y", "lb": "L", "rb": "R", "menu": "+"]
    var nintendo = true

    init() {
        NotificationCenter.default.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] _ in self?.attach(); self?.onChange?() }
        NotificationCenter.default.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: .main) { [weak self] _ in self?.attach(); self?.onChange?() }
        if let data = try? Data(contentsOf: ArcadeStore.root.appendingPathComponent("pad_profiles.json")),
           let obj = (try? JSONSerialization.jsonObject(with: data, options: [])) as? [String: Any] {
            let p = (obj["active"] as? String).flatMap { obj[$0] as? [String: Any] } ?? obj
            for (k, v) in p { if let s = v as? String { labels[k] = s } else if let d = v as? [String: Any], let s = d["name"] as? String { labels[k] = s } }
            if let lay = p["layout"] as? String { nintendo = lay.lowercased().contains("switch") || lay.lowercased().contains("nintendo") }
        }
    }

    var connected: Bool { return !GCController.controllers().isEmpty || BLEPad.shared.active }
    func name(_ k: String) -> String { return labels[k] ?? k.uppercased() }

    // 오락실이 보일 때만 붙이고, 게임으로 넘어가기 전에 뗀다(에뮬 조작과 겹치지 않게)
    func attach() {
        detach()
        guard target != nil, let c = GCController.controllers().first else { return }
        let press: (PadButton) -> GCControllerButtonValueChangedHandler = { b in
            return { [weak self] _, _, pressed in if pressed { DispatchQueue.main.async { self?.target?.pad(b) } } }
        }
        if let g = c.extendedGamepad {
            g.buttonA.valueChangedHandler = press(nintendo ? .b : .a)
            g.buttonB.valueChangedHandler = press(nintendo ? .a : .b)
            g.buttonX.valueChangedHandler = press(nintendo ? .y : .x)
            g.buttonY.valueChangedHandler = press(nintendo ? .x : .y)
            g.leftShoulder.valueChangedHandler = press(.lb)
            g.rightShoulder.valueChangedHandler = press(.rb)
            g.dpad.valueChangedHandler = { [weak self] _, x, y in self?.stick(x, y) }
            // 노트20과 같게(대표 12/7): 왼쪽 스틱·L3/R3·L2/R2 는 쓰지 않는다. 오른쪽 스틱 위아래 = 확대·축소, 좌우 튕기기 = 90° 돌리기
            g.rightThumbstick.valueChangedHandler = { [weak self] _, x, y in self?.rightStick(x, y) }
        } else if let g = c.gamepad {
            g.buttonA.valueChangedHandler = press(nintendo ? .b : .a)
            g.buttonB.valueChangedHandler = press(nintendo ? .a : .b)
            g.buttonX.valueChangedHandler = press(nintendo ? .y : .x)
            g.buttonY.valueChangedHandler = press(nintendo ? .x : .y)
            g.leftShoulder.valueChangedHandler = press(.lb)
            g.rightShoulder.valueChangedHandler = press(.rb)
            g.dpad.valueChangedHandler = { [weak self] _, x, y in self?.stick(x, y) }
        }
        c.controllerPausedHandler = { [weak self] _ in DispatchQueue.main.async { self?.target?.pad(.menu) } }
    }

    func detach() {
        for c in GCController.controllers() {
            if let g = c.extendedGamepad {
                for b in [g.buttonA, g.buttonB, g.buttonX, g.buttonY, g.leftShoulder, g.rightShoulder] { b.valueChangedHandler = nil }
                g.dpad.valueChangedHandler = nil
                g.leftThumbstick.valueChangedHandler = nil
                g.rightThumbstick.valueChangedHandler = nil
                if #available(iOS 12.1, *) { g.rightThumbstickButton?.valueChangedHandler = nil }
            } else if let g = c.gamepad {
                for b in [g.buttonA, g.buttonB, g.buttonX, g.buttonY, g.leftShoulder, g.rightShoulder] { b.valueChangedHandler = nil }
                g.dpad.valueChangedHandler = nil
            }
            c.controllerPausedHandler = nil
        }
    }

    private func stick(_ x: Float, _ y: Float) {
        var fire: PadButton?
        if x > 0.5 && lastX <= 0.5 { fire = .right }
        if x < -0.5 && lastX >= -0.5 { fire = .left }
        if y > 0.5 && lastY <= 0.5 { fire = .up }
        if y < -0.5 && lastY >= -0.5 { fire = .down }
        lastX = x; lastY = y
        if let f = fire { DispatchQueue.main.async { self.target?.pad(f) } }
    }
    private func rightStick(_ x: Float, _ y: Float) {
        var fire: PadButton?
        if y > 0.5 && lastRY <= 0.5 { fire = .zoomIn }
        if y < -0.5 && lastRY >= -0.5 { fire = .zoomOut }
        if x > 0.6 && lastRX <= 0.6 { fire = .rotR }
        if x < -0.6 && lastRX >= -0.6 { fire = .rotL }
        lastRX = x; lastRY = y
        if let f = fire { DispatchQueue.main.async { self.target?.pad(f) } }
    }
}

// MARK: 표지 칸

final class ArcadeCoverCell: UICollectionViewCell {
    let imageView = UIImageView()
    let label = UILabel()
    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = UIColor(white: 0.14, alpha: 1)
        contentView.layer.cornerRadius = 4
        contentView.clipsToBounds = true
        imageView.contentMode = .scaleAspectFit     // 비율 그대로
        label.textColor = .white
        label.font = UIFont.boldSystemFont(ofSize: 13)
        label.numberOfLines = 4
        label.textAlignment = .center
        contentView.addSubview(imageView)
        contentView.addSubview(label)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() {
        super.layoutSubviews()
        imageView.frame = contentView.bounds
        label.frame = contentView.bounds.insetBy(dx: 6, dy: 6)
    }
    func setChosen(_ on: Bool) {
        contentView.layer.borderWidth = on ? 3 : 0
        contentView.layer.borderColor = UIColor.white.cgColor
    }
}

// MARK: 가운데 칸이 크게 보이는 가로 줄 배치

final class ArcadeShelfLayout: UICollectionViewFlowLayout {
    override init() {
        super.init()
        scrollDirection = .horizontal
        minimumLineSpacing = ArcadeLayout.coverGap
    }
    required init?(coder: NSCoder) { fatalError() }
    override func shouldInvalidateLayout(forBoundsChange newBounds: CGRect) -> Bool { return true }
    override func layoutAttributesForElements(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? {
        guard let cv = collectionView, let attrs = super.layoutAttributesForElements(in: rect.insetBy(dx: -250, dy: 0)) else { return nil }
        let mid = cv.contentOffset.x + cv.bounds.width / 2
        return attrs.map { a in
            let c = a.copy() as! UICollectionViewLayoutAttributes
            let d = min(abs(c.center.x - mid) / 120, 1)
            let s = 1.2 - 0.2 * d
            c.transform = CGAffineTransform(scaleX: s, y: s)
            c.zIndex = Int(100 - d * 100)
            return c
        }
    }
    override func targetContentOffset(forProposedContentOffset p: CGPoint, withScrollingVelocity v: CGPoint) -> CGPoint {
        guard let cv = collectionView,
              let attrs = super.layoutAttributesForElements(in: CGRect(x: p.x - cv.bounds.width, y: 0, width: cv.bounds.width * 3, height: cv.bounds.height)),
              !attrs.isEmpty else { return p }
        let mid = p.x + cv.bounds.width / 2
        let best = attrs.min { abs($0.center.x - mid) < abs($1.center.x - mid) }!
        return CGPoint(x: best.center.x - cv.bounds.width / 2, y: p.y)
    }
}

// MARK: 홈

final class ArcadeViewController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, ArcadePadTarget {
    weak var library: PVGameLibraryViewController?
    let store = ArcadeStore()
    var tabs: [ArcadeTab] = []
    var entries: [ArcadeEntry] = []
    var tabIndex = 0
    var current = 0
    var token: NotificationToken?
    var clockTimer: Timer?
    var launching = false
    let coverCache = NSCache<NSString, UIImage>()

    let heroBlur = UIImageView()
    let heroView = UIImageView()
    let topShade = CAGradientLayer()
    let bottomShade = CAGradientLayer()
    let appLabel = UILabel()
    let tabBar = UIStackView()
    let countLabel = UILabel()
    let logoView = UIImageView()
    let titleLabel = UILabel()
    let lineLabel = UILabel()
    let descLabel = UILabel()
    let playButton = UIButton(type: .custom)
    let packButton = UIButton(type: .custom)
    let favButton = UIButton(type: .custom)
    var favOnly = false
    let shelfBack = UIView()
    let hintLabel = UILabel()
    let emptyLabel = UILabel()
    let menuButton = UIButton(type: .custom)
    var shelf: UICollectionView!
    var heroSize = CGSize.zero

    override var prefersStatusBarHidden: Bool { return true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { return .landscape }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ArcadeLayout.ink

        heroBlur.contentMode = .scaleAspectFill
        heroBlur.clipsToBounds = true
        heroBlur.alpha = 0.45
        view.addSubview(heroBlur)
        let blur = UIVisualEffectView(effect: UIBlurEffect(style: .dark))
        blur.tag = 77
        view.addSubview(blur)
        heroView.contentMode = .scaleAspectFit
        view.addSubview(heroView)
        topShade.colors = [UIColor(white: 0, alpha: 0.75).cgColor, UIColor.clear.cgColor]
        bottomShade.colors = [UIColor.clear.cgColor, UIColor(white: 0, alpha: 0.85).cgColor]
        bottomShade.locations = [0.45, 1]
        view.layer.addSublayer(topShade)
        view.layer.addSublayer(bottomShade)

        appLabel.text = "방과후 오락실"
        appLabel.font = UIFont.boldSystemFont(ofSize: 20)
        appLabel.textColor = .white
        view.addSubview(appLabel)
        tabBar.axis = .horizontal
        tabBar.spacing = 4
        tabBar.distribution = .fillProportionally
        view.addSubview(tabBar)
        countLabel.font = UIFont.systemFont(ofSize: 16)
        countLabel.textColor = UIColor(white: 0.9, alpha: 1)
        countLabel.textAlignment = .right
        view.addSubview(countLabel)
        menuButton.setTitle("☰", for: .normal)
        menuButton.titleLabel?.font = UIFont.systemFont(ofSize: 22)
        menuButton.addTarget(self, action: #selector(openOriginal), for: .touchUpInside)
        let hidPress = UILongPressGestureRecognizer(target: self, action: #selector(openHIDTest(_:)))
        hidPress.minimumPressDuration = 1.5
        menuButton.addGestureRecognizer(hidPress)
        view.addSubview(menuButton)

        logoView.contentMode = .scaleAspectFit
        view.addSubview(logoView)
        titleLabel.font = UIFont.boldSystemFont(ofSize: ArcadeLayout.titleSize)
        titleLabel.textColor = .white
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.6
        lineLabel.font = UIFont.systemFont(ofSize: ArcadeLayout.lineSize)
        lineLabel.textColor = ArcadeLayout.gold
        descLabel.font = UIFont.systemFont(ofSize: ArcadeLayout.descSize)
        descLabel.textColor = UIColor(white: 0.92, alpha: 1)
        descLabel.numberOfLines = 2
        descLabel.lineBreakMode = .byTruncatingTail
        for l in [titleLabel, lineLabel, descLabel] {
            l.layer.shadowColor = UIColor.black.cgColor
            l.layer.shadowOpacity = 0.9
            l.layer.shadowRadius = 3
            l.layer.shadowOffset = .zero
            view.addSubview(l)
        }
        playButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 24)
        playButton.setTitleColor(.black, for: .normal)
        playButton.backgroundColor = ArcadeLayout.green
        playButton.layer.cornerRadius = 25
        playButton.addTarget(self, action: #selector(play), for: .touchUpInside)
        view.addSubview(playButton)
        packButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 22)
        packButton.setTitleColor(.white, for: .normal)
        packButton.backgroundColor = UIColor(white: 0, alpha: 0.35)
        packButton.layer.cornerRadius = 25
        packButton.layer.borderWidth = 2
        packButton.layer.borderColor = UIColor(white: 1, alpha: 0.8).cgColor
        packButton.addTarget(self, action: #selector(openPack), for: .touchUpInside)
        view.addSubview(packButton)
        favButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 22)
        favButton.setTitleColor(.white, for: .normal)
        favButton.backgroundColor = UIColor(white: 0, alpha: 0.35)
        favButton.layer.cornerRadius = 25
        favButton.addTarget(self, action: #selector(toggleFav), for: .touchUpInside)
        favButton.addGestureRecognizer(UILongPressGestureRecognizer(target: self, action: #selector(favLongPress(_:))))
        view.addSubview(favButton)

        shelfBack.backgroundColor = ArcadeLayout.ink
        view.addSubview(shelfBack)
        shelf = UICollectionView(frame: .zero, collectionViewLayout: ArcadeShelfLayout())
        shelf.backgroundColor = .clear
        shelf.showsHorizontalScrollIndicator = false
        shelf.decelerationRate = .fast
        shelf.register(ArcadeCoverCell.self, forCellWithReuseIdentifier: "c")
        shelf.dataSource = self
        shelf.delegate = self
        view.addSubview(shelf)
        hintLabel.font = UIFont.systemFont(ofSize: 14)
        hintLabel.textColor = UIColor(white: 0.8, alpha: 1)
        view.addSubview(hintLabel)
        emptyLabel.text = "아직 게임이 없습니다.\n오른쪽 위 ☰ 를 눌러 원래 화면에서 게임을 넣어 주세요."
        emptyLabel.textColor = .white
        emptyLabel.font = UIFont.systemFont(ofSize: 20)
        emptyLabel.numberOfLines = 0
        emptyLabel.textAlignment = .center
        view.addSubview(emptyLabel)
        view.bringSubviewToFront(menuButton)

        let swl = UISwipeGestureRecognizer(target: self, action: #selector(swipeSystem(_:)))
        swl.direction = .left
        let swr = UISwipeGestureRecognizer(target: self, action: #selector(swipeSystem(_:)))
        swr.direction = .right
        view.addGestureRecognizer(swl)
        view.addGestureRecognizer(swr)

        ArcadePad.shared.onChange = { [weak self] in self?.updateHint() }
        token = RomDatabase.sharedInstance.realm.objects(PVGame.self).observe { [weak self] change in
            if case .update = change { self?.reloadTabs() }
        }
        reloadTabs()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        launching = false
        clockTimer?.invalidate()
        clockTimer = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in self?.updateCount() }
        updateCount()
    }
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if presentedViewController == nil { ArcadePad.shared.target = self }
        ArcadePad.shared.attach()
        updateHint()
    }
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        clockTimer?.invalidate()
    }
    deinit { token?.invalidate() }

    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        coverCache.removeAllObjects()
    }

    var heroBox: CGRect {
        let w = view.bounds.width, h = view.bounds.height
        return CGRect(x: 0, y: 0, width: w, height: h - ArcadeLayout.shelfHeight)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let w = view.bounds.width, h = view.bounds.height
        let box = heroBox
        heroBlur.frame = box
        view.viewWithTag(77)?.frame = box
        layoutHero()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        topShade.frame = CGRect(x: 0, y: 0, width: w, height: 90)
        bottomShade.frame = box
        CATransaction.commit()
        appLabel.frame = CGRect(x: 20, y: 7, width: 130, height: 30)
        tabBar.frame = CGRect(x: 160, y: 5, width: w - 160 - 190, height: 34)
        countLabel.frame = CGRect(x: w - 190, y: 7, width: 135, height: 30)
        menuButton.frame = CGRect(x: w - 50, y: 3, width: 40, height: 38)
        let L = ArcadeLayout.textLeft
        let baseY = box.height - 245
        logoView.frame = CGRect(x: L, y: max(ArcadeLayout.topBar + 12, baseY - ArcadeLayout.logoMax.height - 10),
                                width: ArcadeLayout.logoMax.width, height: ArcadeLayout.logoMax.height)
        titleLabel.frame = CGRect(x: L, y: baseY, width: 720, height: 48)
        lineLabel.frame = CGRect(x: L, y: baseY + 52, width: 720, height: 24)
        descLabel.frame = CGRect(x: L, y: baseY + 82, width: ArcadeLayout.descWidth, height: 46)
        playButton.frame = CGRect(x: L, y: baseY + 142, width: 190, height: 50)
        favButton.frame = CGRect(x: L + 206, y: baseY + 142, width: 200, height: 50)
        packButton.frame = CGRect(x: L + 422, y: baseY + 142, width: 170, height: 50)
        shelfBack.frame = CGRect(x: 0, y: box.maxY, width: w, height: h - box.maxY)
        shelf.frame = CGRect(x: 0, y: box.maxY + 4, width: w, height: ArcadeLayout.shelfHeight - ArcadeLayout.hintHeight - 4)
        shelf.contentInset = UIEdgeInsets(top: 0, left: w / 2 - ArcadeLayout.coverMinW / 2, bottom: 0, right: w / 2 - ArcadeLayout.coverMinW / 2)
        hintLabel.frame = CGRect(x: 20, y: h - ArcadeLayout.hintHeight, width: w - 40, height: ArcadeLayout.hintHeight - 4)
        emptyLabel.frame = view.bounds
    }

    // 큰 그림: 가로 꽉 채우고 비율 그대로, 남는 위쪽은 흐린 같은 그림(늘리기 금지)
    func layoutHero() {
        let box = heroBox
        guard heroSize.width > 0 else { heroView.frame = box; return }
        let wide = CGRect(x: 0, y: box.maxY - box.width * heroSize.height / heroSize.width,
                          width: box.width, height: box.width * heroSize.height / heroSize.width)
        heroView.frame = wide.height <= box.height ? wide : ArcadeFit.rect(heroSize, in: box)
    }

    // MARK: 데이터

    func reloadTabs() {
        let all = RomDatabase.sharedInstance.realm.objects(PVGame.self)
        var present = Set<String>()
        for g in all { present.insert(g.systemIdentifier) }
        var t: [ArcadeTab] = []
        for s in store.systems where present.contains(s.provenanceID) {
            t.append(ArcadeTab(name: s.name, id: s.provenanceID, sys: s))
        }
        var rest: [ArcadeTab] = []
        for id in present where !t.contains(where: { $0.id == id }) {
            let name = all.filter("systemIdentifier == %@", id).first?.system?.name ?? id
            rest.append(ArcadeTab(name: name, id: id, sys: nil))
        }
        tabs = t + rest.sorted { $0.name < $1.name }
        if tabIndex >= tabs.count { tabIndex = 0 }
        buildTabBar()
        loadEntries()
    }

    func buildTabBar() {
        tabBar.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let small = tabs.count > 4
        for (i, t) in tabs.enumerated() {
            let b = UIButton(type: .custom)
            b.tag = i
            b.setTitle(" \(t.name) ", for: .normal)
            let size: CGFloat = small ? 14 : 17
            b.titleLabel?.font = i == tabIndex ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size)
            b.titleLabel?.adjustsFontSizeToFitWidth = true
            b.titleLabel?.minimumScaleFactor = 0.7
            b.setTitleColor(i == tabIndex ? .white : UIColor(white: 0.75, alpha: 1), for: .normal)
            b.backgroundColor = i == tabIndex ? UIColor(white: 1, alpha: 0.22) : .clear
            b.layer.cornerRadius = 17
            b.addTarget(self, action: #selector(tabTapped(_:)), for: .touchUpInside)
            tabBar.addArrangedSubview(b)
        }
    }

    func loadEntries() {
        if tabs.isEmpty {
            entries = []
        } else {
            let games = RomDatabase.sharedInstance.realm.objects(PVGame.self).filter("systemIdentifier == %@", tabs[tabIndex].id)
            entries = store.collapse(games.map { self.store.entry(for: $0) }.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending })
            if favOnly { entries = entries.filter { ArcadeFavs.has($0.game) } }
        }
        let empty = entries.isEmpty
        emptyLabel.isHidden = !empty
        emptyLabel.text = favOnly ? "이 기종에는 즐겨찾기한 게임이 없습니다.\n「즐겨찾기」를 길게 누르거나 패드 \(ArcadePad.shared.name("b")) 로 전체 보기" : "아직 게임이 없습니다.\n오른쪽 위 ☰ 를 눌러 원래 화면에서 게임을 넣어 주세요."
        for v in [playButton, packButton, favButton, titleLabel, lineLabel, descLabel, logoView] as [UIView] { v.isHidden = empty }
        hintLabel.isHidden = empty && !favOnly
        if current >= entries.count { current = 0 }
        coverCache.removeAllObjects()
        shelf.reloadData()
        shelf.layoutIfNeeded()
        scrollTo(current, animated: false)
        showCurrent(fade: false)
        updateHint()
    }

    func updateCount() {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        countLabel.text = entries.isEmpty ? f.string(from: Date()) : "\(current + 1) / \(entries.count)   \(f.string(from: Date()))"
    }

    func updateHint() {
        let p = ArcadePad.shared
        let fav = entries.indices.contains(current) && ArcadeFavs.has(entries[current].game)
        let star = fav ? "★" : "☆"
        let only = favOnly ? "전체 보기" : "즐겨찾기만"
        if p.connected {
            playButton.setTitle("\(p.name("a"))  시작", for: .normal)
            favButton.setTitle("\(star)  즐겨찾기", for: .normal)
            packButton.setTitle("\(p.name("x"))  팩 구경", for: .normal)
            hintLabel.text = "\(p.name("menu")) 메뉴 · ◀▶ 고르기\(groupHint(pad: true)) · \(p.name("x")) 팩 구경 · \(p.name("y")) 즐겨찾기 · \(p.name("b")) \(only) · \(p.name("lb"))/\(p.name("rb")) 기종"
        } else {
            playButton.setTitle("▶  시작", for: .normal)
            favButton.setTitle("\(star)  즐겨찾기", for: .normal)
            packButton.setTitle("ⓘ  팩 구경", for: .normal)
            hintLabel.text = "밀어서 고르기 · 가운데 표지 누르면 시작\(groupHint(pad: false)) · ⓘ 팩 구경 · 큰 그림 옆으로 밀면 기종 · 즐겨찾기 길게 누르면 \(only)"
        }
    }

    func groupHint(pad: Bool) -> String {
        guard entries.indices.contains(current), entries[current].members.count > 1 else { return "" }
        let what = entries[current].groupKind == "disc" ? "디스크" : "판"
        return pad ? " · ▲ \(what) 고르기" : " · 시작하면 \(what) 고르기"
    }

    func coverSize(_ e: ArcadeEntry) -> CGSize {
        let h = ArcadeLayout.coverHeight
        guard let s = e.sizes["cover"], s.height > 0 else { return CGSize(width: h * 0.72, height: h) }
        let w = max(ArcadeLayout.coverMinW, min(ArcadeLayout.coverMaxW, h * s.width / s.height))
        return CGSize(width: w, height: h)
    }

    func coverImage(_ e: ArcadeEntry) -> UIImage? {
        let k = e.game.id as NSString
        if let c = coverCache.object(forKey: k) { return c }
        let img = ArcadeStore.thumb(store.url(e.images["cover"]), maxPixel: 400)
        if let img = img { coverCache.setObject(img, forKey: k) }
        return img
    }

    func showCurrent(fade: Bool) {
        updateCount()
        updateHint()
        guard current < entries.count else { heroView.image = nil; heroBlur.image = nil; return }
        let e = entries[current]
        titleLabel.text = e.title
        if e.members.count > 1 {
            let tag = e.groupKind == "disc" ? "디스크 \(e.members.count)장" : e.members.map { $0.label }.joined(separator: " / ")
            lineLabel.text = e.line.isEmpty ? tag : "\(tag) · \(e.line)"
        } else {
            lineLabel.text = e.line
        }
        descLabel.text = e.desc
        logoView.image = ArcadeStore.thumb(store.url(e.images["logo"]), maxPixel: 620)
        let sysBG: String? = tabs.indices.contains(tabIndex) ? tabs[tabIndex].sys?.images["bg"] : nil
        let hero = ArcadeStore.thumb(store.url(e.images["hero"] ?? sysBG), maxPixel: 2048)
        let apply: (UIImage?) -> Void = { [weak self] img in
            guard let self = self else { return }
            self.heroSize = img?.size ?? .zero
            self.layoutHero()
            if fade {
                UIView.transition(with: self.heroView, duration: ArcadeLayout.fade, options: .transitionCrossDissolve, animations: { self.heroView.image = img }, completion: nil)
                UIView.transition(with: self.heroBlur, duration: ArcadeLayout.fade, options: .transitionCrossDissolve, animations: { self.heroBlur.image = img }, completion: nil)
            } else {
                self.heroView.image = img
                self.heroBlur.image = img
            }
        }
        if let hero = hero {
            apply(hero)
        } else {
            let g = e.game
            let key = g.customArtworkURL.isEmpty ? g.originalArtworkURL : g.customArtworkURL
            if key.isEmpty {
                apply(nil)
            } else {
                _ = PVMediaCache.shareInstance().image(forKey: key) { _, img in DispatchQueue.main.async { apply(img) } }
            }
        }
        for case let c as ArcadeCoverCell in shelf.visibleCells {
            if let ip = shelf.indexPath(for: c) { c.setChosen(ip.item == current) }
        }
    }

    func scrollTo(_ i: Int, animated: Bool) {
        guard i < entries.count, let a = shelf.collectionViewLayout.layoutAttributesForItem(at: IndexPath(item: i, section: 0)) else { return }
        shelf.setContentOffset(CGPoint(x: a.center.x - shelf.bounds.width / 2, y: 0), animated: animated)
    }

    func centeredIndex() -> Int {
        let mid = shelf.contentOffset.x + shelf.bounds.width / 2
        var best = current, bestD = CGFloat.greatestFiniteMagnitude
        for i in 0..<entries.count {
            guard let a = shelf.collectionViewLayout.layoutAttributesForItem(at: IndexPath(item: i, section: 0)) else { continue }
            let d = abs(a.center.x - mid)
            if d < bestD { bestD = d; best = i }
        }
        return best
    }

    // MARK: 동작

    func select(_ i: Int) {
        guard entries.indices.contains(i) else { return }
        current = i
        scrollTo(i, animated: true)
        showCurrent(fade: true)
    }

    func pad(_ b: PadButton) {
        if let c = chooser { c.pad(b); return }
        guard !launching else { return }
        switch b {
        case .up: if entries.indices.contains(current), entries[current].members.count > 1 { openChooser() }
        case .left: select(current - 1)
        case .right: select(current + 1)
        case .a: play()
        case .x: openPack()
        case .y: toggleFav()
        case .b: toggleFavOnly()
        case .lb: if tabs.count > 1 { switchTab((tabIndex + tabs.count - 1) % tabs.count) }
        case .rb: if tabs.count > 1 { switchTab((tabIndex + 1) % tabs.count) }
        case .menu: openOriginal()
        default: break
        }
    }

    @objc func tabTapped(_ b: UIButton) { switchTab(b.tag) }

    @objc func toggleFav() {
        guard entries.indices.contains(current) else { return }
        ArcadeFavs.toggle(entries[current].game)
        if favOnly { loadEntries() } else { updateHint() }
    }
    @objc func toggleFavOnly() {
        favOnly.toggle()
        current = 0
        loadEntries()
    }
    @objc func favLongPress(_ g: UILongPressGestureRecognizer) { if g.state == .began { toggleFavOnly() } }

    @objc func swipeSystem(_ g: UISwipeGestureRecognizer) {
        guard tabs.count > 1, g.location(in: view).y < heroBox.maxY else { return }
        switchTab((tabIndex + (g.direction == .left ? 1 : tabs.count - 1)) % tabs.count)
    }

    func switchTab(_ i: Int) {
        guard i != tabIndex else { return }
        tabIndex = i
        current = 0
        buildTabBar()
        loadEntries()
    }

    // ☰ 를 1.5초 누르면: 블루투스·입력 기기 시험 화면(패드 신호를 앱이 직접 읽을 수 있는지)
    @objc func openHIDTest(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began, presentedViewController == nil else { return }
        let vc = ArcadeHIDTestViewController()
        vc.modalPresentationStyle = .fullScreen
        present(vc, animated: true, completion: nil)
    }

    @objc func openOriginal() {
        ArcadePad.shared.detach()
        ArcadePad.shared.target = nil
        ArcadeShown.original = true
        dismiss(animated: true, completion: nil)
    }

    @objc func openPack() {
        guard current < entries.count, !launching else { return }
        let vc = ArcadePackViewController(entry: entries[current], store: store, heroImage: heroView.image)
        vc.home = self
        vc.modalPresentationStyle = .overFullScreen
        vc.modalTransitionStyle = .crossDissolve
        ArcadePad.shared.target = vc
        present(vc, animated: true, completion: nil)
    }

    func packClosed() {
        ArcadePad.shared.target = self
        updateHint()
    }

    var chooser: ArcadeChooserView?

    static func pickKey(_ e: ArcadeEntry) -> String { return "arcade.pick." + e.game.md5Hash.uppercased() }

    @objc func play() {
        guard current < entries.count, !launching, chooser == nil else { return }
        let e = entries[current]
        if e.members.count > 1 { openChooser(); return }
        launch(e, game: e.game)
    }

    func openChooser() {
        guard current < entries.count, chooser == nil, !launching else { return }
        let e = entries[current]
        let last = UserDefaults.standard.integer(forKey: ArcadeViewController.pickKey(e))
        let what = e.groupKind == "disc" ? "디스크를 고르세요" : "어느 판으로 할까요"
        let c = ArcadeChooserView(frame: view.bounds, title: "\(e.title)\n\(what)", labels: e.members.map { $0.label },
                                  start: min(max(last, 0), e.members.count - 1), padNames: ArcadePad.shared.connected ? (ArcadePad.shared.name("a"), ArcadePad.shared.name("b")) : nil)
        c.onPick = { [weak self] i in
            guard let self = self else { return }
            self.chooser = nil
            guard let i = i else { return }
            UserDefaults.standard.set(i, forKey: ArcadeViewController.pickKey(e))
            self.launch(e, game: e.members[i].game)
        }
        chooser = c
        view.addSubview(c)
    }

    func launch(_ e: ArcadeEntry, game: PVGame) {
        guard let lib = library, !launching else { return }
        launching = true
        let sys: ArcadeSystem? = tabs.indices.contains(tabIndex) ? tabs[tabIndex].sys : nil
        let cart = PackTone.apply(ArcadeStore.thumb(store.url(e.images["cart"] ?? sys?.images["cart"]), maxPixel: 700))
        let insert = ArcadeInsertView(frame: view.bounds,
                                      gear: ArcadeStore.thumb(store.url(sys?.images["gear"]), maxPixel: 1600),
                                      cart: cart ?? coverImage(e))
        view.addSubview(insert)
        insert.run { [weak self] in
            guard let self = self else { return }
            ArcadePad.shared.detach()     // 에뮬 조작과 겹치지 않게
            self.coverCache.removeAllObjects()
            self.heroView.image = nil
            self.heroBlur.image = nil
            self.logoView.image = nil
            insert.removeFromSuperview()
            let g = game
            self.dismiss(animated: false) { lib.load(g, sender: lib.view, core: nil, saveState: nil) }
        }
    }

    // MARK: 표지 줄

    func collectionView(_ c: UICollectionView, numberOfItemsInSection s: Int) -> Int { return entries.count }

    func collectionView(_ c: UICollectionView, layout l: UICollectionViewLayout, sizeForItemAt ip: IndexPath) -> CGSize {
        return coverSize(entries[ip.item])
    }

    func collectionView(_ c: UICollectionView, cellForItemAt ip: IndexPath) -> UICollectionViewCell {
        let cell = c.dequeueReusableCell(withReuseIdentifier: "c", for: ip) as! ArcadeCoverCell
        let e = entries[ip.item]
        cell.imageView.image = coverImage(e)
        cell.label.text = e.title
        cell.label.isHidden = cell.imageView.image != nil
        cell.setChosen(ip.item == current)
        if cell.imageView.image == nil {
            let g = e.game
            let key = g.customArtworkURL.isEmpty ? g.originalArtworkURL : g.customArtworkURL
            let gid = g.id
            if !key.isEmpty {
                _ = PVMediaCache.shareInstance().image(forKey: key) { [weak self] _, img in
                    DispatchQueue.main.async {
                        guard let self = self, self.entries.indices.contains(ip.item), self.entries[ip.item].game.id == gid else { return }
                        cell.imageView.image = img
                        cell.label.isHidden = img != nil
                    }
                }
            }
        }
        return cell
    }

    func collectionView(_ c: UICollectionView, didSelectItemAt ip: IndexPath) {
        if ip.item == current { play(); return }
        select(ip.item)
    }

    func scrollViewDidScroll(_ s: UIScrollView) {
        guard s === shelf, !entries.isEmpty else { return }
        let i = centeredIndex()
        if i != current {
            current = i
            showCurrent(fade: true)
        }
    }
}

// MARK: 팩 꽂기 연출 (약 1.2초, 누르면 건너뜀) — 슬롯 좌표(slot.json)가 오면 꽂히는 자리를 맞춘다

final class ArcadeInsertView: UIView {
    let gearView = UIImageView()
    let cartView = UIImageView()
    let screenGlow = UIView()
    var done: (() -> Void)?
    var finished = false

    init(frame: CGRect, gear: UIImage?, cart: UIImage?) {
        super.init(frame: frame)
        backgroundColor = UIColor(white: 0, alpha: 0.92)
        gearView.image = gear
        gearView.contentMode = .scaleAspectFit
        gearView.frame = bounds.insetBy(dx: 80, dy: 120)
        addSubview(gearView)
        cartView.image = cart
        cartView.contentMode = .scaleAspectFit
        let cw: CGFloat = 260
        let ch: CGFloat = cart.map { cw * $0.size.height / max($0.size.width, 1) } ?? cw * 0.67
        cartView.frame = CGRect(x: (bounds.width - cw) / 2, y: -ch, width: cw, height: ch)
        addSubview(cartView)
        screenGlow.backgroundColor = .white
        screenGlow.alpha = 0
        screenGlow.frame = bounds
        addSubview(screenGlow)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(skip)))
    }
    required init?(coder: NSCoder) { fatalError() }

    func run(_ done: @escaping () -> Void) {
        self.done = done
        alpha = 0
        let t = ArcadeLayout.insertTime
        UIView.animate(withDuration: t * 0.12, animations: { self.alpha = 1 })
        UIView.animate(withDuration: t * 0.45, delay: t * 0.12, options: .curveEaseIn, animations: {
            self.cartView.center = CGPoint(x: self.bounds.midX, y: self.gearView.frame.minY + self.cartView.bounds.height / 2)
        }, completion: { _ in
            UIView.animate(withDuration: t * 0.1, animations: {
                self.cartView.transform = CGAffineTransform(translationX: 0, y: 18)
            }, completion: { _ in
                UIView.animate(withDuration: t * 0.3, animations: { self.screenGlow.alpha = 0.9 }, completion: { _ in self.finish() })
            })
        })
    }
    @objc func skip() { finish() }
    func finish() {
        guard !finished else { return }
        finished = true
        done?()
    }
}

// MARK: 팩 구경 — 그림마다 확대·축소(1~4배), 두 번 탭 = 맞춤↔2배, 좌우 90° 회전(게임별 기억)

final class ArcadeZoomPage: UIScrollView, UIScrollViewDelegate {
    let imageView = UIImageView()
    var base: UIImage?
    var rotation = 0   // 0,1,2,3 = 90°씩

    init(frame: CGRect, image: UIImage?, pixelArt: Bool) {
        super.init(frame: frame)
        base = image
        delegate = self
        minimumZoomScale = 1
        maximumZoomScale = 4
        showsVerticalScrollIndicator = false
        showsHorizontalScrollIndicator = false
        imageView.contentMode = .scaleAspectFit
        if pixelArt { imageView.layer.magnificationFilter = .nearest }
        addSubview(imageView)
        let dt = UITapGestureRecognizer(target: self, action: #selector(doubleTap(_:)))
        dt.numberOfTapsRequired = 2
        addGestureRecognizer(dt)
        render()
    }
    required init?(coder: NSCoder) { fatalError() }

    func render() {
        zoomScale = 1
        var img = base
        if let b = base, rotation % 4 != 0 {
            let quarter = rotation % 4
            let size = quarter % 2 == 1 ? CGSize(width: b.size.height, height: b.size.width) : b.size
            let r = UIGraphicsImageRenderer(size: size)
            img = r.image { ctx in
                let c = ctx.cgContext
                c.translateBy(x: size.width / 2, y: size.height / 2)
                c.rotate(by: CGFloat(quarter) * .pi / 2)
                b.draw(in: CGRect(x: -b.size.width / 2, y: -b.size.height / 2, width: b.size.width, height: b.size.height))
            }
        }
        imageView.image = img
        // 비율 그대로 칸에 맞춤(작은 게임 화면 그림만 칸까지 픽셀 그대로 키움)
        imageView.frame = img.map { ArcadeFit.rect($0.size, in: bounds) } ?? bounds
        contentSize = bounds.size
    }

    func rotate(_ step: Int) {
        rotation = (rotation + step + 4) % 4
        render()
    }

    func viewForZooming(in s: UIScrollView) -> UIView? { return imageView }
    func scrollViewDidZoom(_ s: UIScrollView) {
        let ox = max((bounds.width - contentSize.width) / 2, 0)
        let oy = max((bounds.height - contentSize.height) / 2, 0)
        imageView.center = CGPoint(x: contentSize.width / 2 + ox, y: contentSize.height / 2 + oy)
    }
    @objc func doubleTap(_ g: UITapGestureRecognizer) {
        if zoomScale > 1.01 { setZoomScale(1, animated: true) } else {
            let p = g.location(in: imageView)
            zoom(to: CGRect(x: p.x - bounds.width / 4, y: p.y - bounds.height / 4, width: bounds.width / 2, height: bounds.height / 2), animated: true)
        }
    }
    func zoomStep(_ up: Bool) { setZoomScale(max(1, min(4, zoomScale * (up ? 1.5 : 1 / 1.5))), animated: true) }
    var zoomed: Bool { return zoomScale > 1.01 }
    // 확대 중 십자 = 그림 이동
    func pan(_ dx: CGFloat, _ dy: CGFloat) {
        let maxX = max(0, contentSize.width - bounds.width), maxY = max(0, contentSize.height - bounds.height)
        setContentOffset(CGPoint(x: min(maxX, max(0, contentOffset.x + dx)), y: min(maxY, max(0, contentOffset.y + dy))), animated: true)
    }
}

final class ArcadePackViewController: UIViewController, UIScrollViewDelegate, ArcadePadTarget {
    let entry: ArcadeEntry
    let store: ArcadeStore
    let heroImage: UIImage?
    weak var home: ArcadeViewController?
    var pages: [(key: String, name: String, url: URL)] = []
    var zoomPages: [ArcadeZoomPage] = []
    let back = UIImageView()
    let card = UIView()
    let pager = UIScrollView()
    let pageLabel = UILabel()
    let dots = UIPageControl()
    let textScroll = UIScrollView()
    let hint = UILabel()
    let playButton = UIButton(type: .custom)

    // 대표 지시(12/7): 앞면 → 3D 상자 → 상자 펼침(뒷면·옆면) → 카트리지 → 게임 화면 → 설명서
    static let order: [(key: String, name: String)] = [("cover", "앞면"), ("box3d", "3D 상자"), ("boxflat", "상자 펼침(뒷면·옆면)"),
                                                       ("side", "옆면"), ("cart", "카트리지"), ("shot", "게임 화면"),
                                                       ("title", "타이틀 화면"), ("manual", "설명서")]

    init(entry: ArcadeEntry, store: ArcadeStore, heroImage: UIImage?) {
        self.entry = entry
        self.store = store
        self.heroImage = heroImage
        super.init(nibName: nil, bundle: nil)
        for o in ArcadePackViewController.order {
            if let u = store.url(entry.images[o.key]) { pages.append((key: o.key, name: o.name, url: u)) }
        }
    }
    required init?(coder: NSCoder) { fatalError() }
    override var prefersStatusBarHidden: Bool { return true }

    func rotKey(_ k: String) -> String { return "arcade.rot.\(entry.game.md5Hash).\(k)" }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        back.frame = view.bounds
        back.image = heroImage
        back.contentMode = .scaleAspectFill
        back.clipsToBounds = true
        back.alpha = 0.3
        view.addSubview(back)

        let close = UIButton(type: .custom)
        close.setTitle("◀ 돌아가기", for: .normal)
        close.titleLabel?.font = UIFont.boldSystemFont(ofSize: 18)
        close.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        close.frame = CGRect(x: 20, y: 12, width: 140, height: 36)
        view.addSubview(close)

        let w = view.bounds.width, h = view.bounds.height
        textScroll.frame = CGRect(x: 32, y: 64, width: 340, height: h - 200)
        view.addSubview(textScroll)
        let t = UILabel()
        t.text = entry.title; t.font = UIFont.boldSystemFont(ofSize: 32); t.textColor = .white; t.numberOfLines = 0
        let l = UILabel()
        l.text = entry.line; l.font = UIFont.systemFont(ofSize: 18); l.textColor = ArcadeLayout.gold; l.numberOfLines = 0
        let d = UILabel()
        d.text = entry.desc; d.font = UIFont.systemFont(ofSize: 17); d.textColor = UIColor(white: 0.9, alpha: 1); d.numberOfLines = 0
        var y: CGFloat = 0
        for lab in [t, l, d] {
            let s = lab.sizeThatFits(CGSize(width: 340, height: 3000))
            lab.frame = CGRect(x: 0, y: y, width: 340, height: s.height)
            y += s.height + 12
            textScroll.addSubview(lab)
        }
        textScroll.contentSize = CGSize(width: 340, height: y)

        playButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 24)
        playButton.setTitleColor(.black, for: .normal)
        playButton.backgroundColor = ArcadeLayout.green
        playButton.layer.cornerRadius = 28
        playButton.frame = CGRect(x: 32, y: h - 124, width: 200, height: 56)
        playButton.addTarget(self, action: #selector(playTapped), for: .touchUpInside)
        view.addSubview(playButton)

        card.frame = CGRect(x: 396, y: 56, width: w - 420, height: h - 112)
        card.backgroundColor = UIColor(white: 0.03, alpha: 0.95)
        card.layer.cornerRadius = 22
        card.layer.borderWidth = 3
        card.layer.borderColor = UIColor(white: 1, alpha: 0.85).cgColor
        card.clipsToBounds = true
        view.addSubview(card)
        pageLabel.frame = CGRect(x: 24, y: 12, width: card.bounds.width - 260, height: 28)
        pageLabel.font = UIFont.boldSystemFont(ofSize: 18)
        pageLabel.textColor = ArcadeLayout.gold
        card.addSubview(pageLabel)
        for (i, s) in ["－", "＋"].enumerated() {
            let b = UIButton(type: .custom)
            b.setTitle(s, for: .normal)
            b.titleLabel?.font = UIFont.boldSystemFont(ofSize: 24)
            b.backgroundColor = UIColor(white: 1, alpha: 0.12)
            b.layer.cornerRadius = 20
            b.tag = i
            b.frame = CGRect(x: card.bounds.width - 224 + CGFloat(i) * 52, y: 8, width: 44, height: 40)
            b.addTarget(self, action: #selector(zoomTapped(_:)), for: .touchUpInside)
            card.addSubview(b)
        }
        for (i, s) in ["⟲", "⟳"].enumerated() {
            let b = UIButton(type: .custom)
            b.setTitle(s, for: .normal)
            b.titleLabel?.font = UIFont.systemFont(ofSize: 26)
            b.backgroundColor = UIColor(white: 1, alpha: 0.12)
            b.layer.cornerRadius = 20
            b.tag = i == 0 ? -1 : 1
            b.frame = CGRect(x: card.bounds.width - 120 + CGFloat(i) * 52, y: 8, width: 44, height: 40)
            b.addTarget(self, action: #selector(rotateTapped(_:)), for: .touchUpInside)
            card.addSubview(b)
        }
        pager.frame = CGRect(x: 0, y: 54, width: card.bounds.width, height: card.bounds.height - 94)
        pager.isPagingEnabled = true
        pager.showsHorizontalScrollIndicator = false
        pager.delegate = self
        card.addSubview(pager)
        let pw = pager.bounds.width, ph = pager.bounds.height
        for (i, p) in pages.enumerated() {
            let pixel = p.key == "shot" || p.key == "title"
            var img = ArcadeStore.thumb(p.url, maxPixel: 1600)
            if p.key == "cart" { img = PackTone.apply(img) }
            let z = ArcadeZoomPage(frame: CGRect(x: CGFloat(i) * pw + 16, y: 0, width: pw - 32, height: ph), image: img, pixelArt: pixel)
            let saved = UserDefaults.standard.integer(forKey: rotKey(p.key))
            if saved != 0 { z.rotate(saved) }
            pager.addSubview(z)
            zoomPages.append(z)
        }
        pager.contentSize = CGSize(width: CGFloat(pages.count) * pw, height: ph)
        dots.numberOfPages = pages.count
        dots.frame = CGRect(x: 0, y: card.bounds.height - 36, width: card.bounds.width, height: 28)
        card.addSubview(dots)

        hint.frame = CGRect(x: 20, y: h - 30, width: w - 40, height: 24)
        hint.font = UIFont.systemFont(ofSize: 14)
        hint.textColor = UIColor(white: 0.8, alpha: 1)
        hint.textAlignment = .right
        view.addSubview(hint)
        updateHint()
        updatePage()
    }

    func updateHint() {
        let p = ArcadePad.shared
        if p.connected {
            playButton.setTitle("\(p.name("a"))  시작", for: .normal)
            hint.text = "◀▶ 넘기기(확대 중엔 십자로 이동) · 오른쪽 스틱 ↕ 확대·축소 · ↔ 돌리기 · \(p.name("a")) 시작 · \(p.name("b")) 돌아가기"
        } else {
            playButton.setTitle("▶  시작", for: .normal)
            hint.text = "옆으로 밀어 넘기기 · 두 손가락이나 －＋ 확대·축소 · 두 번 톡 = 2배 · ⟲⟳ 돌리기 · 아래로 밀면 닫기"
        }
    }

    var pageIndex: Int { return max(0, min(pages.count - 1, Int(round(pager.contentOffset.x / max(pager.bounds.width, 1))))) }

    func updatePage() {
        guard !pages.isEmpty else { pageLabel.text = "그림 없음"; return }
        let i = pageIndex
        dots.currentPage = i
        pageLabel.text = "\(pages[i].name)   \(i + 1) / \(pages.count)"
    }

    func scrollViewDidScroll(_ s: UIScrollView) { if s === pager { updatePage() } }

    func go(_ d: Int) {
        guard !pages.isEmpty else { return }
        let i = max(0, min(pages.count - 1, pageIndex + d))
        pager.setContentOffset(CGPoint(x: CGFloat(i) * pager.bounds.width, y: 0), animated: true)
    }

    @objc func rotateTapped(_ b: UIButton) { rotate(b.tag) }
    @objc func zoomTapped(_ b: UIButton) { currentZoom?.zoomStep(b.tag == 1) }

    func rotate(_ step: Int) {
        guard zoomPages.indices.contains(pageIndex) else { return }
        let z = zoomPages[pageIndex]
        z.rotate(step)
        UserDefaults.standard.set(z.rotation, forKey: rotKey(pages[pageIndex].key))
    }

    var currentZoom: ArcadeZoomPage? { return zoomPages.indices.contains(pageIndex) ? zoomPages[pageIndex] : nil }

    func pad(_ b: PadButton) {
        switch b {
        case .left: if let z = currentZoom, z.zoomed { z.pan(-160, 0) } else { go(-1) }
        case .right: if let z = currentZoom, z.zoomed { z.pan(160, 0) } else { go(1) }
        case .up: if let z = currentZoom, z.zoomed { z.pan(0, -160) }
        case .down: if let z = currentZoom, z.zoomed { z.pan(0, 160) }
        case .rotL: rotate(-1)
        case .rotR: rotate(1)
        case .zoomIn: if zoomPages.indices.contains(pageIndex) { zoomPages[pageIndex].zoomStep(true) }
        case .zoomOut: if zoomPages.indices.contains(pageIndex) { zoomPages[pageIndex].zoomStep(false) }
        case .a: playTapped()
        case .b, .x, .menu: closeTapped()
        default: break
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        let down = UISwipeGestureRecognizer(target: self, action: #selector(closeTapped))
        down.direction = .down
        textScroll.addGestureRecognizer(down)
    }

    @objc func closeTapped() {
        let h = home
        dismiss(animated: true) { h?.packClosed() }
    }
    @objc func playTapped() {
        let h = home
        dismiss(animated: false) { h?.packClosed(); h?.play() }
    }
}


// MARK: 입력 기기 시험(비공개 IOKit·BluetoothManager 를 dlsym 으로) — 결과는 Documents/hid_log.txt

enum HIDProbe {
    static var log: [String] = []
    static var seen = Set<String>()
    static weak var view: UITextView?
    static var handle: UnsafeMutableRawPointer?
    static var manager: UnsafeMutableRawPointer?
    static var btManager: NSObject?
    static var lastWrite = Date.distantPast

    static var file: URL { return PVEmulatorConfiguration.documentsPath.appendingPathComponent("hid_log.txt") }

    static func add(_ line: String, dedupe: Bool = false) {
        if dedupe { if seen.contains(line) { return }; seen.insert(line) }
        let f = DateFormatter(); f.dateFormat = "HH:mm:ss.SSS"
        let l = "\(f.string(from: Date())) \(line)"
        DispatchQueue.main.async {
            log.append(l)
            if log.count > 3000 { log.removeFirst(500) }
            view?.text = log.suffix(400).joined(separator: "\n")
            if let v = view { v.scrollRangeToVisible(NSRange(location: max(v.text.utf16.count - 1, 0), length: 1)) }
            if Date().timeIntervalSince(lastWrite) > 1 { save() }
        }
    }
    static func save() {
        lastWrite = Date()
        try? log.joined(separator: "\n").write(to: file, atomically: true, encoding: .utf8)
    }

    static func sym<T>(_ name: String, _ t: T.Type) -> T? {
        guard let h = handle, let p = dlsym(h, name) else { add("없음: \(name)"); return nil }
        return unsafeBitCast(p, to: t)
    }

    static func prop(_ dev: UnsafeMutableRawPointer, _ key: String) -> String {
        typealias F = @convention(c) (UnsafeMutableRawPointer, CFString) -> UnsafeMutableRawPointer?
        guard let f = sym("IOHIDDeviceGetProperty", F.self), let r = f(dev, key as CFString) else { return "-" }
        return "\(Unmanaged<AnyObject>.fromOpaque(r).takeUnretainedValue())"
    }

    static func describe(_ dev: UnsafeMutableRawPointer) -> String {
        return "기기 「\(prop(dev, "Product"))」 제조 \(prop(dev, "Manufacturer")) 통로 \(prop(dev, "Transport")) VID \(prop(dev, "VendorID")) PID \(prop(dev, "ProductID")) 쓰임 \(prop(dev, "PrimaryUsagePage"))/\(prop(dev, "PrimaryUsage"))"
    }

    static func startHID() {
        handle = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW)
        if handle == nil { handle = dlopen("/System/Library/Frameworks/IOKit.framework/Versions/A/IOKit", RTLD_NOW) }
        guard handle != nil else { add("IOKit 열기 실패: \(dlerror().map { String(cString: $0) } ?? "?")"); return }
        add("IOKit 열림")
        typealias Create = @convention(c) (CFAllocator?, UInt32) -> UnsafeMutableRawPointer?
        typealias SetMatch = @convention(c) (UnsafeMutableRawPointer, CFDictionary?) -> Void
        typealias DevCB = @convention(c) (UnsafeMutableRawPointer?, Int32, UnsafeMutableRawPointer?, UnsafeMutableRawPointer) -> Void
        typealias RegDev = @convention(c) (UnsafeMutableRawPointer, DevCB?, UnsafeMutableRawPointer?) -> Void
        typealias ValCB = @convention(c) (UnsafeMutableRawPointer?, Int32, UnsafeMutableRawPointer?, UnsafeMutableRawPointer) -> Void
        typealias RegVal = @convention(c) (UnsafeMutableRawPointer, ValCB?, UnsafeMutableRawPointer?) -> Void
        typealias RepCB = @convention(c) (UnsafeMutableRawPointer?, Int32, UnsafeMutableRawPointer?, UInt32, UInt32, UnsafeMutablePointer<UInt8>, Int) -> Void
        typealias RegRep = @convention(c) (UnsafeMutableRawPointer, RepCB?, UnsafeMutableRawPointer?) -> Void
        typealias Sched = @convention(c) (UnsafeMutableRawPointer, CFRunLoop, CFString) -> Void
        typealias Open = @convention(c) (UnsafeMutableRawPointer, UInt32) -> Int32
        typealias Copy = @convention(c) (UnsafeMutableRawPointer) -> UnsafeMutableRawPointer?
        guard let create = sym("IOHIDManagerCreate", Create.self), let setMatch = sym("IOHIDManagerSetDeviceMatching", SetMatch.self),
              let regDev = sym("IOHIDManagerRegisterDeviceMatchingCallback", RegDev.self),
              let regVal = sym("IOHIDManagerRegisterInputValueCallback", RegVal.self),
              let regRep = sym("IOHIDManagerRegisterInputReportCallback", RegRep.self),
              let sched = sym("IOHIDManagerScheduleWithRunLoop", Sched.self), let open = sym("IOHIDManagerOpen", Open.self),
              let copy = sym("IOHIDManagerCopyDevices", Copy.self) else { return }
        guard let m = create(kCFAllocatorDefault, 0) else { add("IOHIDManagerCreate 실패"); return }
        manager = m
        setMatch(m, nil)
        regDev(m, { _, _, _, dev in HIDProbe.add("붙음 " + HIDProbe.describe(dev)) }, nil)
        regVal(m, { _, _, _, value in
            typealias GetEl = @convention(c) (UnsafeMutableRawPointer) -> UnsafeMutableRawPointer
            typealias GetU = @convention(c) (UnsafeMutableRawPointer) -> UInt32
            typealias GetI = @convention(c) (UnsafeMutableRawPointer) -> Int
            guard let el = HIDProbe.sym("IOHIDValueGetElement", GetEl.self), let up = HIDProbe.sym("IOHIDElementGetUsagePage", GetU.self),
                  let us = HIDProbe.sym("IOHIDElementGetUsage", GetU.self), let iv = HIDProbe.sym("IOHIDValueGetIntegerValue", GetI.self) else { return }
            let e = el(value)
            let page = up(e)
            HIDProbe.add(String(format: "값 쪽 0x%X 번호 0x%X = %d", page, us(e), iv(value)), dedupe: page == 0x0D)
        }, nil)
        regRep(m, { _, _, _, type, rid, bytes, len in
            let hex = (0..<min(len, 32)).map { String(format: "%02X", bytes[$0]) }.joined(separator: " ")
            HIDProbe.add("보고 id \(rid) 길이 \(len): \(hex)")
        }, nil)
        sched(m, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        let r = open(m, 0)
        add(String(format: "IOHIDManagerOpen 결과 0x%X (0 이면 열림)", UInt32(bitPattern: r)))
        if let set = copy(m) {
            let ns = Unmanaged<CFSet>.fromOpaque(set).takeRetainedValue() as NSSet
            add("지금 보이는 입력 기기 \(ns.count)개")
            for d in ns.allObjects { add("목록 " + describe(Unmanaged.passUnretained(d as AnyObject).toOpaque())) }
        } else { add("입력 기기 목록 없음(막힘일 수 있음)") }
    }

    static func btInfo(_ d: AnyObject) -> String {
        guard let o = d as? NSObject else { return "\(d)" }
        var parts: [String] = []
        for k in ["name", "address", "majorClass", "minorClass", "type", "paired", "connected"] where o.responds(to: NSSelectorFromString(k)) {
            parts.append("\(k)=\(String(describing: o.value(forKey: k)))")
        }
        return parts.isEmpty ? o.description : parts.joined(separator: " ")
    }

    static func startBT() {
        guard dlopen("/System/Library/PrivateFrameworks/BluetoothManager.framework/BluetoothManager", RTLD_NOW) != nil,
              let cls = NSClassFromString("BluetoothManager") as? NSObject.Type,
              let mgr = cls.perform(NSSelectorFromString("sharedInstance"))?.takeUnretainedValue() as? NSObject else {
            add("BluetoothManager 못 엶"); return
        }
        btManager = mgr
        add("BluetoothManager 열림")
        let nc = NotificationCenter.default
        for n in ["BluetoothDeviceDiscoveredNotification", "BluetoothDeviceConnectSuccessNotification", "BluetoothDeviceConnectFailedNotification",
                  "BluetoothDevicePairingUserNumericComparisonNotification", "BluetoothDeviceDisconnectSuccessNotification", "BluetoothAvailabilityChangedNotification"] {
            nc.addObserver(forName: Notification.Name(n), object: nil, queue: .main) { note in
                HIDProbe.add("블투 \(n.replacingOccurrences(of: "BluetoothDevice", with: "")) \(note.object.map { HIDProbe.btInfo($0 as AnyObject) } ?? "")", dedupe: n == "BluetoothDeviceDiscoveredNotification")
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            for key in ["pairedDevices", "connectedDevices"] where mgr.responds(to: NSSelectorFromString(key)) {
                let arr = (mgr.perform(NSSelectorFromString(key))?.takeUnretainedValue() as? [AnyObject]) ?? []
                HIDProbe.add("블투 \(key) \(arr.count)개")
                for d in arr { HIDProbe.add("  " + HIDProbe.btInfo(d)) }
            }
        }
    }

    static func scan(_ on: Bool) {
        guard let m = btManager else { return }
        for k in ["deviceScanningEnabled"] where m.responds(to: NSSelectorFromString("setDeviceScanningEnabled:")) {
            m.setValue(on, forKey: k)
            add("블투 숨은 기기 찾기 \(on ? "시작" : "멈춤")")
        }
    }

    // 찾은 기기 중 이름에 글자가 든 것에 연결 시도
    static var found: [NSObject] = []
}


// MARK: BLE(CoreBluetooth, 공개 기능) 시험 — 패드가 제조사용 칸으로 단추 신호를 내보내는지

final class BLEProbe: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    static let shared = BLEProbe()
    var central: CBCentralManager?
    var peris: [UUID: CBPeripheral] = [:]
    var tried = Set<UUID>()
    var lastVal: [String: String] = [:]
    var raw: [String] = []
    var rawCount = 0
    var label = "대기"
    var lastFlush = Date.distantPast
    static func isPad(_ n: String?) -> Bool {
        let l = (n ?? "").lowercased()
        return ["blade", "gamesir", "leadjoy", "xbox", "controller", "gamepad"].contains { l.contains($0) }
    }
    static var rawFile: URL { return PVEmulatorConfiguration.documentsPath.appendingPathComponent("ble_raw.txt") }
    func mark(_ l: String) {
        label = l
        raw.append("## \(stamp()) \(l)")
        flush(force: true)
    }
    func stamp() -> String { let f = DateFormatter(); f.dateFormat = "HH:mm:ss.SSS"; return f.string(from: Date()) }
    func flush(force: Bool = false) {
        guard force || Date().timeIntervalSince(lastFlush) > 1 else { return }
        lastFlush = Date()
        let text = raw.joined(separator: "\n") + "\n"
        raw.removeAll()
        if let h = try? FileHandle(forWritingTo: BLEProbe.rawFile) { h.seekToEndOfFile(); h.write(text.data(using: .utf8)!); h.closeFile() }
        else { try? text.write(to: BLEProbe.rawFile, atomically: true, encoding: .utf8) }
    }

    func start() {
        if central == nil { central = CBCentralManager(delegate: self, queue: nil) } else { go() }
    }

    func centralManagerDidUpdateState(_ c: CBCentralManager) {
        HIDProbe.add("BLE 상태 \(c.state.rawValue) (5 = 켜짐)")
        if c.state == .poweredOn { go() }
    }

    func go() {
        guard let c = central, c.state == .poweredOn else { return }
        // 시스템에 이미 붙어 있는 기기(G-touch 등) — HID·배터리·기기정보 칸으로 찾기
        let ids = ["1812", "180F", "180A", "1800", "1801"].map { CBUUID(string: $0) }
        for sid in ids {
            for p in c.retrieveConnectedPeripherals(withServices: [sid]) where BLEProbe.isPad(p.name) {
                HIDProbe.add("이미 붙은 BLE (\(sid.uuidString) 칸) 「\(p.name ?? "-")」 \(p.identifier.uuidString.prefix(8))", dedupe: true)
                connect(p)
            }
        }
        c.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
        HIDProbe.add("BLE 주변 찾기 시작")
    }

    func stop() { central?.stopScan() }

    func centralManager(_ c: CBCentralManager, didDiscover p: CBPeripheral, advertisementData ad: [String: Any], rssi: NSNumber) {
        let name = p.name ?? (ad[CBAdvertisementDataLocalNameKey] as? String) ?? "-"
        let svcs = ((ad[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID]) ?? []).map { $0.uuidString }.joined(separator: ",")
        let mfg = (ad[CBAdvertisementDataManufacturerDataKey] as? Data).map { $0.map { String(format: "%02X", $0) }.joined() } ?? ""
        guard BLEProbe.isPad(name) else { return }   // 집 안 다른 기기는 건드리지 않음
        HIDProbe.add("BLE 찾음 「\(name)」 \(p.identifier.uuidString.prefix(8)) 세기 \(rssi) 칸 \(svcs) 제조 \(mfg)", dedupe: true)
        // 이름 있고 가까운 기기는 붙어서 칸을 들여다봄
        connect(p)
    }

    func connect(_ p: CBPeripheral) {
        guard !tried.contains(p.identifier), let c = central else { return }
        tried.insert(p.identifier)
        peris[p.identifier] = p
        p.delegate = self
        c.connect(p, options: nil)
        HIDProbe.add("BLE 연결 시도 「\(p.name ?? "-")」")
    }

    func centralManager(_ c: CBCentralManager, didConnect p: CBPeripheral) {
        HIDProbe.add("BLE 연결됨 「\(p.name ?? "-")」 → 칸 찾기")
        p.discoverServices(nil)
    }
    func centralManager(_ c: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) {
        HIDProbe.add("BLE 끊김 「\(p.name ?? "-")」 → 다시 붙기")
        c.connect(p, options: nil)
    }
    func centralManager(_ c: CBCentralManager, didFailToConnect p: CBPeripheral, error: Error?) {
        HIDProbe.add("BLE 연결 실패 「\(p.name ?? "-")」 \(error?.localizedDescription ?? "")")
    }

    func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
        let list = p.services ?? []
        HIDProbe.add("「\(p.name ?? "-")」 칸 \(list.count)개: " + list.map { $0.uuid.uuidString }.joined(separator: ", ") + (error.map { " 오류 \($0.localizedDescription)" } ?? ""))
        for sv in list { p.discoverCharacteristics(nil, for: sv) }
    }

    func peripheral(_ p: CBPeripheral, didDiscoverCharacteristicsFor sv: CBService, error: Error?) {
        for ch in sv.characteristics ?? [] {
            var props: [String] = []
            if ch.properties.contains(.read) { props.append("읽기") }
            if ch.properties.contains(.notify) { props.append("알림") }
            if ch.properties.contains(.indicate) { props.append("표시") }
            if ch.properties.contains(.write) || ch.properties.contains(.writeWithoutResponse) { props.append("쓰기") }
            HIDProbe.add("  칸 \(sv.uuid.uuidString) / 항목 \(ch.uuid.uuidString) [\(props.joined(separator: ","))]")
            if ch.properties.contains(.read) { p.readValue(for: ch) }
            if ch.properties.contains(.notify) || ch.properties.contains(.indicate) { p.setNotifyValue(true, for: ch) }
        }
    }

    func peripheral(_ p: CBPeripheral, didUpdateValueFor ch: CBCharacteristic, error: Error?) {
        if ch.uuid.uuidString == "8655", let v = ch.value { BLEPad.shared.feed(v) }
        guard HIDProbe.view != nil else { return }   // 시험 화면이 열렸을 때만 기록
        let hex = (ch.value ?? Data()).prefix(40).map { String(format: "%02X", $0) }.joined(separator: " ")
        raw.append("\(stamp()) [\(label)] \(ch.uuid.uuidString) \(hex)")
        rawCount += 1
        flush()
        if rawCount % 50 == 0 { HIDProbe.add("받은 신호 \(rawCount)개") }
        if rawCount > 30 { return }   // 처음 몇 개만 화면에, 나머지는 ble_raw.txt 로
        let key = "\(p.identifier)\(ch.uuid)"
        if lastVal[key] == hex { return }
        lastVal[key] = hex
        let txt = String(data: ch.value ?? Data(), encoding: .utf8).map { $0.unicodeScalars.allSatisfy { $0.value >= 32 && $0.value < 127 } ? " 「\($0)」" : "" } ?? ""
        HIDProbe.add("값 「\(p.name ?? "-")」 \(ch.uuid.uuidString): \(hex)\(txt)")
    }
}


// MARK: BLADE PLUS 무선 패드(G-touch 모드, BLE 8650/8655) 풀기 — 12/7 실측
// 신호는 20바이트이고 칸(0-1·18-19 바이트)마다 고정된 섞기 값이 있다. 가만히 있을 때 값(표)과 XOR 하면 원래 값이 나온다.
// 원래 값: 2 LX · 3 LY · 4 RX · 5 RY(가운데 0x80) · 6 ZL 세기 · 7 ZR 세기 · 8 단추(A1 B2 X8 Y10 L40? R80) · 9 단추(ZL1 ZR2 −4 +8? L3 20? R3 40?) · 10 십자(1 위·3 오른쪽·5 아래·7 왼쪽)

final class BLEPad {
    static let shared = BLEPad()
    static let tableHex = "00309c7de0843817974c9a87a50066ceb2d9e8e27f728cbac553009e4270f9e414e89c56ad6af100eeeb6b936a681ad9a15329b5018b0c55975b2227da874dfa9101feac05ff8a2a8578dad3675b02c5d439bff69b2e7b26d7bb1c042f3990571b905d31355b977604653da277cb27df98eb2199b804d006ce28fdeb97665bea975c05c9aed0517ae251cb954bbd9305dbae022924a41cd5b979083606019d787d7da966e4e6b9f679064032c82b1f22c897aeda7b7a0641d8b76ab579da98480dbef806eb15fec5a7dfb643b3198adb0724da9c988a2916a34fe09dd707457d425f32d50b6e369bd5c80770abcba739f91e00bd893b20082aa2800baa350f57088a7bdf0830f1ece4da5ca75bdc2bf1c1088276e6cab722b6cec1d37e8709b7f0a3ce9abc1a780d80906909cb8347e838125889dab869e90a255eda3265257c870a8989180a354d1a6202984a063b4b9d020a413cedd744045a090fe967580b15a07b5240900797652de82b0b17d636dc7c259c0e31283a2c0b209bd389112cdfd779a6e35c0baf4d9a396d5dacd9969a4e180bcf9a7c30468d3a6a74e1a8d70bfbcbdb04fa37133e481d830d0c0b7930f599be9da293be28a20c143449d4182e9fb308cf52340c3dd76132f58c4717d52b9c9f0ce7bde23a9c9db30c967b90910d688948404e6bd5c59ece7ac10d839dd2458f9c2974b6ba9bbc0dc06bab1ad57d067cffc434bb0e7b34c91623e0b76b5660b0850f8ac6ae5e672430c38a866fc810122c45c2e91eeaa2187df0a2114cea24dcc40b55d0797f5cab11c475ae3a47b53e48db5e0da111c80ed2613cbf462c66935dbb11e2058623cbec953c06c89a7b11fbaf4df0a0f9290c787b3e0912f466de381eea7efb7f8ea0bd12fad23804c071cc2577051ac71318bb635b7aabc60b1f7e75da14131781ef9ad47266d76d944e14b63eeac534e9dd9f4409e86d15bc605b08dc5506a574f5f9d815c6203bd6f0612ca951ba8890162d9d52fae86af884944cbbf016468dbabbf11cddbb07cc6af416c5a67ebd8a9cd6e6f699aac716d5cfddffd9cbdc8eaabe1a4916dec5e6fdd2f0c7add467894e17665c729408451387ccde29c517b058f78a50d116a8a3a6d43c17fe25160e0823af08d0998fed181f1656b9e406ba60b95678541a05b71c0ad367b8a4d7e54fdb1a720e5216958d153c44257def1a8bfacc57d2b8ac4e8d67588a1ad524c1ae050b81df97d000fa1b0b531fdb1917f8a9949b4b551b5b35d259da180cca787a7dae1b98ddf21b18feb8a3d1ac06471be8dbf387e64b0c3bce7f7ffa1cd15c5d83786660d1291c58331d8597c18a0de670b998e0a7c61e6a1cbdbac81b1f09fbd3f89f1eb01d12a2b3d35c1c631977ff1ee6e9783bbf2539c4c57a85781eef2d8a76162f4f7792b080901fd495be8d8f070b84c881cfc01fe883c7ea2754633bf270b77a202be2a083ce1c316a6120f4512058259621cb110af910e7cbff205d4ef23d48feafa2097c8664215dce32ae1ecc179aefbb4b7c21ffd6b6b4192416e59ced9cff22264f1d8f2a25482f2828c78a2449fb47db4ffb2a7b8c86168624ad572198c53af5ac20915de3255de4219b3c3c2391575a6ad1261e7dc28948f20d5d78a687e026239b532bc685ada68984757c2638493f143876ef8956a84c77263b0b7b5871d276d7c6aabb9626f770636af714c357aabc160127fde09b5b46865da90086a3612958b686130c1b8515390f19be29b864611fe5cd6c14a86cff1029d97e8a2c3ccd19c582708c7a2a1dd4b95cf51505e6eb398e772adc79b096a2e967b8fb96c5a12b668f3d760904d0f90f7d7e652bc42cc5d80620d9e4232f085a2bef1f15d334cfb8d8f37ece6a2c33c02b494a80d886a059e4232c7e384708d01b11779a1306882dc6ebeba0aac644a892040c262df1f6a623dcbe37b70c8cbb872e33b083a48923225cea59bdb52ebd613411f2908c36386c8fa92ecc0a544f5b292894b890f34d2f98a87feaf91c1a5cf6b572442febf62645792d6bba3fc9bac22ff3b9d0fe3953f8fc1aa7abd330c76ee26ad7b83cb6456d345e31027f4514b9fbcc45f8c5b8a432726260374a0586b69a970f7a32e0eea25099cb422c3961491232ec412458a8b257c97ace11b832ecac852ec74b654902c627fd335574696bb51dee029f9b18f633d5738d385a192946456d919a34337b43ea4e4bf3a77e588c78346c244158a8b257c97ace11b835538210a763e9c593817fc4573558bac57dc8edbf0d7a7be2b8360caa0413bb60dee80326bca536350908285125b885b69d4b08371c974134b08d46a37bdeb8843771d35f7c42276a0a6848a21737f41abcff912b99f768a2ef91381bcd5a56500c0b8799e9188d3846fccde3e6ad9c2c4a89824b3866868e47da096bdd3960a881396a12589dd57a394aa3b2978e3a171b93f0f1fdba55bc0a92f83b3550f348cedb5a5cae9b49783b566c65bb35db57ba33097ccd3b5bc1e47c7e073271309078c43bbba1543703eb2a1b790877183c2bd83702dddcdb1e71a2f9963d5ad15c191f78409a4f9816753d9b318ceb7665baa88a18bddf3e56310c2875a01c3fa5296ad83ed456f63f1baa281ae67797623ef7a401cbc5a76649567928b03f5da556bae8b3bbbd8877d8c63f628c953d2ef8cb24d869ecb13fa9be2a81e7e448c97a90e74f414f4a743d1d1e8b2199caa98941893910ee36a10a2a5b48d488429b38c70abf5d1c29b2cb5419443cb2080462cd1b83a87b844644e55920c51b25d1b7558bb1184573ef6d990107dee44877da1946a7a0fbf74f50b95b530dfa3846d3185714a92acd56ef943a78477210d3be54d129645c5bb396478843a7b8dda69b98bec8d1eb47b37a8c418f45f4568e0c879847e5c431c247470c1b39908105481e0d7ac18f7562badd872c914848539f3dec72475aaa3a4963486e7a0c7e8e8056eda91d34914896b3dd8f0607ea7f7adac48848dbbeaa999f32d927cb31f07a48fee01be16f1b98472d2b54b049bc8144a9d9db22e8b58cf2384a107bc343786110a96d9a972a4a296536cc67b60e001a8a9b0c4a5160db56884bc665358df0974ac3fa4c80cf3a09592f1cb1584ad016d6a906749a2c71381ebd4ad6f7f188228bcbc98a7cdfad4baa8fbd2eebaa394f6cd6a87b4bceb34f1f5b45eda127e588944bcf44f185db5bd7ddae6e1c784bd8ec255a1beaab871a9cce124bf25676c8a80dda6ef0b7d7a14c48c2307068b85f5984dcceb34cb47fc52ad6fdbb870377d05c4e45b003b11bf4e53b0a8895c24e467c0db9583b3688caf379714e9c712cd109eb3383e43cad274f6cbfe58e2e010994996859984fd70250b7da9914e87964b31952b4665e7786f3bfbe7ca9091e52cb2b0b5c61c906ebd9a6271352f9f8a7d5fba50e86abc850df53a5b3cf22d9e8e2ff728cbac55433efedf72bd6cf952be86e5b54af157ed7c7cda9b1e256abbb54dc8749d67a1d5103d52b81a7564387c91885cf69bb23bcdff85669800bfb0cb966d5b4f6efec56b5f5ee1ecb8caf9d7bbd471256bd2f0daf4f278014cf0b3b31570761b4275a682935b243fa6e580f9afce20a7b1a7c8173799a5838c82f79e02228de0f2f9521585ced6a78a70c4e5a57b647e659863248206d0a10491d7c2ad959fd338f96ed2ac278512b5b2b5a3b7c8d861b3cfb2633d868c45aba22c0555a47f949d8beeb0c5adb004b0e09fb2a199b059c6a5b4c99c0e8526150a9c789aab95b6cbcadced6100ed773199b725d1e68dfc62af052ff989e88cf5d4a6a6485483e9c69c98c9b0a5edd117c748939bf2534b976915f3628257f3e1a72070c07fd805fcd8e12eec3c1311eb5aa29b0601165b6a404b588d7854ffddf60192719e22b078ec09bdfaa8b60f6fc4d1b0faa1e89552b37a461cd0bfbfd8092289bb48acda3625e63b7bff6d7e285c60be80c6275105360092af7336c3945b662b22f8d7c122845b238f02a8464bbaa8450dc40af10f6e65e7b64fadc9d378c46edbaf7da8d2c6509e174dbfd2b178f3b2fa5b5653f2464f7a42f9898efe242ff6602f36f98fd26ec282d8b7a9866d88b3bf7cf86fde885b327716763eaa4dad2e9b861457c296e680ddb731652091759570ce2ac68c55f8e4a130f4acfc92b532c690412d80bb546f12c491bedeb6942d5deea0f1c19d778293f4d69b777b117b61e4c78cdf8a4c969d4bc2d16887fb086d21070a869d85adc583535fccaf5f4cd6a6a055cdd793826216920db95366a19c2b01171e3296fecb46bb26a1dcc3558aba6dfe1ba59a1916a24084fc7a808d88b5ada58186a8a4327aaff430accc1fb0eea6c9d13ff19bda7b769187295096dcb5b0f2ba584baf88a9083106e3ec0abfb62382617feaa852c6e54e5f6220d4019738f536e737069edeab805361d4b0899b87a70c90ffd4e321a5b892f41237a7105b54e6a2b2dca5ac3d85297710ea5d6aa0a219b8940597e2f71c8ccb522c10eb77eb9d378fc72e552f8ac8517086658363b3272e7732f085ab544b43d8dab3672fb08cfca26abcde9a5818a4973d281c4c6dbca64f367a4aa8675fbf827c71d427dbaaefb8dde77642b8b285e96c9ec9e4490f87765860e823ca086eee659ce6e77730ad4818c194a02985cab2f77bc20bbb6bc190e4fba10e5e978353a6c91750c3353b3981caa785a358e5dc4b031bfa7308c3279e53043f966da0b77587b3f9879e5f771d73f1a3787959a683a7a09a481ebb39ad478939a08817a9590132301a91571396a86767ade4471d4f8ea439bb98ca5057b02808bc7098629d6799458d17b72e576ab9aa3cbc79993aeb27e8ac968058b0079b1548f1aa87feb2a44eb55c818d187d81018831669b84913385d500d6cf9e48462a1d46934db4c8959d42ffa84acf3ef67eed7cf99c1cd6f7a860723176007394927b0caa98d880341a456b690ba5a46cbde7b883d5b33362d882585ba2695cf885a5073d73a99657a3728ac2a89151d929106da362f2607d2f089420f7d8e80566da91d3491a98958c367e5866fb1cfa0ed0c1d89e46f2d85d837ec4401a36cac8a10b5cee8ce2228a56a0a83878a4191bcb8a8816fd88aa381248a619499ac130afcf9d1cabf968ab2330f95288c599362d854518aefd4503dec9956c826c84b1a8b1b2d0a79496c4eb2f4479ba18b48e220341d06926c534291c08b725479db1bc93884b74ee1a38beae69e0b130ad8c05895381d8bf6e7791f2ed82e90bcb6c1788c074b9b7a296dd09afed4a6718ce41ffed6199cc299a28b4ab38e35c3e77c250ab96770b5e3208ea7bf658b496a6af991d089d08ed8f2282c4c424f22fdb6f8f88f2cb1cc439a2fd97cbfc959dc8fc230c35290f0287947bd4a4a9103a357da2abac963e0544ca59154322ffe51c400d9cfbb2a799301c7e909d0044c58d041640d9310baac739f3dfbaa80a7b4b8940385c617443709b8a1d1cc6c94b48411545b75d18aa41edb7995094af432ff95febee7769f4996057e0a2f6f0a1800e407a78b96ed0307a31418d493a78aa3e497e9cdda0246cccb4831e0d7ca97f18491f2c45ac0ddabf8ee3c98486337571e3ae30befa023aa98738c15ea271eb861ea0efb7199cad0333a1f59da988cca787a9a3b0dfad04f2726a8bd9939239a6c9fd54c6e24048df92bea579b5a4cf54ecf1e8fad4f7ad2cc9b7a0c5e777472cb0c864924a79c456ae46adfdd3771615c63e19c96466e20032b07f993548a6e9cfd4f9dfaef871b8a77d9dd299efc453ef214dcd188ca68bdc89f56559e773703ebaa1b7908779f5e0cd53e8d5317fcf52dc649a3a336c600ab469fe94160293aa542f4294a0d9371effac606c7a6332e421fe4f36560baaa75b1a65471ac1f9a498424ed67773da65f351221c3b112cd748a6f90a6e93f255af732b08addb97c1ea71872e82aa30de5750e9f3cbfa7de685f0669585b405b9ba338a824dff50afb8d75feb87a5610a8289298f855202c9956a6877ca8399e7a5e6a611abd3d494277a8b09616bfc572e7ffd292685aa9012ac40857b75adc39f0c866a902d55e2977255a9a7544a8aea98d045106b83bedd2e6274685a9c5888f6f587765a08dcc7946a9e9299871686f8239d8bbb688a9e9981739f7398b76d97f481aaa0304d1a9ad993879185836a7aa17d2b8033a4837ead9d87516aa68ab4b0f693147fd3fe646c2ab1d11fc264d279f37414b4754ab575e5a866f65bcc67292cadbab5efd823902e6c8784e898506abbc1a3c1debc2439a0f78d974abf293bff021db0c85a95c90b8ac01a0c353485fb79c667b772fac2e486f8d3d392322f75c7694ac6b137f55cfc7a55c86a1d22aac7637111480bacc298a522873ac766d2aad38053e9a4592212bacb3f2a8bd183f1ce5fe7b9661ad084b1b0052020b382b7957c0ad6de7f992cb26da867c768210ad82f9238f176c08976cb6b97eade954f94eb817e47a770ea23baf8d18d745994c3b36bb4c1c1eafb33791b2e99fbb7c912c3b36b10a9696d2886042f012e0a46cb12bb807b594273567a989c3c5b14a0b43004f8b09dad8b63fe8b15f5f357d13ff2b7e880b990cb1d8b95009db0851cae9b78965b318f4a9ad9e5f6ebcbdc7cb65b3ec2240f8011de32cd6cfa901b47e99408bf9373a8cc59a68aeb4bd67393a391ffa817bab0c0cb501854628022c57a0e9833b0eb5a86daac5f053cff896332a56b6c90789bb7b6a96554da8baa5b7221e3aecf6d679a1094e2a7fb759350e9826474cd05429b21fb7e300cba6d9c3011c19a891c8b80a5fb5472967031b87857077b81b3aecbb44fde436242c5e9fb9190104999932e972a318b5c9b9c3e1f4d0dfa28a2c89db9b75b9e202f315d6e8cc9803b9b689b9e9e3772a378b1ec0bab29c85b9ea52780f376b12a69875a33bba2289c84b00838d132f2ccb62bd6a5a5c98757464d336b7ca85bd6bfd02cbd3a9a7987d619246bf64b14c6c97b13687617eb2aac1f38a941e39f20ac58398f178c1f9c62e0016832798c07007f0c2f04729564f29812eee0590eac333752edcf614351d1148a5c9c4a1364611693bedd1891298dcc50c2ec249fa10674ffcb527c9c6e546ee11b40e788dd5496ce5c6f857a1f314eb0b4b1e9f3b46c73cad4a2147f02d0b84ce6c58c7a8e4a1f68bed393055684834c7aa0387c4f4e9fc86672c7915c7f978670c2cac11fbdeeae868c801a6feab6aaee378c75c89e7c808b489f06124a9f7bac5cc28c842fb83997729f23a963e7fa3c84af16cba0b6bf6786b97afccc890e61e38b8bb27aab9972a3fc8a1cf5d09190b1bf6b3ffdd46c8ce8bbbd79b3edf8eee0984cac93e406b0a5e9bfa88ad9955aaca2ca759d28b9871b3aaf87917ca328e92dd16c80b31789884a1cae8ff05c7b789288743c12826caea3b234bca68fb8359128e80cb5ba536e07ce28f4d2155a829cbb56b2b68bdc5b8eba17393b2cc081459c4cdca9af23ae979b3cc7ed7e1caec4b841abac23b3accd678e7a3cb471993aeb2bf6bccf474e906bdb5beca769e9699cd08e81fcb23bfe3e77a8e5d4bcdf202d0ac38e4bb1aaa54d587ce65511c05e73c8cb3ed839b6aced81900d72288385c25a88b47cf54adcaf10fc7308927c3caa3d0288a14175fdf47d728a7b12ad0c647a9b9e0f57efbb1065588d0fec8af0a3e73c9e73af9ab89d25cca34dbd11940491e939063d2c9050643fac4a27c64f2696cd2d2fe4a0dff0fa69aa4482c98d2de1f95263ba9cb9be1d9bfaad3690709ea5377d6b37777ab56d501de1a1b90eb38250c373196d5b35877a8d95e795af7b0147cd666cb5bb64e41537e87858c4ed67bde9af2fbb09af86786e2acd68e09885044e55a5be7ac9a25d6bbc4b113e85037e54ff859a2d6d6d9e01e78262b3db02dcb00d6f25db243552d6990b6f9d743d75e5bb33f58523bed92c39449d7a8bd62fd99b81c6dfb73f8c1d7ed92180afa2fec4b1a94678ed8011701cface104379a4cb47dd806909308f0fc1c4b4c2d74d1d8ae2918830d7e42eb9ca9969ad9c859a014cc3b70b5636914a9da7a880f6e93d9fcbb9e79726cdae17731c6151521aeb790cc2cdaeafecaddc7e6a918473d8ae3daec457ef8a9d9dba2e8b58cf2db0e23973a1afc3782a10af7c9db2dc9e80d23d04188570dbd9ddb432194aec540f5e8a899b2f1db4abda019de0f302c93696470dc1567b9d73899d1ec400ddf67dca61b130b02aab37ba947a49ddcc7263ed9920e00cf0b89dad8dcfc551ea4dcb43a947c7bfa99dd8d4928397f5eb10685f6cdd9de9bd1dd0ced3c033fe1c9a54be0f81980c515f6679946885c6fe188a9d8d6ac681eac511f3c86e2e8b887d674f85d5a692b99f6e3b93ba3fce007f99137751f4ce495b2882c558dbd59d98ad363e5021ebab8aeb81f0a5fab83a9e5a7ee223afacd344ed6d07d15e5a8b4091f3931e955e494bdd9e5eb76662b1c1a1efef9fc7b09e748519cca490fe7029e993a68e7b79cfda036fc05775ea71976e7c80184d6ba12ba9a96d8579fe854fb03a609fab519b66d57b0e8668d3aef393a3752b16f11cae8ebd0b3434a23f000646777f4e94bafcdb877fca7af6dd989b0e9c8d1dcd9df39d8910ed5195ae9f964e1b7dc8ca9178d039eabea23dc1dccc7e41a5fa829778dea3fb606333bf392559739e8afea782114a7eb2d32fa4da872a3eaad73af99b806e5bd6857c19eeb0fbbe31ab7aeaba2be197d72ebc5064eaa5af6391bb4b8666cebf969384a9961f28bab999e95ecce4c750cda3c183ab22c26d6ed4145a6c967ed0ba81eaeeed5ee41da1cd32856bb549ecafed9ee62f9f0fe391916bf49d1aa2def3b4526eb045c3fab51ebed10efcaa8ffaee7fc2c6988863523efcf42f0dc55a82a913824dd8ef0469419e925af0bb9838ead76f0e8f0231d841d1c6a2f1dff9df0ebcddc0405bb9d6fb019574df310933f4ab885af2c7f4673b6f347c5665e37e82fdd0c9086d0f3ceae829753e13db58aa1fbf6f5549297ab1dac138a7cf9d1caf58a62e02e0942899b3136aa82f60aa2001db7c7e01ae7aaaab7f61640eb179ef924579e4a381bf627dd7287d609d62c5e0fb89bf75d8dec781d4fd728b38d5dbdf7e95d32188b1701b819fa5d6cf8f982901048d8189a5b928745f91ca7d9f4f9783d6b8c9ee26df994b7516bd6fdb8139686fab7f998df75c806abfe8b1b2caa1afa0ab7d10ecb5b03bac8b7ead9fa342799a519627f00e91bbcabfa569efa6d2a13deab1d5b4f09fa62c7696ec86c7c90f93ee66afa71283f69278a508fdbd2870cfabda3d70b1adc3743ac0c2e4bfb6849a8ca4b5b7ec986bb6b42fb813c6d791a3569582c78d316fb886e622dd4d3a517aa659c8efba6cab4f139f1dd48986afb28fbd6ff85f6f4aa08586bb4e8c8fbe6e3f70caefebb0e66a85c45fbec4e72a90609cd2b96df38b8fbf814d9e63baa66aa1c8fe209fc60c16497e768976998c0b0edfc999f55a53cf3146b8b4b1e9ffca93e6a85d6bf0eae932677d9fdae953e2439aab25ab264cdd1fe09913cd60218197b31796b07fe261c3d02e675b6b39e7ace89fe66eca5f919f889eaab68cbdffeed26be42e86b59f921a6dcc7feee70e3293417a8ee49571e99fef09897130afc79d1cabf9656ff265470f9b434b65858fe75bdff31f9701bc885d4ca675a3790"
    var table: [UInt32: [UInt8]] = [:]
    var learned: [String: String] = [:]
    var held = Set<String>()
    var lastPacket = Date.distantPast
    var lastChange = Date()
    var lastRaw: [UInt8] = []
    var onState: ((String) -> Void)?
    var wasActive = false
    var watchdog: Timer?

    init() {
        let hx = [UInt8](BLEPad.tableHex.utf8)
        func nib(_ c: UInt8) -> UInt8 { return c >= 97 ? c - 87 : (c >= 65 ? c - 55 : c - 48) }
        var i = 0
        while i + 26 <= hx.count {
            var bytes: [UInt8] = []
            for j in 0..<13 { bytes.append(nib(hx[i + j * 2]) << 4 | nib(hx[i + j * 2 + 1])) }
            table[BLEPad.key(bytes[0], bytes[1], bytes[2], bytes[3])] = Array(bytes[4...])
            i += 26
        }
        learned = (UserDefaults.standard.dictionary(forKey: "arcade.blepad.learn") as? [String: String]) ?? [:]
        for (k, v) in learned {
            guard let kk = UInt32(k, radix: 16) else { continue }
            let vb = [UInt8](v.utf8)
            var arr: [UInt8] = []
            var q = 0
            while q + 1 < vb.count { arr.append(nib(vb[q]) << 4 | nib(vb[q + 1])); q += 2 }
            if arr.count == 9 { table[kk] = arr }
        }
        watchdog = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in self?.tick() }
    }

    static func key(_ a: UInt8, _ b: UInt8, _ c: UInt8, _ d: UInt8) -> UInt32 {
        return UInt32(a) << 24 | UInt32(b) << 16 | UInt32(c) << 8 | UInt32(d)
    }

    var active: Bool { return Date().timeIntervalSince(lastPacket) < 2 }

    func tick() {
        if !active && !held.isEmpty { apply([]) }
        if active != wasActive { wasActive = active; ArcadePad.shared.onChange?() }
    }

    func feed(_ data: Data) {
        guard data.count == 20 else { return }
        let b = [UInt8](data)
        lastPacket = Date()
        if !wasActive { wasActive = true; ArcadePad.shared.onChange?() }
        let k = BLEPad.key(b[0], b[1], b[18], b[19])
        guard let ref = table[k] else {
            // 처음 보는 칸: 1초 넘게 아무것도 안 누른 상태면 가만히 있는 값으로 배워 둔다
            if held.isEmpty && Date().timeIntervalSince(lastChange) > 1 {
                let v = Array(b[2...10])
                table[k] = v
                learned[String(format: "%08X", k)] = v.map { String(format: "%02X", $0) }.joined()
                if learned.count % 10 == 0 { UserDefaults.standard.set(learned, forKey: "arcade.blepad.learn") }
            }
            return
        }
        var p = [UInt8](repeating: 0, count: 9)
        for i in 0..<9 { p[i] = b[i + 2] ^ ref[i] }
        lastRaw = p
        let lx = Int(p[0] ^ 0x80), ly = Int(p[1] ^ 0x80), rx = Int(p[2] ^ 0x80), ry = Int(p[3] ^ 0x80)
        var now = Set<String>()
        let b8 = p[6], b9 = p[7], hat = p[8] & 0x0F
        if b8 & 0x01 != 0 { now.insert("A") }
        if b8 & 0x02 != 0 { now.insert("B") }
        if b8 & 0x08 != 0 { now.insert("X") }
        if b8 & 0x10 != 0 { now.insert("Y") }
        if b8 & 0x40 != 0 { now.insert("L") }
        if b8 & 0x80 != 0 { now.insert("R") }
        if b9 & 0x01 != 0 || p[4] > 0x60 { now.insert("ZL") }
        if b9 & 0x02 != 0 || p[5] > 0x60 { now.insert("ZR") }
        if b9 & 0x04 != 0 { now.insert("-") }
        if b9 & 0x08 != 0 { now.insert("+") }
        if b9 & 0x20 != 0 { now.insert("L3") }
        if b9 & 0x40 != 0 { now.insert("R3") }
        if [8, 1, 2].contains(hat) || ly < 64 { now.insert("up") }
        if [2, 3, 4].contains(hat) || lx > 192 { now.insert("right") }
        if [4, 5, 6].contains(hat) || ly > 192 { now.insert("down") }
        if [6, 7, 8].contains(hat) || lx < 64 { now.insert("left") }
        if ry < 64 { now.insert("rup") }
        if ry > 192 { now.insert("rdown") }
        if rx < 64 { now.insert("rleft") }
        if rx > 192 { now.insert("rright") }
        apply(now)
    }

    func apply(_ now: Set<String>) {
        guard now != held else { return }
        let down = now.subtracting(held), up = held.subtracting(now)
        held = now
        lastChange = Date()
        for n in down { emit(n, true) }
        for n in up { emit(n, false) }
        let raw = lastRaw.map { String(format: "%02X", $0) }.joined(separator: " ")
        onState?("누름: " + (held.isEmpty ? "없음" : held.sorted().joined(separator: " ")) + "   [" + raw + "]")
    }

    // 오락실 화면
    static let arcadeMap: [String: PadButton] = ["A": .a, "B": .b, "X": .x, "Y": .y, "L": .lb, "R": .rb, "+": .menu,
                                                 "up": .up, "down": .down, "left": .left, "right": .right,
                                                 "rup": .zoomIn, "rdown": .zoomOut, "rleft": .rotL, "rright": .rotR]
    // 게임: 화면의 가상 패드(PVControllerViewController)를 대신 눌러 준다 — iCade 설정은 iOS 12 에서 앱을 꺼뜨려 쓰지 않는다(12/8)
    var dirs = Set<String>()
    var pressedButtons: [String: JSButton] = [:]

    func emit(_ n: String, _ down: Bool) {
        if down, let t = ArcadePad.shared.target, let pb = BLEPad.arcadeMap[n] { t.pad(pb); return }
        if ArcadePad.shared.target != nil { return }
        guard let vc = BLEPad.findControllerVC() else { return }
        let props = BLEPad.props(vc)
        switch n {
        case "up", "down", "left", "right":
            if down { dirs.insert(n) } else { dirs.remove(n) }
            guard let d = vc as? JSDPadDelegate, let pad = props["dPad"] as? JSDPad else { return }
            let u = dirs.contains("up"), dn = dirs.contains("down"), l = dirs.contains("left"), r = dirs.contains("right")
            var dir: JSDPadDirection = .none
            if u && l { dir = .upLeft } else if u && r { dir = .upRight } else if dn && l { dir = .downLeft } else if dn && r { dir = .downRight }
            else if u { dir = .up } else if dn { dir = .down } else if l { dir = .left } else if r { dir = .right }
            if dir == .none { d.dPad(pad, didRelease: .none) } else { d.dPad(pad, didPress: dir) }
        case "+", "-", "L3", "R3":
            guard let ss = vc as? StartSelectDelegate else { return }
            switch (n, down) {
            case ("+", true): ss.pressStart(forPlayer: 0)
            case ("+", false): ss.releaseStart(forPlayer: 0)
            case ("-", true): ss.pressSelect(forPlayer: 0)
            case ("-", false): ss.releaseSelect(forPlayer: 0)
            case ("L3", true): ss.pressL3(forPlayer: 0)
            case ("L3", false): ss.releaseL3(forPlayer: 0)
            case ("R3", true): ss.pressR3(forPlayer: 0)
            default: ss.releaseR3(forPlayer: 0)
            }
            // + 와 − 를 같이 누르면 에뮬 메뉴(저장·불러오기·나가기)
            if down && held.contains("+") && held.contains("-") { BLEPad.pressMenu(vc) }
        default:
            guard let bd = vc as? JSButtonDelegate else { return }
            if down {
                guard let b = BLEPad.button(for: n, props) else { return }
                pressedButtons[n] = b
                bd.buttonPressed(b)
            } else if let b = pressedButtons.removeValue(forKey: n) {
                bd.buttonReleased(b)
            }
        }
    }

    static func props(_ o: Any) -> [String: Any] {
        var out: [String: Any] = [:]
        var m: Mirror? = Mirror(reflecting: o)
        while let mm = m {
            for c in mm.children {
                guard let l = c.label else { continue }
                let v = Mirror(reflecting: c.value)
                if v.displayStyle == .optional, let f = v.children.first { out[l] = f.value } else { out[l] = c.value }
            }
            m = mm.superclassMirror
        }
        return out
    }

    static func findControllerVC() -> UIViewController? {
        func walk(_ v: UIViewController?) -> UIViewController? {
            guard let v = v else { return nil }
            if v is JSButtonDelegate && v is JSDPadDelegate { return v }
            for c in v.children { if let f = walk(c) { return f } }
            return walk(v.presentedViewController)
        }
        return walk(UIApplication.shared.keyWindow?.rootViewController)
    }

    // 스위치 배치 패드(오른쪽 A·아래 B·위 X·왼쪽 Y): 같은 글자 단추가 있으면 그것, 없으면 같은 위치 단추
    static func button(for n: String, _ p: [String: Any]) -> JSButton? {
        switch n {
        case "L": return p["leftShoulderButton"] as? JSButton
        case "R": return p["rightShoulderButton"] as? JSButton
        case "ZL": return (p["leftShoulderButton2"] as? JSButton) ?? (p["zTriggerButton"] as? JSButton)
        case "ZR": return (p["rightShoulderButton2"] as? JSButton) ?? (p["zTriggerButton"] as? JSButton)
        default: break
        }
        guard let g = p["buttonGroup"] as? UIView else { return nil }
        let bs = g.subviews.compactMap { $0 as? JSButton }
        guard !bs.isEmpty else { return nil }
        if let b = bs.first(where: { $0.titleLabel?.text == n }) { return b }
        switch n {
        case "A": return bs.max { $0.frame.midX < $1.frame.midX }
        case "Y": return bs.min { $0.frame.midX < $1.frame.midX }
        case "B": return bs.max { $0.frame.midY < $1.frame.midY }
        case "X": return bs.min { $0.frame.midY < $1.frame.midY }
        default: return nil
        }
    }

    static func pressMenu(_ vc: UIViewController) {
        func find(_ v: UIView) -> MenuButton? {
            if let m = v as? MenuButton { return m }
            for s in v.subviews { if let f = find(s) { return f } }
            return nil
        }
        var p: UIViewController? = vc
        while let q = p { if let m = find(q.view) { m.sendActions(for: .touchUpInside); return }; p = q.parent }
    }
}

final class ArcadeHIDTestViewController: UIViewController {
    let text = UITextView()
    let guide = UILabel()
    var steps: [String] = []
    var stepTimer: Timer?

    func runGuide() {
        let keys = ["A", "B", "X", "Y", "십자 ↑", "십자 ↓", "십자 ←", "십자 →", "L", "R", "ZL(L2)", "ZR(R2)", "+", "−",
                    "왼쪽 스틱 ↑", "왼쪽 스틱 ↓", "왼쪽 스틱 ←", "왼쪽 스틱 →", "왼쪽 스틱 누르기(L3)",
                    "오른쪽 스틱 ↑", "오른쪽 스틱 ↓", "오른쪽 스틱 ←", "오른쪽 스틱 →", "오른쪽 스틱 누르기(R3)", "A+B 같이"]
        steps = ["아무것도 누르지 마세요"]
        for k in keys { steps.append("\(k) 누르고 계세요"); steps.append("놓으세요") }
        steps.append("끝 — 저장했습니다")
        stepTimer?.invalidate()
        var i = 0
        let next: () -> Void = { [weak self] in
            guard let self = self else { return }
            guard i < self.steps.count else { self.stepTimer?.invalidate(); return }
            let st = self.steps[i]
            self.guide.text = st
            self.guide.textColor = st.contains("누르고") ? ArcadeLayout.green : .white
            BLEProbe.shared.mark(st)
            i += 1
        }
        next()
        stepTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: true) { _ in next() }
    }
    override var prefersStatusBarHidden: Bool { return true }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        text.frame = view.bounds.insetBy(dx: 12, dy: 70)
        text.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        text.backgroundColor = .black
        text.textColor = UIColor(red: 0.6, green: 1, blue: 0.6, alpha: 1)
        text.font = UIFont(name: "Menlo", size: 13)
        text.isEditable = false
        view.addSubview(text)
        guide.frame = CGRect(x: 0, y: view.bounds.height * 0.55, width: view.bounds.width, height: 120)
        guide.autoresizingMask = [.flexibleWidth, .flexibleTopMargin]
        guide.textAlignment = .center
        guide.font = UIFont.boldSystemFont(ofSize: 54)
        guide.adjustsFontSizeToFitWidth = true
        guide.backgroundColor = UIColor(white: 0, alpha: 0.8)
        guide.textColor = .white
        guide.text = "「단추 안내 시작」을 누르세요"
        view.addSubview(guide)
        HIDProbe.view = text
        BLEPad.shared.onState = { [weak self] st in self?.guide.text = st; self?.guide.textColor = ArcadeLayout.gold }
        let titles = ["닫기", "숨은 기기 찾기", "찾기 멈춤", "저장", "BLE 찾기", "단추 안내 시작"]
        for (i, t) in titles.enumerated() {
            let b = UIButton(type: .system)
            b.frame = CGRect(x: 8 + CGFloat(i) * 168, y: 16, width: 160, height: 44)
            b.setTitle(t, for: .normal)
            b.titleLabel?.font = UIFont.boldSystemFont(ofSize: 18)
            b.backgroundColor = UIColor(white: 0.2, alpha: 1)
            b.layer.cornerRadius = 10
            b.tag = i
            b.addTarget(self, action: #selector(tap(_:)), for: .touchUpInside)
            view.addSubview(b)
        }
        HIDProbe.add("=== 입력 기기 시험 시작 · iOS \(UIDevice.current.systemVersion) · 패드 단추를 하나씩 눌러 보세요 ===")
        if HIDProbe.manager == nil { HIDProbe.startHID() }
        if HIDProbe.btManager == nil { HIDProbe.startBT() }
        let gcs = GCController.controllers()
        BLEProbe.shared.start()
        HIDProbe.add("게임 패드로 알아본 것 \(gcs.count)개 " + gcs.map { $0.vendorName ?? "?" }.joined(separator: ", "))
    }

    @objc func tap(_ b: UIButton) {
        switch b.tag {
        case 0: stepTimer?.invalidate(); BLEProbe.shared.flush(force: true); HIDProbe.scan(false); BLEProbe.shared.stop(); HIDProbe.save(); HIDProbe.view = nil; dismiss(animated: true, completion: nil)
        case 4: BLEProbe.shared.start()
        case 5: runGuide()
        case 1: HIDProbe.scan(true)
        case 2: HIDProbe.scan(false)
        case 3: HIDProbe.save(); BLEProbe.shared.flush(force: true); HIDProbe.add("저장함: Documents/hid_log.txt · ble_raw.txt")
        default: break
        }
    }
}

// MARK: 묶음 고르기(디스크 1~4 · 본편/EX)

final class ArcadeChooserView: UIView {
    var onPick: ((Int?) -> Void)?
    var buttons: [UIButton] = []
    var focus: Int
    weak var panel: UIView?

    init(frame: CGRect, title: String, labels: [String], start: Int, padNames: (String, String)?) {
        focus = start
        super.init(frame: frame)
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        backgroundColor = UIColor(white: 0, alpha: 0.72)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(cancel(_:))))
        let bw: CGFloat = 200, bh: CGFloat = 64, gap: CGFloat = 18
        let total = CGFloat(labels.count) * bw + CGFloat(max(labels.count - 1, 0)) * gap
        let panel = UIView(frame: CGRect(x: 0, y: 0, width: max(total + 80, 520), height: 260))
        panel.center = CGPoint(x: bounds.midX, y: bounds.midY)
        panel.autoresizingMask = [.flexibleLeftMargin, .flexibleRightMargin, .flexibleTopMargin, .flexibleBottomMargin]
        panel.backgroundColor = ArcadeLayout.ink
        panel.layer.cornerRadius = 18
        panel.layer.borderColor = UIColor(white: 1, alpha: 0.85).cgColor
        panel.layer.borderWidth = 2
        addSubview(panel)
        self.panel = panel
        let t = UILabel(frame: CGRect(x: 20, y: 18, width: panel.bounds.width - 40, height: 70))
        t.text = title
        t.numberOfLines = 2
        t.textAlignment = .center
        t.textColor = .white
        t.font = UIFont.boldSystemFont(ofSize: 22)
        t.adjustsFontSizeToFitWidth = true
        t.minimumScaleFactor = 0.6
        panel.addSubview(t)
        var x = (panel.bounds.width - total) / 2
        for (i, l) in labels.enumerated() {
            let b = UIButton(type: .custom)
            b.frame = CGRect(x: x, y: 104, width: bw, height: bh)
            b.setTitle(l, for: .normal)
            b.titleLabel?.font = UIFont.boldSystemFont(ofSize: 24)
            b.layer.cornerRadius = 14
            b.tag = i
            b.addTarget(self, action: #selector(tapped(_:)), for: .touchUpInside)
            panel.addSubview(b)
            buttons.append(b)
            x += bw + gap
        }
        let hint = UILabel(frame: CGRect(x: 20, y: 196, width: panel.bounds.width - 40, height: 40))
        hint.text = padNames.map { "◀▶ 고르기 · \($0.0) 시작 · \($0.1) 닫기" } ?? "누르면 시작 · 바깥을 누르면 닫기"
        hint.textAlignment = .center
        hint.textColor = UIColor(white: 0.75, alpha: 1)
        hint.font = UIFont.systemFont(ofSize: 17)
        panel.addSubview(hint)
        paint()
    }
    required init?(coder: NSCoder) { fatalError() }

    func paint() {
        for (i, b) in buttons.enumerated() {
            let on = i == focus
            b.backgroundColor = on ? ArcadeLayout.green : UIColor(white: 0.18, alpha: 1)
            b.setTitleColor(on ? .black : .white, for: .normal)
            b.layer.borderWidth = on ? 3 : 0
            b.layer.borderColor = UIColor.white.cgColor
        }
    }

    func pad(_ b: PadButton) {
        switch b {
        case .left: focus = (focus + buttons.count - 1) % buttons.count; paint()
        case .right: focus = (focus + 1) % buttons.count; paint()
        case .a: finish(focus)
        case .b, .menu, .down: finish(nil)
        default: break
        }
    }

    @objc func tapped(_ b: UIButton) { finish(b.tag) }
    @objc func cancel(_ g: UITapGestureRecognizer) {
        if let p = panel, p.bounds.contains(g.location(in: p)) { return }   // 판 안을 누른 건 닫지 않음
        finish(nil)
    }

    func finish(_ i: Int?) {
        let cb = onPick
        onPick = nil
        removeFromSuperview()
        cb?(i)
    }
}

// MARK: 원래 목록 화면과 잇기

extension PVGameLibraryViewController {
    // 라이브러리 화면이 보일 때마다(앱 시작·게임 끝) 오락실을 다시 띄운다. 「☰」로 원래 화면에 간 뒤엔 띄우지 않는다.
    @objc func presentArcadeIfNeeded() {
        guard presentedViewController == nil, !ArcadeShown.original else { return }
        let vc = ArcadeViewController()
        vc.library = self
        vc.modalPresentationStyle = .fullScreen
        present(vc, animated: false, completion: nil)
        _ = BLEPad.shared
        BLEProbe.shared.start()   // BLADE PLUS(G-touch) 무선 패드 자동 연결
    }
    @objc func showArcade() {
        ArcadeShown.original = false
        presentArcadeIfNeeded()
    }
    func addArcadeButton() {
        // v2.8 이 켠 iCade 설정이 iOS 12 에서 앱을 꺼뜨림 → 되돌린다(12/8)
        if PVSettingsModel.shared.myiCadeControllerSetting != .disabled {
            PVSettingsModel.shared.myiCadeControllerSetting = .disabled
            PVControllerManager.shared.resetICadeController()
        }
        let b = UIBarButtonItem(title: "🕹 오락실", style: .plain, target: self, action: #selector(showArcade))
        navigationItem.rightBarButtonItems = (navigationItem.rightBarButtonItems ?? []) + [b]
    }
}

enum ArcadeShown { static var original = false }

// 즐겨찾기(게임 md5 로 기억) — 노트20과 같게 홈 두 번째 버튼·Y·「즐겨찾기만」(B)
enum ArcadeFavs {
    static let key = "arcade.favs"
    static var all: Set<String> { return Set(UserDefaults.standard.stringArray(forKey: key) ?? []) }
    static func has(_ g: PVGame) -> Bool { return all.contains(g.md5Hash.uppercased()) }
    static func toggle(_ g: PVGame) {
        var s = all; let k = g.md5Hash.uppercased()
        if s.contains(k) { s.remove(k) } else { s.insert(k) }
        UserDefaults.standard.set(Array(s), forKey: key)
    }
}
