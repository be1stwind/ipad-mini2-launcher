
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

    var connected: Bool { return !GCController.controllers().isEmpty }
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
    }
    @objc func showArcade() {
        ArcadeShown.original = false
        presentArcadeIfNeeded()
    }
    func addArcadeButton() {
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
