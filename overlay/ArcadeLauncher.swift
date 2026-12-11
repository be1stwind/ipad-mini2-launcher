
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

    var connected: Bool { return !GCController.controllers().isEmpty || BLEPad.shared.active || BLEPad.shared.linked }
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
    // 3D 케이스 그림은 배경 없는 PNG → 회색 판·테두리 없이 그림만(노트20처럼), 고른 것은 은은한 흰 빛
    var isCase = false { didSet { contentView.backgroundColor = isCase ? .clear : UIColor(white: 0.14, alpha: 1); contentView.clipsToBounds = !isCase } }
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
        if isCase {
            contentView.layer.borderWidth = 0
            imageView.layer.shadowColor = UIColor.white.cgColor
            imageView.layer.shadowRadius = 10
            imageView.layer.shadowOffset = .zero
            imageView.layer.shadowOpacity = on ? 0.55 : 0
        } else {
            imageView.layer.shadowOpacity = 0
            contentView.layer.borderWidth = on ? 3 : 0
            contentView.layer.borderColor = UIColor.white.cgColor
        }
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
    let shelfShade = CAGradientLayer()
    let heroMask = CAGradientLayer()
    let hintLabel = UILabel()
    let hintBar = ArcadeHintBar()
    let lbBadge = ArcadeBadge(), rbBadge = ArcadeBadge()
    let playBadge = ArcadeBadge()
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
        menuButton.addTarget(self, action: #selector(openMenu), for: .touchUpInside)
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
        // 팩 구경 단추는 두지 않는다(12/8 대표) — 아래 표지를 길게 누르면 팩 구경
        favButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 22)
        favButton.setTitleColor(.white, for: .normal)
        favButton.backgroundColor = UIColor(white: 0, alpha: 0.35)
        favButton.layer.cornerRadius = 25
        favButton.addTarget(self, action: #selector(toggleFav), for: .touchUpInside)
        favButton.addGestureRecognizer(UILongPressGestureRecognizer(target: self, action: #selector(favLongPress(_:))))
        view.addSubview(favButton)

        shelfBack.backgroundColor = .clear
        shelfShade.colors = [ArcadeLayout.ink.withAlphaComponent(0).cgColor, ArcadeLayout.ink.withAlphaComponent(0.85).cgColor, ArcadeLayout.ink.cgColor]
        shelfShade.locations = [0, 0.45, 1]
        shelfBack.layer.addSublayer(shelfShade)
        heroMask.colors = [UIColor.black.cgColor, UIColor.black.cgColor, UIColor.clear.cgColor]
        heroMask.locations = [0, 0.8, 1]
        heroView.layer.mask = heroMask
        shelfBack.isUserInteractionEnabled = false
        view.insertSubview(shelfBack, aboveSubview: heroView)   // 단추·글자 아래, 큰 그림 위
        shelf = UICollectionView(frame: .zero, collectionViewLayout: ArcadeShelfLayout())
        shelf.backgroundColor = .clear
        shelf.showsHorizontalScrollIndicator = false
        shelf.decelerationRate = .fast
        shelf.register(ArcadeCoverCell.self, forCellWithReuseIdentifier: "c")
        shelf.dataSource = self
        shelf.delegate = self
        view.addSubview(shelf)
        let packPress = UILongPressGestureRecognizer(target: self, action: #selector(shelfLongPress(_:)))
        packPress.minimumPressDuration = 0.45
        shelf.addGestureRecognizer(packPress)
        hintLabel.font = UIFont.systemFont(ofSize: 14)
        hintLabel.textColor = UIColor(white: 0.8, alpha: 1)
        view.addSubview(hintLabel)
        view.addSubview(hintBar)
        view.addSubview(lbBadge)
        view.addSubview(rbBadge)
        playBadge.dark = true
        playButton.addSubview(playBadge)
        emptyLabel.text = "아직 게임이 없습니다.\n오른쪽 위 ☰ → 「프로비넌스 원래 화면」에서 게임을 넣어 주세요."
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
        heroBlur.frame = box.insetBy(dx: 0, dy: 0).offsetBy(dx: 0, dy: 0)
        view.viewWithTag(77)?.frame = box
        layoutHero()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        topShade.frame = CGRect(x: 0, y: 0, width: w, height: 90)
        bottomShade.frame = box
        CATransaction.commit()
        appLabel.frame = CGRect(x: 20, y: 7, width: 130, height: 30)
        tabBar.frame = CGRect(x: 196, y: 5, width: w - 196 - 236, height: 34)
        countLabel.frame = CGRect(x: w - 190, y: 7, width: 135, height: 30)
        menuButton.frame = CGRect(x: w - 50, y: 3, width: 40, height: 38)
        let L = ArcadeLayout.textLeft
        let baseY = box.height - 245
        logoView.frame = CGRect(x: L, y: max(ArcadeLayout.topBar + 12, baseY - ArcadeLayout.logoMax.height - 10),
                                width: ArcadeLayout.logoMax.width, height: ArcadeLayout.logoMax.height)
        titleLabel.frame = CGRect(x: L, y: baseY, width: 720, height: 48)
        lineLabel.frame = CGRect(x: L, y: baseY + 52, width: 720, height: 24)
        descLabel.frame = CGRect(x: L, y: baseY + 82, width: ArcadeLayout.descWidth, height: 46)
        playButton.frame = CGRect(x: L, y: baseY + 142, width: 200, height: 50)
        favButton.frame = CGRect(x: L + 216, y: baseY + 142, width: 200, height: 50)
        packButton.frame = CGRect(x: L + 432, y: baseY + 142, width: 170, height: 50)
        let fade: CGFloat = 70   // 큰 그림과 표지 줄 사이를 70pt 그라데이션으로 잇는다
        shelfBack.frame = CGRect(x: 0, y: box.maxY - fade, width: w, height: h - box.maxY + fade)
        CATransaction.begin(); CATransaction.setDisableActions(true)
        shelfShade.frame = shelfBack.bounds
        shelfShade.locations = [0, NSNumber(value: Double(fade / shelfBack.bounds.height) * 1.6), 1]
        CATransaction.commit()
        shelf.frame = CGRect(x: 0, y: box.maxY + 4, width: w, height: ArcadeLayout.shelfHeight - ArcadeLayout.hintHeight - 4)
        shelf.contentInset = UIEdgeInsets(top: 0, left: w / 2 - ArcadeLayout.coverMinW / 2, bottom: 0, right: w / 2 - ArcadeLayout.coverMinW / 2)
        // 12/10 대표 「선택은 마지막 게임인데 리스트는 첫 케이스가 중앙에 왼쪽이 비게 나와」: 처음 목록을 채울 땐 표지 줄 크기가 0이라 가운데 맞춤이 안 먹음 → 크기가 정해진 뒤 다시 맞춤
        if shelf.bounds.width > 0, shelf.bounds.width != shelfCenteredW, !entries.isEmpty {
            shelfCenteredW = shelf.bounds.width
            shelf.layoutIfNeeded()
            if vcur < midBase || vcur >= midBase + entries.count || vcur % entries.count != current { vcur = midBase + current }
            centerOn(vcur, animated: false)
            for case let c as ArcadeCoverCell in shelf.visibleCells { if let ip = shelf.indexPath(for: c) { c.setChosen(ip.item == vcur) } }
        }
        hintLabel.frame = CGRect(x: 20, y: h - ArcadeLayout.hintHeight, width: w - 40, height: ArcadeLayout.hintHeight - 4)
        hintBar.frame = CGRect(x: 18, y: h - ArcadeLayout.hintHeight - 4, width: w - 36, height: ArcadeLayout.hintHeight)
        hintBar.setNeedsLayout()
        layoutTabBadges()
        emptyLabel.frame = view.bounds
    }

    // 큰 그림: 가로 꽉 채우고 비율 그대로, 남는 위쪽은 흐린 같은 그림(늘리기 금지)
    func layoutHero() {
        let box = heroBox
        guard heroSize.width > 0 else { heroView.frame = box; return }
        let wide = CGRect(x: 0, y: box.maxY - box.width * heroSize.height / heroSize.width,
                          width: box.width, height: box.width * heroSize.height / heroSize.width)
        heroView.frame = wide.height <= box.height ? wide : ArcadeFit.rect(heroSize, in: box)
        CATransaction.begin(); CATransaction.setDisableActions(true)
        heroMask.frame = heroView.bounds
        CATransaction.commit()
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
        if ArcadeShown.resume, let ls = ArcadeShown.lastSys, let i = tabs.firstIndex(where: { $0.id == ls }) { tabIndex = i }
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
        emptyLabel.text = favOnly ? "이 기종에는 즐겨찾기한 게임이 없습니다.\n「즐겨찾기」를 길게 누르거나 패드 \(ArcadePad.shared.name("b")) 로 전체 보기" : "아직 게임이 없습니다.\n오른쪽 위 ☰ → 「프로비넌스 원래 화면」에서 게임을 넣어 주세요."
        for v in [playButton, packButton, favButton, titleLabel, lineLabel, descLabel, logoView] as [UIView] { v.isHidden = empty }
        hintLabel.isHidden = (empty && !favOnly) || ArcadePad.shared.connected
        hintBar.isHidden = (empty && !favOnly) || !ArcadePad.shared.connected
        if ArcadeShown.resume {
            ArcadeShown.resume = false
            if let md5 = ArcadeShown.lastMD5, let i = entries.firstIndex(where: { $0.game.md5Hash == md5 || $0.members.contains { $0.game.md5Hash == md5 } }) { current = i }
        }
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
        // 노트20처럼 즐겨찾기한 게임이면 노란 단추에 검은 글씨(12/9 대표)
        favButton.backgroundColor = fav ? UIColor(red: 1, green: 0.82, blue: 0.1, alpha: 1) : UIColor(white: 0, alpha: 0.35)
        favButton.setTitleColor(fav ? .black : .white, for: .normal)
        let star = fav ? "★" : "☆"
        let only = favOnly ? "전체 보기" : "즐겨찾기만"
        if p.connected {
            // 노트20처럼: 시작 알약 안에 검은 원 「A」, 안내 줄은 흰 단추 표시 + 회색 글, 기종 줄 양끝에 L·R 단추(12/8 대표)
            ArcadeBadge.setPlay(playButton, p.name("a"))
            playBadge.isHidden = true
            favButton.setTitle("\(star)  즐겨찾기", for: .normal)
            packButton.setTitle("\(p.name("x"))  팩 구경", for: .normal)
            hintLabel.isHidden = true
            hintBar.isHidden = entries.isEmpty && !favOnly
            var items: [(String, String)] = [("◀\u{FE0E}▶\u{FE0E}", "고르기")]
            if entries.indices.contains(current), entries[current].members.count > 1 { items.append(("▲", entries[current].groupKind == "disc" ? "디스크 고르기" : "판 고르기")) }
            items += [(p.name("x"), "팩 구경"), (p.name("y"), "즐겨찾기"), (p.name("b"), only)]
            hintBar.set(left: (BLEPad.shared.active ? "+" : "☰", "메뉴"), right: items)   // 블레이드 패드는 + 가 메뉴(12/8 대표)
            lbBadge.text = p.name("lb"); rbBadge.text = p.name("rb")
            lbBadge.isHidden = tabs.count < 2; rbBadge.isHidden = tabs.count < 2
            layoutTabBadges()
        } else {
            playBadge.isHidden = true
            hintBar.isHidden = true
            hintLabel.isHidden = entries.isEmpty && !favOnly
            lbBadge.isHidden = true; rbBadge.isHidden = true
            ArcadeBadge.setPlay(playButton, nil)
            favButton.setTitle("\(star)  즐겨찾기", for: .normal)
            packButton.setTitle("ⓘ  팩 구경", for: .normal)
            hintLabel.text = "밀어서 고르기 · 가운데 표지 누르면 시작\(groupHint(pad: false)) · 큰 그림 옆으로 밀면 기종 · 즐겨찾기 길게 누르면 \(only)"
        }
    }

    func layoutTabBadges() {
        let f = tabBar.frame
        lbBadge.sizeToFit(); rbBadge.sizeToFit()
        lbBadge.frame = CGRect(x: f.minX - lbBadge.bounds.width - 6, y: f.midY - 14, width: lbBadge.bounds.width, height: 28)
        rbBadge.frame = CGRect(x: f.maxX + 6, y: f.midY - 14, width: rbBadge.bounds.width, height: 28)
    }

    func groupHint(pad: Bool) -> String {
        guard entries.indices.contains(current), entries[current].members.count > 1 else { return "" }
        let what = entries[current].groupKind == "disc" ? "디스크" : "판"
        return pad ? " · ▲ \(what) 고르기" : " · 시작하면 \(what) 고르기"
    }

    func coverSize(_ e: ArcadeEntry) -> CGSize {
        let h = ArcadeLayout.coverHeight
        guard let s = e.sizes["box3d"] ?? e.sizes["cover"], s.height > 0 else { return CGSize(width: h * 0.72, height: h) }
        let w = max(ArcadeLayout.coverMinW, min(ArcadeLayout.coverMaxW, h * s.width / s.height))
        return CGSize(width: w, height: h)
    }

    func coverImage(_ e: ArcadeEntry) -> UIImage? {
        let k = e.game.id as NSString
        if let c = coverCache.object(forKey: k) { return c }
        let img = ArcadeStore.thumb(store.url(e.images["box3d"] ?? e.images["cover"]), maxPixel: 400)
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
        let want = current
        let apply: (UIImage?) -> Void = { [weak self] img in
            guard let self = self, self.current == want else { return }   // 늦게 온 앞 게임 그림은 버린다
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
            if let ip = shelf.indexPath(for: c) { c.setChosen(ip.item == vcur) }
        }
    }

    // 12/10 대표 「리스트의 왼쪽이 비어있으면 안된다」: 같은 목록을 여러 벌 이어 붙여 둥글게 돈다. vcur = 보이는 칸 번호, current = 게임 번호(vcur % 개수)
    var vcur = 0, shelfCenteredW: CGFloat = 0
    var copies: Int { return entries.isEmpty ? 0 : (entries.count >= 12 ? 5 : 15) }
    var midBase: Int { return entries.count * (copies / 2) }
    func centerOn(_ item: Int, animated: Bool) {
        guard shelf.bounds.width > 0 else { return }
        guard let a = shelf.collectionViewLayout.layoutAttributesForItem(at: IndexPath(item: item, section: 0)) else { return }
        shelf.setContentOffset(CGPoint(x: a.center.x - shelf.bounds.width / 2, y: 0), animated: animated)
    }
    func recenter() {   // 가운데 벌을 벗어났으면 같은 게임의 가운데 벌 칸으로 몰래 옮김
        let n = entries.count
        guard n > 0, vcur < midBase || vcur >= midBase + n else { return }
        vcur = midBase + vcur % n
        centerOn(vcur, animated: false)
        for case let c as ArcadeCoverCell in shelf.visibleCells { if let ip = shelf.indexPath(for: c) { c.setChosen(ip.item == vcur) } }
    }
    func scrollTo(_ i: Int, animated: Bool) {
        let n = entries.count
        guard n > 0, i >= 0, i < n else { return }
        if !animated || vcur < 0 || vcur >= n * copies { vcur = midBase + i; centerOn(vcur, animated: false); return }
        recenter()
        let base = vcur - vcur % n + i
        vcur = [base - n, base, base + n].min(by: { abs($0 - vcur) < abs($1 - vcur) })!
        centerOn(vcur, animated: true)
    }
    func scrollViewDidEndScrollingAnimation(_ s: UIScrollView) { if s === shelf { recenter() } }
    func scrollViewDidEndDecelerating(_ s: UIScrollView) { if s === shelf { recenter() } }
    func scrollViewDidEndDragging(_ s: UIScrollView, willDecelerate d: Bool) { if s === shelf && !d { recenter() } }

    func centeredIndex() -> Int {   // 보이는 칸 번호
        let mid = shelf.contentOffset.x + shelf.bounds.width / 2
        var best = vcur, bestD = CGFloat.greatestFiniteMagnitude
        for ip in shelf.indexPathsForVisibleItems {
            guard let a = shelf.collectionViewLayout.layoutAttributesForItem(at: ip) else { continue }
            let d = abs(a.center.x - mid)
            if d < bestD { bestD = d; best = ip.item }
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
        if let p = panel { p.pad(b); return }
        if let c = chooser { c.pad(b); return }
        if let iv = sceneInsert {
            if b == .b { iv.cancel() } else if b == .a { iv.go() }
            return
        }
        guard !launching else { return }
        switch b {
        case .up: if entries.indices.contains(current), entries[current].members.count > 1 { openChooser() }
        case .left: if !entries.isEmpty { select((current - 1 + entries.count) % entries.count) }   // 12/10 대표: 왼쪽 끝에서 왼쪽 = 목록 끝으로
        case .right: if !entries.isEmpty { select((current + 1) % entries.count) }   // 끝에서 오른쪽 = 처음으로
        case .a: play()
        case .x: openPack()
        case .y: toggleFav()
        case .b: toggleFavOnly()
        case .lb: if tabs.count > 1 { switchTab((tabIndex + tabs.count - 1) % tabs.count) }
        case .rb: if tabs.count > 1 { switchTab((tabIndex + 1) % tabs.count) }
        case .menu: openMenu()
        default: break
        }
    }

    // 오락실 메뉴(12/9 v2.24): 세이브 동기화 · 패드 시험·보정 · 프로비넌스 원래 화면
    weak var panel: ArcadePanel?
    var sync: ArcadeSync?
    @objc func openMenu() {
        guard panel == nil, chooser == nil, sceneInsert == nil, !launching, presentedViewController == nil else { return }
        let p = ArcadePanel(in: view)
        panel = p
        p.onClosed = { [weak self] in self?.updateHint() }
        p.show("오락실 메뉴", "", [
            ("세이브 동기화 (주고받기)", { [weak self, weak p] in p?.close(); self?.openSync() }),
            ("패드 시험·보정", { [weak self, weak p] in p?.close(); self?.presentHIDTest() }),
            ("프로비넌스 원래 화면", { [weak self, weak p] in p?.close(); self?.openOriginal() }),
            ("닫기", { [weak p] in p?.close() })], back: { [weak p] in p?.close() })
    }
    func openSync() {
        guard sync == nil else { return }
        var games: [PVGame] = []
        var title = ""
        if entries.indices.contains(current) {
            let e = entries[current]
            games = e.members.isEmpty ? [e.game] : e.members.map { $0.game }
            title = e.title
        }
        let s = ArcadeSync(host: view, current: games, title: title)
        sync = s
        panel = s.panel
        s.panel.onClosed = { [weak self] in self?.sync = nil; self?.updateHint() }
        s.start()
    }
    func presentHIDTest() {
        guard presentedViewController == nil else { return }
        let vc = ArcadeHIDTestViewController()
        vc.modalPresentationStyle = .fullScreen
        present(vc, animated: true, completion: nil)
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
    @objc func shelfLongPress(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began, let ip = shelf.indexPathForItem(at: g.location(in: shelf)) else { return }
        if ip.item != vcur { vcur = ip.item; select(ip.item % max(1, entries.count)) }
        openPack()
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
        guard g.state == .began, panel == nil else { return }
        presentHIDTest()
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
    weak var sceneInsert: ArcadeSceneInsertView?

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
        guard let lib = library, !launching else { HIDProbe.add("팩 고름 무시(launching=\(launching), library=\(library != nil))"); return }
        launching = true
        HIDProbe.add("팩 고름 「\(game.title)」")
        ArcadeShown.lastSys = game.systemIdentifier; ArcadeShown.lastMD5 = game.md5Hash; ArcadeShown.resume = true
        // 게임을 끝내고 돌아올 때 프로비넌스 원래 목록이 비치지 않게, 목록 화면 위에 지금 오락실 모습을 덮어 둔다(12/8 대표)
        ArcadeCover.put(on: lib, from: view)
        let sys: ArcadeSystem? = tabs.indices.contains(tabIndex) ? tabs[tabIndex].sys : nil
        let start: (UIView) -> Void = { [weak self] insert in
            guard let self = self else { return }
            ArcadePad.shared.detach()     // 에뮬 조작과 겹치지 않게
            self.coverCache.removeAllObjects()
            self.heroView.image = nil
            self.heroBlur.image = nil
            self.logoView.image = nil
            ArcadeCurtain.show(insert)
            insert.removeFromSuperview()
            self.sceneInsert = nil
            let g = game
            HIDProbe.add("게임 시작 「\(g.title)」 \(g.systemIdentifier) · 오락실 띄움=\(self.presentingViewController != nil)")
            var loaded = false
            ArcadeShown.holdUntil = Date().addingTimeInterval(5)
            let go = {
                guard !loaded else { return }
                loaded = true
                // 코어가 여럿이면 프로비넌스가 「Multiple cores found」 고르기 창을 띄워 게임이 안 뜬다 → 미리 골라 넘긴다(12/8)
                var core: PVCore? = nil
                if let sys = g.system {
                    let cores = Array(sys.cores.filter { !$0.disabled })
                    if let pref = g.userPreferredCoreID ?? sys.userPreferredCoreID { core = cores.first { $0.identifier == pref } }
                    let prefer = ["Snes9x", "mGBA", "Gambatte", "Genesis Plus GX", "GenesisPlusGX", "FCEU", "Nestopia"]
                    if core == nil { core = prefer.lazy.compactMap { p in cores.first { $0.projectName.lowercased().hasPrefix(p.lowercased()) } }.first }
                    if core == nil { core = cores.first }
                    HIDProbe.add("코어 " + cores.map { $0.projectName }.joined(separator: ", ") + " → " + (core?.projectName ?? "없음"))
                }
                HIDProbe.add("에뮬 부르기 lib.load")
                lib.load(g, sender: lib.view, core: core, saveState: nil)
                for t in [1.0, 4.0] {
                    DispatchQueue.main.asyncAfter(deadline: .now() + t) {
                        var v: UIViewController? = UIApplication.shared.keyWindow?.rootViewController
                        var chain: [String] = []
                        var top: UIViewController?
                        while let c = v { chain.append(String(describing: type(of: c))); top = c; v = c.presentedViewController }
                        HIDProbe.add("시작 \(Int(t))초 뒤 화면: " + chain.joined(separator: " > "))
                        // 알림 창이면 그 글을 적는다(어떤 오류인지)
                        if let tv = top, String(describing: type(of: tv)).contains("Alert") {
                            var texts: [String] = []
                            func walk(_ x: UIView) {
                                if let l = x as? UILabel, let tx = l.text, !tx.isEmpty { texts.append(tx) }
                                if let b = x as? UIButton, let tx = b.title(for: .normal), !tx.isEmpty { texts.append("[\(tx)]") }
                                x.subviews.forEach(walk)
                            }
                            walk(tv.view)
                            if let a = tv as? UIAlertController { texts.insert((a.title ?? "-") + " / " + (a.message ?? "-") + " / " + a.actions.compactMap { $0.title }.joined(separator: ","), at: 0) }
                            HIDProbe.add("알림 창 글: " + texts.joined(separator: " | "))
                        }
                    }
                }
            }
            // 닫기 완료 신호가 안 오는 경우가 있어(띄운 화면이 아니면) 0.8초 뒤에도 부른다
            if self.presentingViewController != nil { self.dismiss(animated: false) { go() } } else { go() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { if !loaded { HIDProbe.add("닫기 완료 신호 없음 → 직접 부름"); go() } }
        }
        // 노트20판 장면(방 그림 + 실제 팩 사진)이 있으면 그것으로, 없으면 옛 짧은 연출
        if let sys = sys, let slot = ArcadeSlot.table[sys.id],
           let scene = ArcadeStore.thumb(store.url(sys.images["scene"]), maxPixel: 1600) {
            let img: (String) -> UIImage? = { k in ArcadeStore.thumb(self.store.url(e.images[k]), maxPixel: 900) }
            let hero = img("hero")
            let iv = ArcadeSceneInsertView(frame: view.bounds, slot: slot, scene: scene,
                                           cart: ArcadeStore.thumb(store.url(e.images["cart"]), maxPixel: 600),
                                           title: img("title") ?? img("shot"), logo: img("logo"),
                                           box: hero ?? coverImage(e), boxIsHero: hero != nil, shot: img("shot") ?? img("title"),
                                           name: e.title, meta: ([sys.name] + [e.line]).filter { !$0.isEmpty }.joined(separator: "  ·  "),
                                           desc: e.desc, cancelLabel: ArcadePad.shared.connected ? ("\(ArcadePad.shared.name("a")) 꽂기    \(ArcadePad.shared.name("b")) 뒤로", "\(ArcadePad.shared.name("b")) 취소") : nil)
            iv.onDone = { [weak iv] in if let iv = iv { start(iv) } }
            iv.onCancel = { [weak self, weak iv] in
                iv?.removeFromSuperview()
                self?.sceneInsert = nil
                self?.launching = false
            }
            sceneInsert = iv
            view.addSubview(iv)
            return
        }
        let cart = PackTone.apply(ArcadeStore.thumb(store.url(e.images["cart"] ?? sys?.images["cart"]), maxPixel: 700))
        let insert = ArcadeInsertView(frame: view.bounds,
                                      gear: ArcadeStore.thumb(store.url(sys?.images["gear"]), maxPixel: 1600),
                                      cart: cart ?? coverImage(e))
        view.addSubview(insert)
        insert.run { start(insert) }
    }

    // MARK: 표지 줄

    func collectionView(_ c: UICollectionView, numberOfItemsInSection s: Int) -> Int { return entries.count * copies }

    func collectionView(_ c: UICollectionView, layout l: UICollectionViewLayout, sizeForItemAt ip: IndexPath) -> CGSize {
        return coverSize(entries[ip.item % entries.count])
    }

    func collectionView(_ c: UICollectionView, cellForItemAt ip: IndexPath) -> UICollectionViewCell {
        let cell = c.dequeueReusableCell(withReuseIdentifier: "c", for: ip) as! ArcadeCoverCell
        let e = entries[ip.item % entries.count]
        cell.imageView.image = coverImage(e)
        cell.isCase = e.images["box3d"] != nil
        cell.label.text = e.title
        cell.label.isHidden = cell.imageView.image != nil
        cell.setChosen(ip.item == vcur)
        if cell.imageView.image == nil {
            let g = e.game
            let key = g.customArtworkURL.isEmpty ? g.originalArtworkURL : g.customArtworkURL
            let gid = g.id
            if !key.isEmpty {
                _ = PVMediaCache.shareInstance().image(forKey: key) { [weak self] _, img in
                    DispatchQueue.main.async {
                        guard let self = self, !self.entries.isEmpty, self.entries[ip.item % self.entries.count].game.id == gid else { return }
                        cell.imageView.image = img
                        cell.label.isHidden = img != nil
                    }
                }
            }
        }
        return cell
    }

    func collectionView(_ c: UICollectionView, didSelectItemAt ip: IndexPath) {
        if ip.item == vcur { play(); return }
        vcur = ip.item
        current = ip.item % entries.count
        centerOn(vcur, animated: true)
        showCurrent(fade: true)
    }

    func scrollViewDidScroll(_ s: UIScrollView) {
        // 손으로 끌 때만 가운데 칸을 따라간다. 단추·탭으로 고른 뒤 굴러가는 동안 지나가는 칸을 고르면 앞·뒤 게임 그림이 번갈아 뜬다(12/8)
        guard s === shelf, !entries.isEmpty, s.isTracking || s.isDragging || s.isDecelerating else { return }
        let v = centeredIndex()
        if v != vcur {
            vcur = v
            current = v % entries.count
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

// MARK: 팩 꽂기 — 노트20판과 같은 연출(12/8 대표 「노트 20판처럼 해줘」, 사양: 23_스마트폰모딩/아이패드미니2/98_AI저장소/2026-12/오락실_재료/노트20_팩꽂기)
// 방 그림 속 바닥의 팩을 집어 들어 본체 홈에 꽂는다 → 딸깍 → 살짝 튐 → TV 가 위아래로 열리며 타이틀 → 게임 시작. 합계 3,260ms. B = 취소.

struct ArcadeSlot {
    let fitZoom: CGFloat, cartSat: CGFloat
    let glass: [CGFloat]            // x0 y0 x1 y1 (장면 그림 비율)
    let quad: [CGFloat]?            // 좌상 우상 우하 좌하
    let slotCx: CGFloat, slotY: CGFloat, slotW: CGFloat, floorDx: CGFloat, floorDy: CGFloat, sinkFrac: CGFloat
    let air: Bool, flip: Bool, cartTop: CGFloat, radF: CGFloat, screenAspect: CGFloat

    // slot.json(노트20 gear/scene_<기종>.jpg 와 같은 그림, md5 확인 12/8) 값 그대로
    static let table: [String: ArcadeSlot] = [
        "sfc": ArcadeSlot(fitZoom: 1.27, cartSat: 0.24, glass: [0.4703, 0.278, 0.6043, 0.4524],
                          quad: [0.4699, 0.2778, 0.6051, 0.2785, 0.6035, 0.4569, 0.4707, 0.4479],
                          slotCx: 0.545, slotY: 0.74, slotW: 0.07, floorDx: -0.27, floorDy: 0.15, sinkFrac: 0.42,
                          air: false, flip: false, cartTop: 1, radF: 0.012, screenAspect: 4.0 / 3.0),
        "md": ArcadeSlot(fitZoom: 1.27, cartSat: 0.42, glass: [0.471, 0.302, 0.613, 0.493], quad: nil,
                         slotCx: 0.637, slotY: 0.83, slotW: 0.052, floorDx: -0.155, floorDy: 0.127, sinkFrac: 0.5,
                         air: false, flip: false, cartTop: 1, radF: 0.012, screenAspect: 10.0 / 7.0),
        "gba": ArcadeSlot(fitZoom: 1.22, cartSat: 0.42, glass: [0.4675, 0.652, 0.6225, 0.827], quad: nil,
                          slotCx: 0.544, slotY: 0.586, slotW: 0.14, floorDx: -0.17, floorDy: -0.352, sinkFrac: 0,
                          air: true, flip: true, cartTop: 0.87, radF: 0.003, screenAspect: 0),
        "sms": ArcadeSlot(fitZoom: 1.7, cartSat: 0.30, glass: [0.334, 0.513, 0.428, 0.643],
                          quad: [0.334, 0.513, 0.428, 0.513, 0.428, 0.643, 0.334, 0.643],
                          slotCx: 0.396, slotY: 0.852, slotW: 0.034, floorDx: 0.154, floorDy: 0.048, sinkFrac: 0.46,
                          air: false, flip: false, cartTop: 1, radF: 0.012, screenAspect: 4.0 / 3.0),
        "gbc": ArcadeSlot(fitZoom: 1.12, cartSat: 0.34, glass: [0.486, 0.367, 0.589, 0.533], quad: nil,
                          slotCx: 0.538, slotY: 0.316, slotW: 0.11, floorDx: -0.13, floorDy: -0.2, sinkFrac: 0.12,
                          air: true, flip: true, cartTop: 1, radF: 0.003, screenAspect: 10.0 / 9.0),
    ]
}

enum ArcadeSfx {
    static var player: AVAudioPlayer?
    // 노트20 Sfx.click 과 같은 「딸깍」(22050Hz 모노 0.11초) — 파일 그대로 넣음
    static let clickB64 = "UklGRhYTAABXQVZFZm10IBAAAAABAAEAIlYAAESsAAACABAAZGF0YfISAAB87+3hhhIP4HkMhv+05pMQDuqFDsrx7vUCFB83Z/+ICcsrtUbsKmUeb0zDBoNFEByfEv0RAyFfRt8Z6zZwO4Ep8TWDFc8V5h8uP50uOCdVOJsvpiW+QyA90CDyMx0wrEP2OVUfrEWNEy4jjjTZEcMiEQkQKVgsfiA/LpEPDyEBGkwXOg/gH7oiGAoDEb7ydg7RCVgXZQ1e89/1MgBP4kHz7eQE4eLcRPhx3JPfqOPw9F3UMOGJ47TuyOoB6yPUBNjo1KTmJOjvyiDLbMzry+PT39a1yw3DWdCkztfU8ODC2ITT39bx2MvGWOBR3Z/gDd9K1GHVJ87c3VbPvNDT1fDV/dv21SjWltvw2x3ka93d8yjvtOX26f/tMPB27Nv+0wPK+QL8JPVm93H+oP5NDCMAHv/XE+4M+waJEAkIahOVHcwcCBtKFKEXTxWLIWUe4iMFHTQcTycVK5QpfClPKpMpwiHtJr0k8R8+IFskLSTIKqYu6ybpLVIucC2RJBUiqiGtICUgICUCKEwmmCDgIbUieRioHpEgtR0BHFwXaRJRGHwRghX2FdMNXwzwEN0MLAUnA9oBUQiiBRz9kwKGAqD99vhk+b/zIfHo+FX0ufEf9BXuxvAI7zjoZeed5g/l/+Ys45TjQ+Dm5X7gneDx4N/idt7a4SreBd6l3ZvZmdyX2kLZC9+f2urc4t733bTcat4d3yThN93V4H7fbOBd5IXjvuTk5sno8+YI6X7prOrl7Lfsa+5f7z/zNPOA9TH34/Tf90f7H/zn+UH7Tf7f/R8AtwADBe0G0AilBpkKoguLCicPvBCYDvoSrREmE1UWqBbPFNwWFBgxGGcYohnoG8sZchyIHGgbAh10Hlce9hx4IOIflyCTHRoePh2bH7Ad9xygHdgeHR7YG/sa0xwcG9YaQxhsF4EY4hb6FJEWuxQ2FCwRRhIFDxYQ2Q1lDMsLlAuqCBoH5AbvBGIDRwLFAOj/7/6w/Yf9N/t/+pP4yffn9Un1qvMj9K7y4fB68HXwz+1c7rXsAezi60Pqx+l16WTpm+f950Xns+bl5XTlpuSM5EPkR+Vc5CvkDeRe5YTlWeXu5CDlguUf5g3m7+Yl57joTOlH6X3pNusA69TrIex87XnuZe/o70DxjvHi8qvzF/Wt9bb2Ifgf+aL6qPsD/f/9Kf9vAPcA+gHLA+8DnwWTBvUG0AjcCY0KnAucDNMMFg7pDgwQyxCQEQsSAxN0ExEUNRSPFCQVyxX5FfoWDhdkF58X2xfXF4sXQBg5GP8X8hftF04XnhcBF5YWZxZhFpYVhxU2FVkUtxMyE7cSHRJUEaEQhA/MDhMOkw11DMQLiwqvCegIOghOB1oGLQVZBFsDZAI7AbMAW//T/tj9aPy1+/j6Ivr4+P73Gvef9m/10PTS80DzufKi8UjxfvAM8GLvn+5m7rztF+2s7IHsJuzJ63XrUesf6y/rvur36vjqs+oN6w7rP+su62nrp+sk7E3sj+z27FHtru0t7u3uR+8N8GvwCvHC8VPyEvP186r0Y/UZ9vX2wvdz+FH59Pn7+r77rPx9/T7+CP8dAL8ArgF8Ak0DPAQaBbgFmgZJBxoIzAh2CSkK2QqpCzMMvgx6DQ0OdQ7kDl8Pyg9BEJUQ9RBHEZ8R7xEfEjwSYhKEEpESmxKREpUSphJoEloSNxIQErsRfBEyEegQkRBHENsPbQ/VDloO9A1zDdQMRgyWCwgLegrQCSYJfAixB/cGQgaWBeAELARmA6QC6AEeAWEAkv/r/hz+dv20/PH7N/uI+uX5O/mB+Nz3Svew9hX2f/X+9Gj08PN68xTznvI+8tPxdPEj8erwofBb8CDw/+/e77vvoe+d753vju+T76vvxe/q7wfwQ/B38K/w7fBH8Yvx7fE/8qPyGPN/8wH0cvTs9HH1/fWO9iT3qvdG+N74ifkb+rz6YPsM/Lv8Y/0J/rb+Xv/+/6MAVgH5AZMCPwPcA3oEFgWsBUAG1gZmB/kHdAgBCXQJ7wloCtYKOguYC/sLUQypDOwMMw13DaUN2w0KDi4OQw5ZDmkOfA52DncObQ5VDjwOIw76DcoNnA1fDSAN2QyWDEcM7wuXCy4LywpkCvoJiAkMCZEIFQiUBxMHhgYCBnUF5wRXBMQDLwOcAggCdgHcAEgAuP8h/4z++v1u/d38VfzK+0P7uPo1+rb5PPnG+E/43fdy9wz3qfZK9vH1m/VI9QL1uvR89EH0D/Te87Xzk/N182PzUPNE8z/zRPNI81TzavOC86LzwvPt8x70U/SN9Mj0DvVW9aT1+vVP9qv2CPdt99L3O/iq+Bv5i/kD+nv69Ppx++77bvzv/HL99f12/vj+ff8AAIEAAwGEAQYChAL/AnoD9ANrBOAETwW+BSwGkwb3BlkHuAcQCGYItwgECU4JkgnPCQkKQApvCpoKwwrjCgALFQsoCzMLOQs7CzgLMAsiCw0L9grYCrYKjgpiCjIK/gnCCYQJQwn9CLAIYggSCLwHYwcGB6kGRgbjBXsFEwWnBDsEzANcA+wCegIHApMBIAGtADkAxv9U/+L+cv4A/pL9Jf25/FD86PuD+yD7wPpi+gj6sfld+Qz5v/h1+C/47vew93b3QfcQ9+P2uvaW9nb2W/ZF9jP2J/Ye9hr2HPYg9iv2OvZN9mT2gfah9sb27vYc9033gve79/b3N/h6+MH4C/lX+af5+flN+qX6//pa+7j7Fvx3/Nj8O/2g/QT+af7P/jX/mv8AAGUAygAuAZEB8wFUArMCEgNuA8gDIAR2BMoEGwVoBbUF/QVCBoUGxAYABzgHbAeeB8sH9AcaCDsIWghzCIkImwioCLIItwi4CLUIrgikCJQIgghrCFAIMggQCOkHwAeTB2MHLwf5Br8GggZCBgAGuwV0BSsF3gSRBEEE8AOdA0gD8wKcAkQC7AGTATkB4ACGACwA1P97/yL/yv5z/h3+yP11/SP90/yE/Dj87fuk+177GvvZ+pv6X/om+u/5vPmN+WD5NvkQ+e34zviy+Jn4hPhz+GX4W/hU+FL4UvhX+F/4avh5+Iv4ofi6+Nf49vgZ+T/5aPmU+cP59fkp+mD6mfrV+hL7UvuU+9j7Hfxk/K389vxB/Y392v0o/nb+xP4T/2L/sf8AAE4AnADqADcBgwHPARkCYgKpAu8CNAN2A7cD9gMzBG0EpgTcBA8FQAVvBZoFwwXpBQwGLAZKBmQGewaPBqAGrga4Br8GwwbEBsIGvQa0BqkGmgaIBnQGXAZCBiQGBAbhBbwFlAVpBTwFDQXcBKgEcwQ8BAIExwOLA00DDgPOAowCSgIGAsIBfgE5AfMArgBoACIA3v+Z/1T/EP/M/on+SP4H/sf9if1M/RD91vye/Gj8M/wA/ND7oft1+0v7I/v++tv6u/qd+oL6avpU+kH6Mfok+hn6EfoM+gr6CvoO+hT6Hfoo+jb6R/pb+nH6ivql+sL64voE+yn7T/t4+6L7z/v9+y38XvyS/Mb8/Pwz/Wv9pf3f/Rr+Vf6S/s7+C/9I/4b/w/8AAD0AeQC2APEALQFnAaEB2QERAkcCfAKwAuICEwNCA3ADmwPFA+0DEwQ3BFkEeQSWBLIEywThBPYECAUXBSQFLwU3BT0FQAVBBT8FOwU0BSsFIAUSBQIF8ATbBMQEqwSQBHMEVAQzBBAE7APFA50DdANJAx0D7wLAApACXwItAvoBxgGSAV0BKAHzAL0AhwBRABoA5v+w/3v/Rv8R/93+qv54/kf+Fv7n/bn9jP1g/Tb9Df3m/MD8nPx5/Fn8Ovwd/AL86fvS+737qvuZ+4v7fvt0+2v7Zfth+1/7YPti+2f7bvt3+4L7j/ue+7D7w/vY++/7B/wi/D78XPx7/Jz8v/zj/Aj9L/1W/X/9qf3U/f/9LP5Z/of+tf7k/hP/Qv9y/6H/0f8AAC8AXgCNALsA6QAXAUMBbwGaAcQB7gEWAj0CYwKHAqsCzQLtAgwDKgNGA2ADeQOPA6UDuAPKA9kD5wPzA/4DBgQMBBEEEwQUBBIEDwQKBAME+gPvA+MD1QPFA7MDoAOLA3QDXANCAycDCwPtAs4CrgKNAmoCRwIiAv0B1wGwAYkBYQE4AQ8B5gC8AJIAaAA+ABQA7P/C/5n/b/9H/x//9/7Q/qr+hP5f/jv+GP73/db9tv2Y/Xr9Xv1E/Sr9Ev38/Of80/zC/LH8o/yW/Ir8gPx4/HL8bfxq/Gn8afxr/G/8dPx7/IT8jvya/Kf8tvzG/Nj86/wA/RX9Lf1F/V/9ev2V/bL90P3v/Q/+L/5Q/nL+lf64/tv+//4j/0j/bf+S/7f/3P8AACQASQBtAJEAtQDYAPsAHQE+AV8BfwGeAb0B2gH2ARICLAJFAl0CdAKKAp4CsgLDAtQC4wLxAv0CCAMRAxkDHwMkAygDKQMqAykDJgMiAx0DFgMOAwQD+QLtAt8C0ALAAq4CmwKIAnMCXQJFAi0CFAL6AeABxAGoAYsBbQFPATEBEgHyANIAsgCSAHEAUQAwABAA8P/Q/7D/kP9w/1H/Mv8U//b+2f69/qH+hv5r/lL+Of4i/gv+9f3g/c39uv2p/Zn9if18/W/9Y/1Z/VD9Sf1D/T79Ov04/Tf9N/04/Tv9P/1F/Uv9U/1c/Wf9cv1//Y39nP2s/b39z/3i/fb9Cv4g/jb+Tv5l/n7+l/6x/sv+5v4B/x3/Of9V/3H/jv+q/8f/5P8AABwAOABVAHEAjACoAMMA3QD3ABABKQFBAVkBcAGGAZsBsAHDAdYB6AH4AQgCFwIlAjICPQJIAlICWgJhAmcCbAJwAnMCdAJ1AnQCcgJvAmsCZQJfAlcCTwJFAjoCLwIiAhUCBgL3AeYB1QHDAbEBnQGJAXQBXwFJATIBHAEEAewA1AC8AKMAigBxAFgAPwAlAAwA9P/b/8L/qf+R/3j/YP9J/zL/G/8F/+/+2v7G/rL+n/6N/nv+av5a/kv+Pf4v/iL+F/4M/gL++f3x/er95f3g/dz92f3X/db91v3Y/dr93f3h/eb97f30/fz9Bf4P/hn+Jf4x/j7+TP5b/mv+e/6L/p3+r/7B/tX+6P78/hD/Jf86/1D/Zf97/5H/p/++/9T/6v8AABYALABCAFcAbQCCAJcAqwDAANMA5wD5AAwBHQEuAT8BTwFeAW0BegGHAZQBnwGqAbQBvQHFAc0B0wHZAd0B4QHkAeYB6AHoAecB5gHjAeAB3AHXAdEBygHDAbsBsgGoAZ0BkgGGAXkBbAFeAVABQQExASEBEAH/AO4A3ADKALcApQCSAH8AawBYAEQAMQAdAAkA9//j/9D/vf+q/5f/hP9y/2D/T/89/y3/HP8M//3+7v7g/tL+xf65/q3+ov6X/o3+hP58/nT+bf5n/mL+Xf5a/lf+VP5T/lL+Uv5T/lX+WP5b/l/+ZP5p/m/+dv5+/ob+j/6Z/qP+rv65/sX+0v7f/uz++v4J/xj/J/82/0b/Vv9n/3f/iP+Z/6r/u//N/97/7/8AABEAIgAzAEQAVABlAHUAhQCVAKQAswDBANAA3QDrAPcABAEQARsBJgEwATkBQgFLAVIBWQFgAWUBagFvAXMBdQF4AXkBegF7AXoBeQF3AXQBcQFtAWkBZAFeAVcBUAFJAUEBOAEvASUBGgEQAQQB+QDtAOAA0wDGALgAqwCdAI4AgABxAGIAUwBEADUAJgAWAAcA+f/q/9v/zP+9/67/oP+S/4T/dv9p/1z/T/9D/zf/LP8h/xb/DP8C//n+8P7o/uD+2f7T/s3+yP7D/r/+u/64/rb+tP6z/rP+s/6z/rX+t/65/rz+wP7E/sn+z/7U/tv+4v7p/vH++v4D/wz/Fv8g/yr/Nf9A/0z/WP9k/3D/fP+J/5b/o/+w/77/y//Y/+b/8/8AAA0AGgAnADQAQQBOAFsAZwBzAH8AiwCWAKEArAC2AMAAygDTANsA5ADsAPMA+gAAAQYBDAERARUBGQEdAR8BIgEkASUBJgEmASUBJAEjASEBHwEcARgBFAEPAQsBBQH/APkA8gDrAOMA2wDTAMoAwQC4AK4ApACaAI8AhAB5AG4AYwBYAEwAQAA1ACkAHQARAAUA+//v/+P/2P/M/8H/tv+r/6D/lf+L/4H/d/9t/2T/W/9T/0r/Q/87/zT/Lf8n/yH/G/8W/xL/Dv8K/wf/BP8C/wD///7+/v3+/f7+/v/+Af8C/wX/CP8L/w//E/8Y/x3/Iv8o/y7/Nf87/0P/Sv9S/1r/Y/9r/3T/ff+H/5D/mv+k/67/uP/C/8z/1//h/+z/9v8AAAoAFAAeACkAMwA9AEYAUABZAGMAbAB0AH0AhQCNAJUAnACjAKoAsQC3AL0AwgDHAMwA0ADUANcA2gDdAN8A4QDiAOMA5ADkAOQA4wDiAOAA3gDcANkA1gDTAM8AywDGAMEAvAC2ALAAqgCjAJ0AlgCOAIcAfwB3AG8AZwBeAFUATQBEADsAMgApACAAFgANAA=="
    static func click() {
        guard let d = Data(base64Encoded: clickB64), let p = try? AVAudioPlayer(data: d) else { return }
        player = p
        p.play()
    }
}

enum ArcadeQuad {
    // w×h 판을 네 점(좌상·우상·우하·좌하)에 맞추는 원근 변환(앵커 0,0 기준)
    static func transform(w: CGFloat, h: CGFloat, _ p: [CGPoint]) -> CATransform3D {
        let x0 = p[0].x, y0 = p[0].y, x1 = p[1].x, y1 = p[1].y, x2 = p[2].x, y2 = p[2].y, x3 = p[3].x, y3 = p[3].y
        let dx1 = x1 - x2, dx2 = x3 - x2, dx3 = x0 - x1 + x2 - x3
        let dy1 = y1 - y2, dy2 = y3 - y2, dy3 = y0 - y1 + y2 - y3
        var g: CGFloat = 0, hh: CGFloat = 0
        let den = dx1 * dy2 - dx2 * dy1
        if abs(den) > 1e-9 { g = (dx3 * dy2 - dx2 * dy3) / den; hh = (dx1 * dy3 - dx3 * dy1) / den }
        let a = x1 - x0 + g * x1, b = x3 - x0 + hh * x3, c = x0
        let d = y1 - y0 + g * y1, e = y3 - y0 + hh * y3, f = y0
        var t = CATransform3DIdentity
        t.m11 = a / w; t.m12 = d / w; t.m13 = 0; t.m14 = g / w
        t.m21 = b / h; t.m22 = e / h; t.m23 = 0; t.m24 = hh / h
        t.m31 = 0; t.m32 = 0; t.m33 = 1; t.m34 = 0
        t.m41 = c; t.m42 = f; t.m43 = 0; t.m44 = 1
        return t
    }
}

enum ArcadeTint {
    // 안드로이드 ColorMatrix 처럼 sRGB 값 그대로 계산(색 관리 끔)
    static let context = CIContext(options: [CIContextOption.workingColorSpace: NSNull()])
    static func apply(_ img: UIImage?, sat: CGFloat, mul: (CGFloat, CGFloat, CGFloat), add: (CGFloat, CGFloat, CGFloat)) -> UIImage? {
        guard let img = img, let cg = img.cgImage else { return img }
        var ci = CIImage(cgImage: cg)
        if let f = CIFilter(name: "CIColorControls") {
            f.setValue(ci, forKey: kCIInputImageKey)
            f.setValue(sat, forKey: kCIInputSaturationKey)
            if let o = f.outputImage { ci = o }
        }
        if let f = CIFilter(name: "CIColorMatrix") {
            f.setValue(ci, forKey: kCIInputImageKey)
            f.setValue(CIVector(x: mul.0, y: 0, z: 0, w: 0), forKey: "inputRVector")
            f.setValue(CIVector(x: 0, y: mul.1, z: 0, w: 0), forKey: "inputGVector")
            f.setValue(CIVector(x: 0, y: 0, z: mul.2, w: 0), forKey: "inputBVector")
            f.setValue(CIVector(x: add.0 / 255, y: add.1 / 255, z: add.2 / 255, w: 0), forKey: "inputBiasVector")
            if let o = f.outputImage { ci = o }
        }
        guard let out = context.createCGImage(ci, from: CIImage(cgImage: cg).extent) else { return img }
        return UIImage(cgImage: out, scale: img.scale, orientation: .up)
    }
    static func draw(_ size: CGSize, _ body: (CGContext) -> Void) -> UIImage? {
        UIGraphicsBeginImageContextWithOptions(size, false, 0)
        defer { UIGraphicsEndImageContext() }
        guard let c = UIGraphicsGetCurrentContext() else { return nil }
        body(c)
        return UIGraphicsGetImageFromCurrentImageContext()
    }
}

final class ArcadeSceneInsertView: UIView {
    static let DOWN: Double = 2.100, BOUNCE: Double = 0.220, SCREEN: Double = 0.420, HOLD: Double = 0.520
    let slot: ArcadeSlot
    var onDone: (() -> Void)?
    var onCancel: (() -> Void)?
    private var link: CADisplayLink?
    private var t0: CFTimeInterval = 0
    private var clicked = false, finished = false
    private(set) var started = false                            // 처음엔 설명을 띄워 두고 기다림, A(또는 탭) 한 번 더 = 꽂기
    private var hintLabel: UILabel?
    private var hintA = "", hintB = ""

    private let sceneLayer = CALayer()
    private let screenLayer = CALayer()
    private let screenMask = CAShapeLayer()
    private let shadowLayer = CALayer()
    private let cartBox = CALayer()
    private let thickLayer = CAShapeLayer()
    private let cartLayer = CALayer()
    private var cartFront: CGImage?, cartBack: CGImage?
    private var cartRaw: CGImage?                       // 원색 팩(오른쪽에 크게 볼 때). 꽂으러 날아가는 동안 방 톤(cartFront)으로 바뀐다(12/8 대표)
    private let cartTintLayer = CALayer()
    private var cartSize = CGSize(width: 100, height: 59)

    // 장면 자리(화면 점 단위)
    private var scTx: CGFloat = 0, scTy: CGFloat = 0, scW: CGFloat = 0, scH: CGFloat = 0
    private var glassRect = CGRect.zero
    private var panelRect = CGRect.zero                          // 오른쪽 칸에 세워 둔 팩 자리(여기서 들어 기기에 꽂는다)

    init(frame: CGRect, slot: ArcadeSlot, scene: UIImage, cart: UIImage?, title: UIImage?,
         logo: UIImage?, box: UIImage?, boxIsHero: Bool, shot: UIImage?, name: String, meta: String, desc: String, cancelLabel: (String, String)?) {
        self.slot = slot
        super.init(frame: frame)
        backgroundColor = UIColor(red: 8 / 255, green: 9 / 255, blue: 14 / 255, alpha: 1)
        clipsToBounds = true
        let W = frame.width, H = frame.height
        let dp = min(H / 420, W / 900)

        // 장면: 노트20처럼 높이 × fitZoom 으로 키우고 아래 맞춤. 4:3 에선 기기·팩 자리가 왼쪽 0.02W~0.56W 안에 들도록 가로 위치만 다시 정한다(README 3절)
        let asp = scene.size.width / max(scene.size.height, 1)
        // 팩은 오른쪽 칸에서 오므로 기기(TV·본체·손에 든 몸통)만 왼쪽에 들면 된다
        let hw = slot.slotW * 0.6, gw = (slot.glass[2] - slot.glass[0]) * (slot.air ? 0.6 : 0.3)
        let xs: [CGFloat] = [slot.glass[0] - gw, slot.glass[2] + gw, slot.slotCx - hw, slot.slotCx + hw]
        // 기기·TV·바닥 팩이 0.02W~0.55W 안에 다 들게: 넓으면 덜 키운다(화면 높이는 늘 덮음)
        var zoom = slot.fitZoom
        let span = (xs.max()! - xs.min()!) * H * zoom * asp
        if span > W * 0.52 { zoom = max(1, zoom * W * 0.52 / span) }
        scH = H * zoom
        scW = scH * asp
        scTy = -(scH - H)
        let lo = xs.min()! * scW, hi = xs.max()! * scW
        var tx = W * 0.30 - (lo + hi) / 2
        if tx + hi > W * 0.54 { tx = W * 0.54 - hi }
        if tx + lo < W * 0.02 { tx = W * 0.02 - lo }
        scTx = min(0, tx)
        sceneLayer.contents = scene.cgImage
        sceneLayer.contentsGravity = .resize
        sceneLayer.frame = CGRect(x: scTx, y: scTy, width: scW, height: scH)
        layer.addSublayer(sceneLayer)
        if scTx + scW < W {                                     // 그림 오른쪽 끝은 검게 풀기
            let er = scTx + scW, ef = max(0, er - 0.14 * W)
            let g = CAGradientLayer()
            g.startPoint = CGPoint(x: 0, y: 0.5); g.endPoint = CGPoint(x: 1, y: 0.5)
            g.colors = [backgroundColor!.withAlphaComponent(0).cgColor, backgroundColor!.cgColor]
            g.frame = CGRect(x: ef, y: 0, width: er - ef + 1, height: H)
            layer.addSublayer(g)
        }
        let dim = CALayer()
        dim.backgroundColor = UIColor(white: 0, alpha: 22 / 255).cgColor
        dim.frame = bounds
        layer.addSublayer(dim)
        let gA = W * 0.44
        let rg = CAGradientLayer()                              // 오른쪽 글자 자리만 어둡게(노트20 단계 그대로)
        rg.startPoint = CGPoint(x: 0, y: 0.5); rg.endPoint = CGPoint(x: 1, y: 0.5)
        rg.colors = [0, 45, 130, 195, 222].map { UIColor(white: 0, alpha: CGFloat($0) / 255).cgColor }
        rg.locations = [0, 0.2, 0.42, 0.7, 1]
        rg.frame = CGRect(x: gA, y: 0, width: W - gA, height: H)
        layer.addSublayer(rg)

        // TV 화면
        glassRect = CGRect(x: scTx + slot.glass[0] * scW, y: scTy + slot.glass[1] * scH,
                           width: (slot.glass[2] - slot.glass[0]) * scW, height: (slot.glass[3] - slot.glass[1]) * scH)
        buildScreen(title: title)
        layer.addSublayer(screenLayer)

        // 그림자·팩
        shadowLayer.contents = ArcadeTint.draw(CGSize(width: 64, height: 64)) { c in
            let cs = CGColorSpaceCreateDeviceRGB()
            let cols = [UIColor(white: 0, alpha: 185 / 255).cgColor, UIColor(white: 0, alpha: 120 / 255).cgColor, UIColor(white: 0, alpha: 0).cgColor] as CFArray
            if let gr = CGGradient(colorsSpace: cs, colors: cols, locations: [0, 0.55, 1]) {
                c.drawRadialGradient(gr, startCenter: CGPoint(x: 32, y: 32), startRadius: 0, endCenter: CGPoint(x: 32, y: 32), endRadius: 32, options: [])
            }
        }?.cgImage
        shadowLayer.opacity = 0
        layer.addSublayer(shadowLayer)
        cartBox.frame = bounds
        layer.addSublayer(cartBox)
        thickLayer.fillColor = UIColor(red: 46 / 255, green: 44 / 255, blue: 42 / 255, alpha: 1).cgColor
        cartBox.addSublayer(thickLayer)
        let gk: CGFloat = slot.cartSat < 0.3 ? 0.88 : 1
        if let c = ArcadeTint.apply(cart, sat: slot.cartSat, mul: (0.78 * gk, 0.75 * gk, 0.66 * gk), add: (34 * gk, 30 * gk, 26 * gk)), let cg = c.cgImage {
            cartFront = cg
            cartSize = c.size
            cartRaw = cart?.cgImage ?? cg
        } else {                                                // 실제 팩 사진이 없으면 노트20처럼 회색 둥근 판
            cartFront = ArcadeTint.draw(cartSize) { c in
                c.setFillColor(UIColor(red: 70 / 255, green: 70 / 255, blue: 76 / 255, alpha: 1).cgColor)
                c.addPath(UIBezierPath(roundedRect: CGRect(origin: .zero, size: self.cartSize), cornerRadius: 10).cgPath); c.fillPath()
            }?.cgImage
        }
        if slot.flip {                                          // 팩 뒷면(회색 무지) — 노트20 cartBackBmp
            let s = cartSize
            cartBack = ArcadeTint.draw(s) { c in
                c.setFillColor(UIColor(red: 98 / 255, green: 96 / 255, blue: 92 / 255, alpha: 1).cgColor)
                c.addPath(UIBezierPath(roundedRect: CGRect(origin: .zero, size: s), cornerRadius: s.width * 0.05).cgPath); c.fillPath()
                c.setFillColor(UIColor(red: 112 / 255, green: 110 / 255, blue: 105 / 255, alpha: 1).cgColor)
                c.fill(CGRect(x: s.width * 0.04, y: 0, width: s.width * 0.92, height: s.height * 0.22))
                c.setFillColor(UIColor(white: 1, alpha: 90 / 255).cgColor)
                c.fill(CGRect(x: s.width * 0.06, y: s.height * 0.02, width: s.width * 0.88, height: s.height * 0.015))
            }?.cgImage
        }
        cartLayer.contents = cartRaw ?? cartFront
        cartTintLayer.frame = CGRect(origin: .zero, size: cartSize)
        cartTintLayer.contents = cartFront
        cartTintLayer.opacity = 0
        cartLayer.addSublayer(cartTintLayer)
        cartLayer.anchorPoint = .zero
        cartLayer.position = .zero
        cartLayer.bounds = CGRect(origin: .zero, size: cartSize)
        cartBox.addSublayer(cartLayer)

        // 오른쪽 글자: 로고·제목·정보·소개·큰 그림/게임 화면 — 아이패드는 세로가 넉넉해 크게 쓰고 칸 전체를 세로 가운데에(12/8 대표 「화면이 많이 비는데… 타이틀을 좀 더 크게, 폰트 글씨도 좀 키워」)
        let tx0 = W * 0.585, tw = W - tx0 - 28
        var y: CGFloat = 0
        var col: [UIView] = []
        if let l = logo {
            let ls = min(tw / l.size.width, 150 / l.size.height)
            let iv = UIImageView(image: l)
            iv.frame = CGRect(x: tx0, y: y, width: l.size.width * ls, height: l.size.height * ls)
            col.append(iv)
            y += iv.frame.height + 18
        }
        func label(_ s: String, _ size: CGFloat, _ bold: Bool, _ color: UIColor, lines: Int, spacing: CGFloat = 0) -> UILabel {
            let lb = UILabel()
            let ps = NSMutableParagraphStyle()
            ps.lineSpacing = spacing
            ps.lineBreakMode = .byTruncatingTail
            lb.attributedText = NSAttributedString(string: s, attributes: [
                .font: bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size),
                .foregroundColor: color, .paragraphStyle: ps])
            lb.numberOfLines = lines
            let fit = lb.sizeThatFits(CGSize(width: tw, height: .greatestFiniteMagnitude))
            lb.frame = CGRect(x: tx0, y: y, width: tw, height: ceil(fit.height))
            col.append(lb)
            return lb
        }
        y += label(name, 34, true, .white, lines: 2).frame.height + 8
        y += label(meta, 19, false, UIColor(red: 1, green: 205 / 255, blue: 150 / 255, alpha: 1), lines: 1).frame.height + 14
        if !desc.isEmpty {
            y += label(desc, 18, false, UIColor(red: 228 / 255, green: 232 / 255, blue: 244 / 255, alpha: 1), lines: 5, spacing: 5).frame.height + 24
        }
        // 아래 그림 두 장 대신 실제 팩(안드로원판처럼) — 이 팩을 들어 기기에 꽂는다(12/8 대표)
        // 팩은 남은 세로 폭을 다 채우게(위 40·아래 44 여백, 칸 폭은 넘지 않음, 비율 그대로) — 12/8 대표 「팩을 좀 더 크게. 남은 세로 폭에 맞게」
        let topM: CGFloat = 40, botM: CGFloat = 44
        let ph = max(80, min(H - topM - botM - y, tw * cartSize.height / max(cartSize.width, 1)))
        let pw = ph * cartSize.width / max(cartSize.height, 1)
        panelRect = CGRect(x: tx0, y: y, width: pw, height: ph)
        y += ph
        let oy = max(topM, (H - y) / 2)                         // 다 채우면 위 여백, 남으면 세로 가운데
        for v in col { v.frame.origin.y += oy; addSubview(v) }
        panelRect.origin.y += oy
        if let c = cancelLabel {
            hintA = c.0; hintB = c.1
            let lb = UILabel()
            lb.text = hintA
            hintLabel = lb
            lb.font = UIFont.systemFont(ofSize: 11 * dp)
            lb.textColor = UIColor(red: 190 / 255, green: 196 / 255, blue: 215 / 255, alpha: 1)
            lb.sizeToFit()
            lb.frame.origin = CGPoint(x: 24 * dp, y: H - 10 * dp - lb.frame.height)
            addSubview(lb)
        }
        let dt = UITapGestureRecognizer(target: self, action: #selector(cancel))
        dt.numberOfTapsRequired = 2
        addGestureRecognizer(dt)
        let st = UITapGestureRecognizer(target: self, action: #selector(go))   // 한 번 탭 = 꽂기, 두 번 탭 = 뒤로
        st.require(toFail: dt)
        addGestureRecognizer(st)
        update(0)
    }
    required init?(coder: NSCoder) { fatalError() }

    private func buildScreen(title: UIImage?) {
        let sw = glassRect.width, sh = glassRect.height
        screenLayer.anchorPoint = .zero
        screenLayer.position = .zero
        screenLayer.bounds = CGRect(x: 0, y: 0, width: sw, height: sh)
        let p0 = CGPoint(x: glassRect.minX, y: glassRect.minY), p1 = CGPoint(x: glassRect.maxX, y: glassRect.minY)
        let p2 = CGPoint(x: glassRect.maxX, y: glassRect.maxY), p3 = CGPoint(x: glassRect.minX, y: glassRect.maxY)
        var pts = [p0, p1, p2, p3]
        if let q = slot.quad {                                  // TV 가 비스듬한 그림: 유리 네 모서리에 원근 맞춤
            pts = (0..<4).map { CGPoint(x: scTx + q[$0 * 2] * scW, y: scTy + q[$0 * 2 + 1] * scH) }
        }
        screenLayer.transform = ArcadeQuad.transform(w: sw, h: sh, pts)
        screenLayer.backgroundColor = UIColor.black.cgColor
        if let t = ArcadeTint.apply(title, sat: 0.68, mul: (0.80, 0.84, 0.78), add: (5, 8, 4)), let cg = t.cgImage {
            let asp = slot.screenAspect > 0 ? slot.screenAspect : t.size.width / max(t.size.height, 1)
            var fw = sw, fh = sw / asp
            if fh > sh { fh = sh; fw = sh * asp }
            let r = CGRect(x: (sw - fw) / 2, y: (sh - fh) / 2, width: fw, height: fh)
            let bl = max(1, sw * 0.0045)
            for (i, off) in [CGPoint.zero, CGPoint(x: bl, y: 0), CGPoint(x: -bl, y: bl * 0.5)].enumerated() {
                let l = CALayer()                               // 형광체 번짐: 살짝 비껴 두 번 더
                l.contents = cg
                l.contentsGravity = .resize
                l.frame = r.offsetBy(dx: off.x, dy: off.y)
                l.opacity = i == 0 ? 1 : Float(70.0 / 255.0)
                screenLayer.addSublayer(l)
            }
        } else {
            screenLayer.backgroundColor = UIColor(red: 30 / 255, green: 60 / 255, blue: 40 / 255, alpha: 1).cgColor
        }
        let over = CALayer()                                    // 주사선·안개·가장자리 어둡게·유리 반사
        over.frame = screenLayer.bounds
        over.contents = ArcadeTint.draw(CGSize(width: sw, height: sh)) { c in
            let step = max(2, sh / 120)
            c.setFillColor(UIColor(white: 0, alpha: 58 / 255).cgColor)
            var yy: CGFloat = 0
            while yy < sh { c.fill(CGRect(x: 0, y: yy, width: sw, height: step * 0.45)); yy += step }
            c.setFillColor(UIColor(red: 18 / 255, green: 34 / 255, blue: 30 / 255, alpha: 26 / 255).cgColor)
            c.fill(CGRect(x: 0, y: 0, width: sw, height: sh))
            let cs = CGColorSpaceCreateDeviceRGB()
            let vc = [UIColor(white: 0, alpha: 0).cgColor, UIColor(white: 0, alpha: 0).cgColor, UIColor(white: 0, alpha: 150 / 255).cgColor] as CFArray
            if let g = CGGradient(colorsSpace: cs, colors: vc, locations: [0, 0.5, 1]) {
                c.saveGState(); c.clip(to: CGRect(x: 0, y: 0, width: sw, height: sh))
                c.drawRadialGradient(g, startCenter: CGPoint(x: sw / 2, y: sh / 2), startRadius: 0,
                                     endCenter: CGPoint(x: sw / 2, y: sh / 2), endRadius: max(sw, sh) * 0.78, options: [.drawsAfterEndLocation])
                c.restoreGState()
            }
            let rc = [UIColor(white: 1, alpha: 46 / 255).cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray
            if let g = CGGradient(colorsSpace: cs, colors: rc, locations: [0, 1]) {
                c.saveGState(); c.clip(to: CGRect(x: 0, y: 0, width: sw, height: sh))
                c.drawLinearGradient(g, start: .zero, end: CGPoint(x: sw * 0.7, y: sh * 0.55), options: [.drawsAfterEndLocation])
                c.restoreGState()
            }
        }?.cgImage
        screenLayer.addSublayer(over)
        screenMask.frame = screenLayer.bounds
        screenLayer.mask = screenMask
        screenLayer.isHidden = true
    }

    static func ease(_ t: CGFloat) -> CGFloat { let x = max(0, min(1, t)); return x * x * (3 - 2 * x) }

    @objc func go() {
        guard !started, !finished else { return }
        started = true
        HIDProbe.add("팩 꽂기 시작")
        if let lb = hintLabel { lb.text = hintB; lb.sizeToFit(); lb.frame.origin.y = bounds.height - 10 * min(bounds.height / 420, bounds.width / 900) - lb.frame.height }
        t0 = CACurrentMediaTime()
        link = CADisplayLink(target: self, selector: #selector(tick))
        link?.add(to: .main, forMode: .common)
    }

    @objc private func tick() {
        let el = CACurrentMediaTime() - t0
        update(el)
        if el >= ArcadeSceneInsertView.DOWN && !clicked {
            clicked = true
            ArcadeSfx.click()                                   // 아이패드 미니 2 는 진동 장치가 없어 소리만
        }
        if el >= ArcadeSceneInsertView.DOWN + ArcadeSceneInsertView.BOUNCE + ArcadeSceneInsertView.SCREEN + ArcadeSceneInsertView.HOLD {
            finish(cancelled: false)
        }
    }

    @objc func cancel() { finish(cancelled: true) }

    private func finish(cancelled: Bool) {
        guard !finished else { return }
        finished = true
        link?.invalidate(); link = nil
        HIDProbe.add(cancelled ? "팩 꽂기 취소" : "팩 꽂기 끝 → 게임 띄우기")
        if cancelled { onCancel?() } else { onDone?() }
    }

    private func update(_ el: Double) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        let ease = ArcadeSceneInsertView.ease
        let DOWN = ArcadeSceneInsertView.DOWN, BOUNCE = ArcadeSceneInsertView.BOUNCE
        let dp = min(bounds.height / 420, bounds.width / 900)
        let slotY = scTy + slot.slotY * scH
        let cartW = slot.slotW * scW * 0.92
        let cartH = cartSize.height * cartW / max(cartSize.width, 1)
        let finalTop = slotY - cartH * slot.sinkFrac
        let gx = scTx + slot.slotCx * scW
        var top: CGFloat = finalTop, cartCx = gx, cartScY: CGFloat = 1, sway: CGFloat = 0
        var shadowA: CGFloat = 0, shX: CGFloat = 0, shY: CGFloat = 0
        var free = false
        var fw = cartW, topRatio: CGFloat = 1
        if el < DOWN {
            let t = CGFloat(el / DOWN)
            let hoverTop = finalTop - cartH * 0.9
            if t < 0.62 {
                // 오른쪽 칸에 세워 둔 팩을 들어(작아지며 포물선으로) 기기 홈 위로 옮긴다
                let s = ease(max(0, (t - 0.03) / 0.59))
                free = true
                fw = panelRect.width + (cartW - panelRect.width) * s
                let fh = fw * cartSize.height / max(cartSize.width, 1)
                cartCx = panelRect.midX + (gx - panelRect.midX) * s
                let cyy = panelRect.midY + ((hoverTop + cartH / 2) - panelRect.midY) * s - sin(.pi * s) * bounds.height * 0.10
                sway = 0.10 * sin(.pi * 2 * s) * (1 - s)
                top = cyy - fh / 2
                cartScY = fh / max(cartH, 0.001)
                topRatio = 1 + (slot.cartTop - 1) * s
            } else {
                let s = (t - 0.62) / 0.38
                top = hoverTop + (finalTop + 10 * dp - hoverTop) * ease(s)
            }
        } else if el < DOWN + BOUNCE {
            let t = CGFloat((el - DOWN) / BOUNCE)
            top = finalTop + 10 * dp - 10 * dp * sin(min(1, t) * .pi / 2)
        }
        // 화면 켜짐: 가운데에서 위아래로 열림
        let sOn = ease(CGFloat((el - DOWN - BOUNCE) / ArcadeSceneInsertView.SCREEN))
        screenLayer.isHidden = sOn <= 0
        if sOn > 0 {
            let sw = glassRect.width, sh = glassRect.height
            let hh = max(2, sh * sOn)
            let rad = slot.radF * scW
            screenMask.path = UIBezierPath(roundedRect: CGRect(x: 0, y: (sh - hh) / 2, width: sw, height: hh), cornerRadius: min(rad, hh / 2)).cgPath
        }
        // 그림자
        shadowLayer.opacity = Float(shadowA)
        if shadowA > 0 {
            let r = cartW * 0.85
            shadowLayer.frame = CGRect(x: shX + cartW * 0.07 - r, y: shY + cartH * 0.06 - r * 0.34, width: r * 2, height: r * 0.68)
        }
        // GBA·GBC 는 내려오는 동안 한 번 돌려 뒷면이 보이게 꽂는다
        var fsx: CGFloat = 1
        if slot.flip, cartBack != nil {
            let fl = max(0, min(1, (min(1, CGFloat(el / DOWN)) - 0.52) / 0.16))
            fsx = cos(.pi * fl)
        }
        // 원색 → 방 톤: 바닥(오른쪽 칸)에서 들어 올려 날아가는 동안 서서히
        let tk = ArcadeSceneInsertView.ease(CGFloat((el / ArcadeSceneInsertView.DOWN - 0.03) / 0.59))
        cartLayer.contents = fsx >= 0 ? (cartRaw ?? cartFront) : (cartBack ?? cartFront)
        cartTintLayer.contents = fsx >= 0 ? cartFront : (cartBack ?? cartFront)
        cartTintLayer.opacity = Float(tk * 0.7)      // 1.0 은 너무 탁하고(v2.12) 0.45 는 안 보였다(v2.13) → 0.7
        let ax = max(0.05, abs(fsx))
        let crTop = top, crH = cartH * cartScY
        var q: [CGPoint]
        var thick: CGFloat = 0
        if free {
            let cyc = crTop + crH / 2
            let topW = fw * topRatio, rot = sway
            let raw = [CGPoint(x: -topW * ax / 2, y: -crH / 2), CGPoint(x: topW * ax / 2, y: -crH / 2),
                       CGPoint(x: fw * ax / 2, y: crH / 2), CGPoint(x: -fw * ax / 2, y: crH / 2)]
            let c0 = cos(rot), s0 = sin(rot)
            q = raw.map { CGPoint(x: cartCx + $0.x * c0 - $0.y * s0, y: cyc + $0.x * s0 + $0.y * c0) }
        } else {
            let inset = cartW * ax * (1 - slot.cartTop) / 2
            let l = cartCx - cartW * ax / 2, r = cartCx + cartW * ax / 2
            q = [CGPoint(x: l + inset, y: crTop), CGPoint(x: r - inset, y: crTop), CGPoint(x: r, y: crTop + crH), CGPoint(x: l, y: crTop + crH)]
        }
        cartLayer.transform = ArcadeQuad.transform(w: cartSize.width, h: cartSize.height, q)
        if thick > 0.5 {
            let p = UIBezierPath()
            p.move(to: q[3]); p.addLine(to: q[2]); p.addLine(to: CGPoint(x: q[2].x, y: q[2].y + thick)); p.addLine(to: CGPoint(x: q[3].x, y: q[3].y + thick)); p.close()
            thickLayer.path = p.cgPath
        } else {
            thickLayer.path = nil
        }
        // 홈 앞 턱(slotY) 아래는 그리지 않아 턱이 팩을 가려 준다(집어 옮기는 동안은 자르지 않음)
        cartBox.frame = CGRect(x: 0, y: 0, width: bounds.width, height: free ? bounds.height : max(0, slotY))
        cartBox.masksToBounds = !free
    }
}

// MARK: 팩 구경 — 그림마다 확대·축소(1~4배), 두 번 탭 = 맞춤↔\u{FE0E}2배, 좌우 90° 회전(게임별 기억)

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
    let hintBar = ArcadeHintBar()
    let playBadge = ArcadeBadge()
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
        close.setTitle("◀\u{FE0E} 돌아가기", for: .normal)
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
        playBadge.dark = true
        playBadge.font = UIFont.systemFont(ofSize: 24, weight: .black)
        playBadge.frame = CGRect(x: 22, y: 9, width: 38, height: 38)
        playButton.addSubview(playBadge)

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
        hintBar.frame = CGRect(x: 18, y: h - ArcadeLayout.hintHeight - 4, width: w - 36, height: ArcadeLayout.hintHeight)
        view.addSubview(hintBar)
        updateHint()
        updatePage()
    }

    func updateHint() {
        let p = ArcadePad.shared
        if p.connected {
            // 첫 화면과 같게: 시작 알약 안 검은 원 「A」, 안내 줄은 흰 단추 표시(12/8 대표 「팩 구경하는 화면에서는 또 시작의 A가 그냥 글씨만 있어」)
            ArcadeBadge.setPlay(playButton, p.name("a"))
            playBadge.isHidden = true
            hint.isHidden = true
            hintBar.isHidden = false
            hintBar.set(left: (p.name("b"), "돌아가기"), right: [("◀\u{FE0E}▶\u{FE0E}", "넘기기"), ("R↕\u{FE0E}", "확대·축소"), ("R↔\u{FE0E}", "돌리기"), (p.name("a"), "시작")])
        } else {
            playBadge.isHidden = true
            hint.isHidden = false
            hintBar.isHidden = true
            ArcadeBadge.setPlay(playButton, nil)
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
    static var savePending = false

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
            else if !savePending {   // 1초 안에 또 온 줄도 잃지 않게 조금 뒤 한 번 더 저장
                savePending = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { savePending = false; save() }
            }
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

    var padID: UUID?   // 블레이드 패드(8655 신호를 보내는 기기)
    var chars: [String: (CBPeripheral, CBCharacteristic)] = [:]   // 쓰기 되는 항목(진동 시험용)
    // 진동 시험(12/9): 패드의 쓰기 칸 FF12·FF11 에 짧은 값을 보내 보고 1초 뒤 0 으로 끈다. 어느 번호에서 떨렸는지 대표님이 알려 주시면 그걸로 진동을 단다.
    static let vibeTries: [(String, [UInt8])] = [("FF12", [0x01]), ("FF12", [0xFF]), ("FF12", [0x01, 0xFF]), ("FF12", [0xFF, 0xFF]), ("FF12", [0x00, 0xFF, 0xFF, 0x00]),
                                                 ("FF12", [0x0F, 0x00, 0x00, 0x3F, 0x3F, 0xFF, 0x00, 0x00]), ("FF11", [0x01]), ("FF11", [0xFF, 0xFF]), ("FF11", [0x00, 0xFF, 0xFF, 0x00])]
    func vibe(_ i: Int) {
        let (u, v) = BLEProbe.vibeTries[i]
        guard let pc = chars[u] else { HIDProbe.add("진동 시험 \(i + 1): \(u) 칸 없음"); return }
        let (p, ch) = pc
        let t: CBCharacteristicWriteType = ch.properties.contains(.writeWithoutResponse) ? .withoutResponse : .withResponse
        p.writeValue(Data(v), for: ch, type: t)
        HIDProbe.add("진동 시험 \(i + 1)/\(BLEProbe.vibeTries.count): \(u) ← " + v.map { String(format: "%02X", $0) }.joined(separator: " "))
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { p.writeValue(Data(repeating: 0, count: v.count), for: ch, type: t) }
    }
    func centralManager(_ c: CBCentralManager, didConnect p: CBPeripheral) {
        HIDProbe.add("BLE 연결됨 「\(p.name ?? "-")」 → 칸 찾기")
        p.discoverServices(nil)
    }
    func centralManager(_ c: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) {
        HIDProbe.add("BLE 끊김 「\(p.name ?? "-")」 → 다시 붙기")
        if p.identifier == padID, BLEPad.shared.linked { BLEPad.shared.linked = false; ArcadePad.shared.onChange?() }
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
            if ch.properties.contains(.write) || ch.properties.contains(.writeWithoutResponse) { props.append("쓰기"); chars[ch.uuid.uuidString] = (p, ch) }
            HIDProbe.add("  칸 \(sv.uuid.uuidString) / 항목 \(ch.uuid.uuidString) [\(props.joined(separator: ","))]")
            if ch.properties.contains(.read) { p.readValue(for: ch) }
            if ch.properties.contains(.notify) || ch.properties.contains(.indicate) { p.setNotifyValue(true, for: ch) }
        }
        if sv.uuid.uuidString == "8650", let ch = (sv.characteristics ?? []).first(where: { $0.uuid.uuidString == "8655" }) {
            cleanTry = 0
            _ = ch   // 12/9 23:44 실측: 이 패드(펌웨어 01.10)는 c:40 명령에 답하지 않음(865F 로 배터리 24 01 07 … 만 옴) → 보내지 않는다
        }
    }

    // v2.25(12/9): 리드조이 앱 분석 자료(Yure5 PROTOCOL.md) — 8655 에 {c:40,s:1} 을 쓰면 섞이지 않은 상태 꾸러미(A5 13 20 …)가 온다고 함. 확인 안 된 자료라 무엇이 오든 기록한다.
    static let cleanCmd: [UInt8] = [0xA5, 0x0B, 0xCC, 0x82, 0xA1, 0x63, 0x28, 0xA1, 0x73, 0x01, 0x3F]
    var cleanTry = 0, vendorLogged = 0
    func sendClean(_ p: CBPeripheral, _ ch: CBCharacteristic) {
        guard p.state == .connected else { return }
        if Date().timeIntervalSince(BLEPad.shared.cleanLast) < 2 { return }
        cleanTry += 1
        let t: CBCharacteristicWriteType = ch.properties.contains(.write) ? .withResponse : .withoutResponse
        p.writeValue(Data(BLEProbe.cleanCmd), for: ch, type: t)
        HIDProbe.add("깨끗한 신호 켜기 명령 보냄 \(cleanTry)번째 (8655, \(t == .withResponse ? "응답 받기" : "응답 없이"))")
        if cleanTry < 4 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
                guard let s = self else { return }
                if Date().timeIntervalSince(BLEPad.shared.cleanLast) < 2 { return }
                if s.cleanTry >= 3 { HIDProbe.add("깨끗한 신호 안 옴(명령 \(s.cleanTry)번) → 예전 풀이로") }
                s.sendClean(p, ch)
            }
        }
    }

    func peripheral(_ p: CBPeripheral, didWriteValueFor ch: CBCharacteristic, error: Error?) {
        HIDProbe.add("쓰기 응답 \(ch.uuid.uuidString): " + (error.map { "오류 \($0.localizedDescription)" } ?? "받음"))
    }

    func peripheral(_ p: CBPeripheral, didUpdateValueFor ch: CBCharacteristic, error: Error?) {
        let cu = ch.uuid.uuidString
        if cu == "8655" || cu == "865F", let v = ch.value {
            if !BLEPad.shared.linked { BLEPad.shared.linked = true; padID = p.identifier; ArcadePad.shared.onChange?() }
            let used = BLEPad.shared.feedFrame(v)
            if (cu == "865F" || v.count != 20 || used) && vendorLogged < 60 {
                vendorLogged += 1
                HIDProbe.add("받음 \(cu) \(v.count)바이트\(used ? " (깨끗한 꾸러미)" : ""): " + v.prefix(24).map { String(format: "%02X", $0) }.joined(separator: " "))
            }
            if cu == "8655" && !used { BLEPad.shared.feed(v) }
        }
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
    static let tableHex = "00309c7de0843817974c9a87a50066ceb2d9e8e27f728cbac553009e4270f9e414e89c56ad6af100d2f6beb5df38d6c1ce638c6900d6373cc42b67440f725f543500eeeb6b936a681ad9a15329b5018b0c55975b2227da874dfa9101feac05ff8a2a8578dad3675b02113c2a1c62b077502bc6d21b0216fb87aa79010b99f9cb4ea502a385ae8743b58b7bbbbb4de602c5d439bff69b2e7b26d7bb1c02d09db826d9545a3805aee88803b6efeae9ece4dadc275bdc2b040f0788ec95bc86c89a7bb377042f3990571b905d31355b977604653da277cb27df98eb2199b804acfeb4dcfeb7f434b353776904d006ce28fdeb97665bea975c04eecbb329fc130881376a5c0904f8e053020ca3dc27bd48364d055bfa751a1dc6bb298f3cb582057d130534aca433b057d1972905c9aed0517ae251cb954bbd9305dbae022924a41cd5b979083606019d787d7da966e4e6b9f6790614625bfb183006fb0880da30061d2eb0da3b3362500043647b064032c82b1f22c897aeda7b7a0641d8b76ab579da98480dbef806eb15fec5a7dfb643b3198adb071a761e388b2b3d06f8ca969a0724da9c988a2916a34fe09dd707457d425f32d50b6e369bd5c80755883d5937b775c98c61a7650770abcba739f91e00bd893b20080ad4d0324ae4fdfa57b86d88082aa2800baa350f57088a7bdf08306e603a984625c116dabb360830f1ece4da5ca75bdc2bf1c108470b830a69a956a902bc2006088276e6cab722b6cec1d37e870930f7ece87046287ad49b987e099c2740a8b257497ace11b80d09b7f0a3ce9abc1a780d80906909cb8347e838125889dab869e90a1b4c2e42a888834db128a19f0a255eda3265257c870a8989180a2944ece52911b48ef88dd5490a354d1a6202984a063b4b9d020a413cedd744045a090fe967580a460e78992acc839c9692b8780a7056e6c8d59dc412b1846b460ae17077c7c7161c7ab9a588fe0b15a07b5240900797652de82b0b17d636dc7c259c0e31283a2c0b209bd389112cdfd779a6e35c0b34c20320dad1ea3a06fa58100b3c8c3ef997dcab76aa0bc9700b6393a5ffcd23af074147e6f70baf4d9a396d5dacd9969a4e180bcf9a7c30468d3a6a74e1a8d70bfbcbdb04fa37133e481d830d0c0b7930f599be9da293be28a20c143449d4182e9fb308cf52340c3dd76132f58c4717d52b9c9f0c4854b0e72be6f53cacfac4660c580a79fed22c9a10072cf4880ccce7b02b3ef5eb48b162a43b0cde482d88e54e4922d6d93af80ce7bde23a9c9db30c967b90910cf9ec5605f7bb36df0359b7790d4ed24726003a4b78adf2140b0d688948404e6bd5c59ece7ac10d839dd2458f9c2974b6ba9bbc0d9cca49eb4935f1961690d0730dc06bab1ad57d067cffc434bb0e182d9428a30fcd92d108a1f80e4f6434d2934fce4480d2828b0e7b34c91623e0b76b5660b0850f03cac92d54e7094e64212ec40f68266a7ec63f7cd11aa9a7210f84df6e0d03aafb17a55a39bf0f8ac6ae5e672430c38a866fc80f8b5d4888685d716fc810777310122c45c2e91eeaa2187df0a210775a5d16917866e0d1291c5810d8bff624918d58a3f69b5589114336ae70aac421ac5b4aaab4114cea24dcc40b55d0797f5cab11a374b80626e5f960bafbe1f411c4359210166e6ce03778ca8111c475ae3a47b53e48db5e0da111c80ed2613cbf462c66935dbb11cf05cec7a9ad99b87918583611e2058623cbec953c06c89a7b11fbaf4df0a0f9290c787b3e0912a4cf32a11eb8bad0086b90ac12c428a51e3c28506a9dd3fa4d12ce2bfbeb6fbf227c6d2886b012f466de381eea7efb7f8ea0bd12fad23804c071cc2577051ac71318bb635b7aabc60b1f7e75da13bed96027b9e92858198e30f813f443998d46597bdeb884be8b14131781ef9ad47266d76d944e14b63eeac534e9dd9f4409e86d1576c51e6ba6f94ee50b5ea16115bc605b08dc5506a574f5f9d815c6203bd6f0612ca951ba889016291676bbc68bac1cc9a58b95162d9d52fae86af884944cbbf016468dbabbf11cddbb07cc6af4164eb488217b76996a0798c5fa1678f5224641cd3da1a7fbb8ef16be6351ba0aacb694dca9349b16c5a67ebd8a9cd6e6f699aac716d5cfddffd9cbdc8eaabe1a4916dec5e6fdd2f0c7add467894e173463d15dff0a013b0eda24b81747b8c92695d7740fe25d08e417665c729408451387ccde29c517a77e540cb8a7b674942994a617b058f78a50d116a8a3a6d43c17e5df2efed4f7699e1a2825e317fe25160e0823af08d0998fed181f1656b9e406ba60b956785418a71744cceb09348eecb1a21618b058f186baec1589ab362d7f19027e94dec9ad97e0c1c8ade219104101179da9d8731658da99191dd51a2111d5c5d878363c99197b88fd32256b693e6e785154199c8f22774d56fe9189fb9f9c19c38131c8f4f988e87234bbef19fc009b18e0f688a769f3d8891a05b71c0ad367b8a4d7e54fdb1a0907480b774f41907b6c84c41a1ed7b4fb0be6464627688adf1a377f66584db7fc7ce9d956bc1a720e5216958d153c44257def1a8bfacc57d2b8ac4e8d67588a1a8ffc9ae20a7b1a7c8173799a1a97d59af87c9a27abd385edaf1a9cf67e521eaa07b1d69359a41aa6ba4567ab3950cb6fc9ca001ad524c1ae050b81df97d000fa1adc80bb983818f658bd599ccb1b0b531fdb1917f8a9949b4b551b29b57263cb9a4579370b66091b5b35d259da180cca787a7dae1b98ddf21b18feb8a3d1ac06471be3b9f367d7a5897a730c8cd51be8dbf387e64b0c3bce7f7ffa1cbeb31d22d5044b7e43eba3fa1cd15c5d83786660d1291c58331cf5d9db39330a685d480ff26d1cf6988116e50b79d0a25a983c1d4d2d1421c9fc0aa4761761aa1d797c3ac942ea0834a47769a61d8597c18a0de670b998e0a7c61e65f899aa64226ecca5843d7f1e6a1cbdbac81b1f09fbd3f89f1e8df72c868241c8e4d18ecb571eb01d12a2b3d35c1c631977ff1ee6e9783bbf2539c4c57a85781eeef097a93ca945aa7e25e8781eef2d8a76162f4f7792b080901f264ea830362b3f4f17ab34431f86442c833b11d4f8f58008221fd495be8d8f070b84c881cfc01fe883c7ea2754633bf270b77a202be2a083ce1c316a6120f4512058259621cb110af910e7cbff205d4ef23d48feafa2097c866420bab68ef6f6d26a48e8ffb78f215dce32ae1ecc179aefbb4b7c2183cc8e25abb6fe32fb795bb121ffd6b6b4192416e59ced9cff2203a9b7dcb917281889fa2cb622264f1d8f2a25482f2828c78a22c9ac4616a9af58791943b881240535520e33e6dbda560c9de22417f36dd8dd5a2157bf9ab7872449fb47db4ffb2a7b8c86168624ad572198c53af5ac20915de3255de4219b3c3c2391575a6ad1261e7dc28948f20d5d78a687e026239b532bc685ada68984757c2638493f143876ef8956a84c77263b0b7b5871d276d7c6aabb9626ca6d0458bb973f92b337b47526f770636af714c357aabc1601279988bd11195dde1fe9bad17b27cd9f1ea7ecb508b9ff5e665827e0730d6b971864a8dc88a24727fde09b5b46865da90086a36128293e64e0140d2067ba6ccec129459b9f962655c8dced78b6772945b6ceb7eadc8991ac5fd7792958b686130c1b8515390f19be2986821373f9f1c5bb4eaa05db29b864611fe5cd6c14a86cff1029d97e8a2c3ccd19c582708c7a2a0ca404d8b219cb59d38bb9ab2a0ecccee69f729d7bbfd97b9b2a1dd4b95cf51505e6eb398e772ad4d646dbf77af90da8166ee22adc79b096a2e967b8fb96c5a12b668f3d760904d0f90f7d7e652b8a3ae55f054e0762aa1742972bb99bdf37f2f97d1af86786e22bc42cc5d80620d9e4232f085a2bef1f15d334cfb8d8f37ece6a2c094cee42881e865a7e4f97f22c0c1c62e7b54389a82e82f0b02c33c02b494a80d886a059e4232c48b448405d095432e88996472c4ac99f8879f87180d50eeca22c66f56e2d1aa93e0939c8659b2c7e384708d01b11779a1306882cbf0c1e990b329b28fb60424a2d628cbe62ed6784a0c028cb5f2dc6ebeba0aac644a892040c262dea714513a6f75945dc898d852df1f6a623dcbe37b70c8cbb872e33b083a48923225cea59bdb52e47f27ff70bef8aafe886c4652ebd613411f2908c36386c8fa92ebec9df29459e59bee0fdbc0d2ecc0a544f5b292894b890f34d2ecf0af9716f7a4606c7ecb5202f2eb1b545c991e4a66afa61c82f98a87feaf91c1a5cf6b572442febf62645792d6bba3fc9bac22ff3b9d0fe3953f8fc1aa7abd3304f956ac96ddb2e5cc1849a1a30c76ee26ad7b83cb6456d345e31027f4514b9fbcc45f8c5b8a431fd50afac50f922ef55755b7c32726260374a0586b69a970f7a32e0eea25099cb422c3961491232ec412458a8b257c97ace11b832ecac852ec74b654902c627fd335574696bb51dee029f9b18f633d5154a0a1a429cd9f53bb04f33d5738d385a192946456d919a34337b43ea4e4bf3a77e588c78346c244158a8b257c97ace11b83482ea81bba7c7c4a9522a055d3526a36137695e1a3237e79eda35538210a763e9c593817fc4573558bac57dc8edbf0d7a7be2b8360caa0413bb60dee80326bca5361576ded78c622c2786980f9636350908285125b885b69d4b08366b138563e9c513817fc457cb3675045c16f88356a3576a2692371c974134b08d46a37bdeb8843771d35f7c42276a0a6848a2173799d811764ba8c13729e2fda537a4bec439be1b56136fa08f8537f41abcff912b99f768a2ef9138040a39b07c0e6e9996e9161f3809d99b473208fcbc7c690a2f381bcd5a56500c0b8799e9188d3846fccde3e6ad9c2c4a89824b385ce6fa2cfbbba65d476629183866868e47da096bdd3960a881386ebbb70c46fcc88ad95b3bf6392d7a956c3113fb3a96658bf9396a12589dd57a394aa3b2978e39951ca219c958b5297b89bbbd39a320e328a9e18de1465b9a9739cce2fb180dde3c3b561f265939d3dfeefeb48d6cabe74f1b3639ffbbf79ac120bc7cda5da7973a0ad606252c3324ba4b785ce23a171b93f0f1fdba55bc0a92f83a1f098f6d16e4358b6ac871253a66fbc7dd3e3d352da43e64173a7801110a4d239b52344ca8a83ae93a25d137d50bb1187e821f3aec20233988693f684aaa08fe3af0e5e6abc733b56b5a6042573afd001b9e098bc345969889d83b3550f348cedb5a5cae9b49783b566c65bb35db57ba33097ccd3b58ba2c250edfaa09777ceaa23b5bc1e47c7e073271309078c43bbba1543703eb2a1b790877183bbea1f959173c488d886439eb3bed15cadae2199f5798300e9a3c0153951dae34ff1693847cbd3c165b8f2c6a2223dd79e38aea3c19e967b51f27cab9b9828f1c3c2bd83702dddcdb1e71a2f9963c98ebab2715db304bf075172c3ca0158a1737889c96a426ef513cd75cf2284a3af5fe3f7b77713d0890ffb60c8e0a48255a17733d2e49ffc82cebfea002975c253d3bc1a1c8552a876f65863e583d5ad15c191f78409a4f9816753d67a576bcca38ad7998c6eb073d9b318ceb7665baa88a18bddf3db50191a8b6088aa53b26bb6b3dce7fe6f7e8bf944cb1b0593a3e56310c2875a01c3fa5296ad83eaaecd6f5193b96abbb3b5de23ed456f63f1baa281ae67797623ef7a401cbc5a76649567928b03f3efd50fecb9c355c284325353f5da556bae8b3bbbd8877d8c63f628c953d2ef8cb24d869ecb13fa9be2a81e7e448c97a90e74f4093c7380abf5d1c29b2cb5419409794c00c0529dc90b8affd03409ab5f2f70d41a7f0aaa8b4b5413424240ec2d2820eeef2920c414f4a743d1d1e8b2199caa98941893910ee36a10a2a5b48d488429b38c70abf5d1c29b2cb541942bd17c4e9edf876999ec95a64443cb2080462cd1b83a87b84464469725f86044306ec5a8c56984471c5de0aa7303d06992c1a5d44e49724eacaad71e8ef0239d844e55920c51b25d1b7558bb11844ee43598357f65cc57c94b8f6451ed490282b9b399a37ce2c864536892f1e32d74555500d7a614573ef6d990107dee44877da1945f3a1399824d0702057619aea4667bd20ca2df9912e858b01df46a7a0fbf74f50b95b530dfa3846d3185714a92acd56ef943a784706d3358ff3c851fa464ddb1d472c8c7eff2cd9b590c858989a4743050e41173a958062b15e394757ad740cf29c2cfc372ec3d5477210d3be54d129645c5bb396478843a7b8dda69b98bec8d1eb47b37a8c418f45f4568e0c879847bf5871d5d77b8147b654b60c47c381f1a88a2615b5992a0eb047e5c431c247470c1b3990810547fb13c55bb94258bda958023e480bd3f55c1abea4bb39b9b38a4815c44c19dd4f67c84086c9a4481e0d7ac18f7562badd872c914826b28f4927da18895ca6aa634848539f3dec72475aaa3a4963485c95ea09cb05fd4d72670bae486e7a0c7e8e8056eda91d34914896b3dd8f0607ea7f7adac488489c71c529c3f94887e73ba53d48dbbeaa999f32d927cb31f07a48e865c6ba24161d1749c6602048fee01be16f1b98472d2b54b04907a720d11eeb908a97bfca0d495e7d307980ea3e48145c2793497693e5ee9d8ecd554214a9a249a0b5b2150a30197586b4c2b449bc8144a9d9db22e8b58cf2384a107bc343786110a96d9a972a4a296536cc67b60e001a8a9b0c4a5160db56884bc665358df0974a757268220b3d1d9e0b2199ca4ac3fa4c80cf3a09592f1cb1584ad016d6a906749a2c71381ebd4ad6f7f188228bcbc98a7cdfad4af6b9b36df554f8ecf8e898e34b425e1c0321754d779aa17bcd4b597cba95faccae9dfad4c2d04baa8fbd2eebaa394f6cd6a87b4bceb34f1f5b45eda127e588944bcf44f185db5bd7ddae6e1c784bd8ec255a1beaab871a9cce124be31420c3600739c927b0caa94be318a163f74f50395b530dfa4bf25676c8a80dda6ef0b7d7a14c03ef2a3c4982ecdc47c5d91e4c48c2307068b85f5984dcceb34c6b2ca687cab765e626610e774cb47fc52ad6fdbb870377d05c4cde70f7a93e89b9c8659b48be4d75abdb0b412e112cd97a6a1f4da3d08f305ca558f04b876d954e45b003b11bf4e53b0a8895c24e467c0db9583b3688caf379714e9c712cd109eb3383e43cad274ecb0d8c928c5a32a41f8b8d494f6cbfe58e2e010994996859984f860d0ccf8b95943b3a9c3a424fd70250b7da9914e87964b3194ff22a310a7010fed14480d9cf51a52f7a5e521242c63e8c358051bb2957132a1afdfd5ff5c4e652b4665e7786f3bfbe7ca9091e52cb2b0b5c61c906ebd9a6271352f9f8a7d5fba50e86abc850df53a5b3cf22d9e8e2ff728cbac553d02fba8bf1b8f829ffec84905433efedf72bd6cf952be86e5b54796d8495dc7710baa6f7564e54af157ed7c7cda9b1e256abbb54dc8749d67a1d5103d52b81a754e879438e5fe818d5cba7f9d455191a6daec1170ae4294428845535efaa5401d07d3a9866e24955642dd488c3f90e948435409e5628f5622accb61ffe8e85bbdf564387c91885cf69bb23bcdff85669800bfb0cb966d5b4f6efec56b5f5ee1ecb8caf9d7bbd471256bd2f0daf4f278014cf0b3b3156c89fde46ed3a77da8d2cdf54570761b4275a682935b243fa6e577ae0135c1f33a75eb066b41f580f9afce20a7b1a7c8173799a5838c82f79e02228de0f2f9521585ced6a78a70c4e5a57b647e658bba48415d3f99c81c64b5b8158d5932560cf15d1a4b07be92a58eda93774e17a299eb28f675459385d0841930a14d1b610570959773fa5f9f5408eed6e8579eb59863248206d0a10491d7c2ad959fd338f96ed2ac278512b5b2b5a0d7d702c1263c97a283875e95a353ea4f5408e6d6e8579eb915a3b7c8d861b3cfb2633d868c45aba22c0555a47f949d8beeb0c5adb004b0e09fb2a199b059c6a5b4c99c0e8526150a9c789aab95b6cbcadced6100ed773199b725d1e68dfc62af052ff989e88cf5d4a6a6485483e9c69c98c9b0a5dbce3b179231fd8ec5daa3a645dfcbccacfc969707a78aadf715e3d114d7db009319456721cd25eab5add8b43c6a778c8e8595b5eafbc8a0c1e62edb984a0c0285edd117c748939bf2534b976915f3628257f3e1a72070c07fd805fcd8e12eec3c1311eb5aa29b0601165b6a404b588d7854ffddf60192719e22b078ec09bdfaa8b604e7ed43ee997d8e274f54c8860f6fc4d1b0faa1e89552b37a4614b1ce224b8282047c98a88806156607304d8e8d754288b2037616f377c001b6dd90c7c79728261ac2063696cf4284aa7c092ff61cd0bfbfd8092289bb48acda361e583e9c509f00965c2417f99625e63b7bff6d7e285c60be80c6275105360092af7336c3945b662b22f8d7c122845b238f02a8464b60708c4a2fce4f2696c645a64bbaa8450dc40af10f6e65e7b64d91aed0cebe6fb950cb5bcc664fadc9d378c46edbaf7da8d2c6509e174dbfd2b178f3b2fa5b5653f2464f7a42f9898efe242ff6602f36f98fd26ec282d8b7a98666b86120bd90a4ceb06ba8bdf66d45c321b7d13ffab7e880b9966d58fa28dece7cf6fec8c6b9966d88b3bf7cf86fde885b32771670a3f5605d315bbe2c6766585670b10df6c35a0faa7db1c561c672f7db01a8915085e7c34c4926742118d9a8089ee4341b11eb56763eaa4dad2e9b861457c296e67ec08dd3753cad569adcf940c6807b087b58bfb3bbb4de68cb7680ddb731652091759570ce2ac685fd77417b7eaf79dcbbd968b68c55f8e4a130f4acfc92b532c69024b5321ef8a4f18bb96395d690412d80bb546f12c491bedeb69131277bdc694d23cd60289fc6942d5deea0f1c19d778293f4d6959190b387b4f8dceb29adb896989ab9b19402ca58b0dd482e169b777b117b61e4c78cdf8a4c969c2defcd49dfd0ca82617cb3869d4bc2d16887fb086d21070a869d85adc583535fccaf5f4cd6a69fd6149216aac3d833069cfb96a055cdd793826216920db95366a19c2b01171e3296fecb46bb26a1dcc3558aba6dfe1ba59a1916a24084fc7a808d88b5ada58186a7de5a68d790868a8af59bf966a8a4327aaff430accc1fb0eea6b6461c963755e553b7efa2d0a6be2a60a002d1e48061a00096e6c45c379e789fe35d7bae904866c9d13ff19bda7b769187295096cfc3dc054166208b15e40cad56d4ba1b935234a478b1cc36d456d5b7fa6d99abec78906a9d6796dcb5b0f2ba584baf88a9083106e3e6b4b7bbebe318bf0c4584b6e3ec0abfb62382617feaa852c6e54e5f6220d4019738f536e736e816cb6d9590a53639668a7ba6f199ecc36ea07deb19e96678f6f530f425b52078ccb4ba986b17069edeab805361d4b0899b87a70c90ffd4e321a5b892f41237a7105b54e6a2b2dca5ac3d85297710ea5d6aa0a219b8940597e2f71c8ccb522c10eb77eb9d378fc72e552f8ac8517086658363b3272e7732f085ab544b43d8dab3672fb08cfca26abcde9a5818a4973d281c4c6dbca64f367a4aa86744c84bce6ac611fcde5551d5875799b5f773163b95bbb64a14b75f46f4a6e514aa9ba04487d2a75fbf827c71d427dbaaefb8dde76d28171f7a7b58173a448973d77642b8b285e96c9ec9e4490f87765860e823ca086eee659ce6e77730ad4818c194a02985cab2f77bc20bbb6bc190e4fba10e5e978353a6c91750c3353b3981caa785a358e5dc4b031bfa7308c32787ec95f69840662ffa3fad77678be621bddecaf15b82a179a007923d68605fd5b177aed4e8df1798658b1f7c5f233869aa8b25b7986743807ac0e8e9b582886a579dbb20f48623cafa46d53a38979e53043f966da0b77587b3f9879e5f771d73f1a3787959a683a79f426aa293955ee203c971ed37a09a481ebb39ad478939a08817a9590132301a91571396a86767ade4471d4f8ea439bb98ca5057afcb17506e5eb6857c19eb6d47b02808bc7098629d6799458d17b72e576ab9aa3cbc79993aeb27b7c6fad3d26c84a95a2ac97767b9ff1e5889badca876216d5b97c554dbc0f011fffd797a95eb17d0c6fca3e1921ac38a73ddb757d456b8b46cbdb010bad73438a7dfc497f043e0bec9370c699467e4ff8d9eb66d59b6b4b3aa0407e58d00f2f97556f0b5c3466bb7e8ac968058b0079b1548f1aa87ebf6f8a7b6e1a2977b333bc2c7f37ae10de76aa3a649b4eb9a37feb2a44eb55c818d187d8101881377037b3ebc8c65c8d2e17bb815257d41ae6b6c9a6ed155c788278d410bf46ace6935dbb6998831669b84913385d500d6cf9e483acce08d726bf2ab38cd14519844af819e776c77d8c57482b5f8462a1d46934db4c8959d42ffa84acf3ef67eed7cf99c1cd6f7a84dced64d3e55a60137efc9ece85da647404a72b1c9a9efef9fc860723176007394927b0caa98d86331e6c4b0b50e8949ad8347d867cb75c7b165ba1e407c9dac487a38768b56a2162fcdb5dabba880341a456b690ba5a46cbde7b88231b3fea191a993be94825ec883d5b33362d882585ba2695cf885a5073d73a99657a3728ac2a886e896f3d415478e7c998ac7588b19365ebb8f72eba3a7cd9da89151d929106da362f2607d2f089420f7d8e80566da91d3491a98958c367e5866fb1cfa0ed0c1d89e46f2d85d837ec4401a36cac8a10b5cee8ce2228a56a0a83878a3ab047e661f55a9de0a154988a4191bcb8a8816fd88aa381248a501d588dc68b833a84c7027f8a619499ac130afcf9d1cabf968a8aab1b9f69c1e0293a7933308ab2330f95288c599362d854518aefd4503dec9956c826c84b1a8b1b2d0a79496c4eb2f4479ba18b48e220341d06926c534291c08b725479db1bc93884b74ee1a38bcc0389d8eb3468c8caec99e18beae69e0b130ad8c05895381d8bf6e7791f2ed82e90bcb6c1788bfe8b235a678e10a77ea3a7df8c074b9b7a296dd09afed4a6718c2845fee689ebe834b9786b128cde31d5da78c52bcd9424eedf8ce41ffed6199cc299a28b4ab38e2c0fc28568248eba8db438c98e35c3e77c250ab96770b5e3208e4725561beaa5dd5af7abdbf98e8b8fe298dbb73a8d3a8d385c8ea7bf658b496a6af991d089d08ebcc3f95a264ce1cd7aa9c51e8ed8f2282c4c424f22fdb6f8f88f1228650a27fccf1d9608ed308f2cb1cc439a2fd97cbfc959dc8fc230c35290f0287947bd4a4a90291d98f9f32a9c7674cd977c9103a357da2abac963e0544ca59154322ffe51c400d9cfbb2a79918ba20b7e108e358c749cfaf991a9952a5c28a30f4d92d108a19301c7e909d0044c58d041640d9310baac739f3dfbaa80a7b4b8940385c617443709b8a1d1cc6c94b48411545b75d18aa41edb7994e3593bd75d248dd264f3379a95094af432ff95febee7769f4995125315caa75aec53a5298b7d95e90672a3fa15343a28eb7ade96057e0a2f6f0a1800e407a78b9613a3a12978df4c464c131f279624a043fa1ebb1a9a77396c7d96889f5e855543b89d8a4748b59695b39d8d9a661ed9929cb99996ed0307a31418d493a78aa3e496f3639169f5ebb877aeba3a7c97e9cdda0246cccb4831e0d7ca97f18491f2c45ac0ddabf8ee3c98486337571e3ae30befa023aa98738c15ea271eb861ea0efb7198f1c3399933e0096049a6261d997fd3751a25dc2d489c6b079499c99440afac494673b6c0bbf899ca53d5e10e54e9579537a95c99cad0333a1f59da988cca787a99eadb2f5a0a1833c54a8f7b969a308a99fa862a7ede92729e2e9a3b0dfad04f2726a8bd9939239a6c9fd54c6e24048df92bea579adb95aa74e0f1a0abe37211cc9afb97a4e8d88bd479bbff069b9b4b7cfa771bd8bc28198680529b5a4cf54ecf1e8fad4f7ad2cc9b7a0c5e777472cb0c864924a79b94dd68073b1e2b805f1e053b9bf0c1216d067971d0677860f59c456ae46adfdd3771615c63e19c8fc1e16e3d68925e35f15ca69c96466e20032b07f993548a6e9cfd4f9dfaef871b8a77d9dd299e0aec960bd84f637e1c95a77f9efc453ef214dcd188ca68bdc89f3b4aa9cd11ae7c2ebcbb7e289f56559e773703ebaa1b7908779f5e0cd53e8d5317fcf52dc649a057b0c7e85037654ff859a229a0594e68296b1e227f97ee8558a10e29174a1d387bcf0dceb29aa1b73c6a89a7e8965f5a796494a3a336c600ab469fe94160293aa3c22ffa6d12c406b41e9e4212a3e93b17fd6f313668b7da291fa41d1636df78358ef0523448b7a542f4294a0d9371effac606c7a6332e421fe4f36560baaa75b1a65471ac1f9a498424ed67773da65f351221c3b112cd748a6f90a6a7fef4ed8c321828a55479d5a6e93f255af732b08addb97c1ea71872e82aa30de5750e9f3cbfa71da24b7f003e280d7c8b789fa768bde0011cec9ffcfe87b271a7c45f0e8575a665e076247919a7de685f0669585b405b9ba338a824dff50afb8d75feb87a5610a8289298f855202c9956a6877ca8399e7a5e6a611abd3d494277a866916d67d86de0c54b45ba17a89981b119952c33b2889c938ca8b09616bfc572e7ffd292685aa8b3a4c4e506bed8ab5af6ce97a9012ac40857b75adc39f0c866a902d55e2977255a9a7544a8aea98d045106b83bedd2e6274685a998182108a89e3a9a5d452f97a9c5888f6f587765a08dcc7946a9e9299871686f8239d8bbb688a9e9981739f7398b76d97f481aaa0304d1a9ad993879185836a7aa08a7e0080dc81e5810bb7b9faa17d2b8033a4837ead9d87516aa3718e109df8d5b282bbe2b48aa68ab4b0f693147fd3fe646c2aae678790e2f3b9503f8e6e0d1ab1d11fc264d279f37414b4754ab575e5a866f65bcc67292cadbab5efd823902e6c8784e898506abbc1a3c1debc2439a0f78d974abd977ccf4ae9b1f501cd1bbfdabe5798398790665a4f5addaf2abeabf36d1d09aeccb896a52eaabf293bff021db0c85a95c90b8ac012a713923a2775c7694b51dac01a0c353485fb79c667b772fac2e486f8d3d392322f75c7694ac6b137f55cfc7a55c86a1d22aac7637111480bacc298a522873ac766d2aad38053e9a4592212bacaa5a9d89d7975bd2e0aa4e6cacb3f2a8bd183f1ce5fe7b9661ace414e0fa4f28c797a0ac7b3bad084b1b0052020b382b7957c0ad15f49839e7948196c6779c47ad6de7f992cb26da867c768210ad82f9238f176c08976cb6b97eada642e35c5489eae257ba7e78addb51fd3cd7bfaa976c322554ade954f94eb817e47a770ea23baee69e8c2f6746eaa77f4da32faf2bfc5a3716197b878f64f868af76a845dac699de7b0eba8aa0af8d18d745994c3b36bb4c1c1eafb33791b2e99fbb7c912c3b36b06a27c0050b815f97d000fa18b10a9696d2886042f012e0a46cb12bb807b594273567a989c3c5b14a0b43004f8b09dad8b63fe8b15f5f357d13ff2b7e880b990cb1d8b95009db0851cae9b78965b1eea95868cc9c66caabb6e629b25328bf0f90e0ade805e8a40eb2be8b638a4b19f989dbb939e0b2c3d11d9fbccbe43eaada84bdb318f4a9ad9e5f6ebcbdc7cb65b3ba4a69800a71ef11ec3bc179b3ec2240f8011de32cd6cfa901b412852e29f22a0250f1a5e50eb4482b3b19c170b4c879b37799b47e99408bf9373a8cc59a68aeb48021998a12786901b7735fa7b4bd67393a391ffa817bab0c0cb4c783a977082346babbbebea5b4e7faf55c12a8329c2c8a6178b501854628022c57a0e9833b0eb51fe12908607d8bcf9b1fb5b6b5a86daac5f053cff896332a56b5e3222b566047a18fcaa9e709b5eb089d35e72909c3c591891db624a28b4a0d25788d393a63deb675992be95861f8efb974a6b6b6c90789bb7b6a96554da8baa5b7221e3aecf6d679a1094e2a7fb72691edc5023cd1762eb64e59b72c3d22612c29d1ba8890cdbbb759350e9826474cd05429b21fb76baa11ff235190c8945aaf84b7736835191af9423039a0dc3eb78d333d80cc6ad2a150c0894ab7b366da478dd42d9b80d28c2ab7d7597b04fc3dc9c26a8834a4b7e300cba6d9c3011c19a891c8b80a5fb5472967031b87857077b81b3aecbb44fde436242c5e9fb8356586f5e8ec896cd6b0eed1b87868f5e641ef95f12c0cb4abb8e6803bb86c6014b254033f72b9190104999932e972a318b5c9b92ac00b5b5bc95ea5e7bb2b16b937502f1bf2a881e62aab4514b9b492d7cb07ed153da9987780b9c3e1f4d0dfa28a2c89db9b75b9c43ceac90544e5500b5cd528b9e202f315d6e8cc9803b9b689b9e9e3772a378b1ec0bab29c85b9ea52780f376b12a69875a33bb9fdbe042c6a7649c1e8357a99ba0267d0ad8dbe4900ac8cbe78ba2289c84b00838d132f2ccb62ba5ed207d44a6f04a35a9576f9ba8dfab559011ab77838986076baea1dd8fba6573b1c2a3058dcbaf17ba710ffed0895acbc4d99bb0182d377319eacb54baef5e9bb17d8d108beacf94e90dcfaa9bb66ca092002361e39787ed053bb91da3d312a25e5c30e62dcd4bbe9de3ce6e90997990f6bdc28bc19d7f40c99616a3a19698c4bbc503bd7f76c352676d5b91d11bc844b137b021a1a4faeb4b72fbd6a5a5c98757464d336b7ca85bd6bfd02cbd3a9a7987d619246bd800151f9cbc988c26915b58abd876cf6547dfe456498d44886bdfc89afaf9076665e7bd790c9bea834a8bad33fcd7c8ebe2b32bef601d19cc027d3699b46a5acbf64b14c6c97b13687617eb2aabfee1d180b98395c2838bb778ec02245be5b6a392ab2e085bfb7c0de1fbe4bfaea0417c9989e58c1d2bfb6a96d2be6a2f42fb4bdc1f38a941e39f20ac58398f178c1f9c62e0016832798c07007f0c222dc92cb29daaa828a02678dc2f04729564f29812eee0590eac333752edcf614351d1148a5c9c349669a468b688ccfdaea4e1fc36006b25539f988367794d689c3b2362e1259231881913442dcc3d7ede4b87cf9fb1b16cc66a5c3dd402becf156c2699e6aa218c4161704dc99536947175e4578c4a1364611693bedd1891298dcc50c2ec249fa10674ffcb527c9c52ec6822754b93bf270b77a7cc6191eec75daeb19770b6c7672c654517d7c25fbbcb75a259383c6b2f32d93a53b12280c083efcc6e546ee11b40e788dd5496ce5c6f857a1f314eb0b4b1e9f3b46c7270bc35979a126dcc7f84a9ac73739d3be04c0714c2577051ac73cad4a2147f02d0b84ce6c58c76875820334f4c977c18f1855c7a8e4a1f68bed393055684834c7aa0387c4f4e9fc86672c7915c7be42a31e499a1a77396c7dabc7c307c8162967f9de0ccad565c7f978670c2cac11fbdeeae868c801a6feab6aaee378c75c89e7c808b489f06124a9f7bac5cc28c842fb83997729f23a963e7fa3c84683692a0158399deb3e01f6c84af16cba0b6bf6786b97afccc85e7542e916a7fa4dbbaefae8c890e61e38b8bb27aab9972a3fc8a1cf5d09190b1bf6b3ffdd46c8ce8bbbd79b3edf8eee0984cac93e406b0a5e9bfa88ad9955aac9a43829340f6002dbb81896a6ca28a8c5f0e34d4dbd196ca258ca2ca759d28b9871b3aaf87917ca328e92dd16c80b31789884a1ca43446cbb5a2003ab87f99354ca74769e0be67aee1c97c8a478cac3479845294011d5bab6266acad848ef5c2eea06938b9e6b76cae8ff05c7b789288743c12826caea3b234bca68fb8359128e80cafe041ca5b5a5ed6327869ba9cb2a8a59191afddfc556829899cb466bcb138e86088e6e674da9cb486ee031570728a6ad79563ecb5ba536e07ce28f4d2155a829cbb56b2b68bdc5b8eba17393b2cbbb3d80f4c75210e12b7b8eabcbdbbc0a0f519fecf4e637db39cbf77903a50bd7288315dcb2ffcbf8721f4326dac6bc76016db6cc081459c4cdca9af23ae979b3cc5d78f981cc8941f9b8a6a169cc7ed7e1caec4b841abac23b3accb9dcd214ed3aca6ccb041abaccd678e7a3cb471993aeb2bf6bccf474e906bdb5beca769e9699cd08e81fcb23bfe3e77a8e5d4bcdb7dafd0a18d9d9381d7988c3cdf202d0ac38e4bb1aaa54d587ce65511c05e73c8cb3ed839b6acecf74f8fa18e6fbcc5bc787dcced81900d72288385c25a88b47cef6553aea46c60553953be2c6cf54adcaf10fc7308927c3caa3d0288a14175fdf47d728a7b12ad0c647a9b9e0f57efbb1065588d0fec8af0a3e73c9e73af9ab89d159fb07899930e3a639297874d1d08692fa2c1126fec9a8e6d0d25cca34dbd11940491e939063d26198c1d7455a89c8728d5d78d2c9050643fac4a27c64f2696cd2d2fe4a0dff0fa69aa4482c98d2de1f95263ba9cb9be1d9bfaad3690709ea5377d6b37777ab56d48c326f1d60f3b36b484e5c8dd501de1a1b90eb38250c373196d563dc52c94608997ca9963aeed5af42639d1786054bb81f76e0d5b35877a8d95e795af7b0147cd5dbcbf323de16190fb28e50fbd604825319e661fa845b8c8709d666cb5bb64e41537e87858c4ed67bde9af2fbb09af86786e2acd68e09885044e55a5be7ac9a25d6927839c0d913e98c87a30268d6bbc4b113e85037e54ff859a2d6d6d9e01e78262b3db02dcb00d6f25db243552d6990b6f9d743d73c2b7b466089f0b87f4874a3d75e5bb33f58523bed92c39449d783f23f07055a8da5ce687796d7a8bd62fd99b81c6dfb73f8c1d7e1e9f8d80dd12f84853b1d6fd7ed92180afa2fec4b1a94678ed8011701cface104379a4cb47dd806909308f0fc1c4b4c2d74d1d8ae2918830d7e42eb9ca9969ad8b0c7b809393487ee149eaf68d8d0c59e3e0148fffbaa5caf3fd902b4c84b0f210c8079e7e7e8d97575029505892897f0672595d99464f4f989a28f37ecaaefbcd9c859a014cc3b70b5636914a9da7a880f6e93d9fcbb9e79726cdaa81f7ee839783507d1c86b93dae17731c6151521aeb790cc2cdaeafecaddc7e6a918473d8ae3daec457ef8a9d9dba2e8b58cf2db0e23973a1afc3782a10af7c9db11774c1dab1d7c5bbe8614cbdb2dc9e80d23d04188570dbd9ddb432194aec540f5e8a899b2f1db46e23b465f054e8762aa1742db4abda019de0f302c93696470db4f094fed5983ca4c68e59f14dc1567b9d73899d1ec400ddf67dc22db6f791947e657c31aadaadc4ec161d646a9555b505abd0bdca61b130b02aab37ba947a49ddcc7263ed9920e00cf0b89dad8dcdaf4184b8ca341488a657c59dcfc551ea4dcb43a947c7bfa99dd465b4facad73389e7700b8d9dd8d4928397f5eb10685f6cdd9ddf37b2702218a77c9afef8a98de1a49bfbaa1cc4ce280be6979de9bd1dd0ced3c033fe1c9a54bdec3c08b27589621a6ac5994fbdec82ab15b1119299b5ae8b16cdef490bfa8816f588aa38124c7e0691237a9ea58fc1eaa8b18b9e0e49801f6f7180ba16539b86be0f81980c515f6679946885c6fe188a9d8d6ac681eac511f3c86e22c337d99085ad8364dcaa36be24ef0d71225ea475dabc48a2ee2e8b887d674f85d5a692b99f6e37f9acd0144602a7c8bf899bfe3b93ba3fce007f99137751f4ce4118652f8493f15f8e83cb931e45706322a6fe3205eda955cb2e495b2882c558dbd59d98ad363e5021ebab8aeb81f0a5fab83a9e51d5bcfaf2b162dfcc2a7ea0ae54b9c82c7743605e380f09a1ae57a2159a9a64bcae87b835912e5a7ee223afacd344ed6d07d15e5a8b4091f3931e955e494bdd9e5eb76662b1c1a1efef9fc7b09e5fdc6c21ace33eeb7ace10e27e6419c42ad56e936b97a0f7cade748519cca490fe7029e993a68e760d95beb870a289d8777fbaee7b79cfda036fc05775ea71976e7c80184d6ba12ba9a96d8579fe82c2ef0cf351565618ebe886fe854fb03a609fab519b66d57b0e8668d3aef393a3752b16f11cae86ae6ba4adaaf98d228b46b96e871c8cd54e709ce64212ec449e8ebd0b3434a23f000646777f4e8f502b31bf4e5bb0a8895c297e94bafcdb877fca7af6dd989b0e94c1aad21d789590617bbdac3e9c8d1dcd9df39d8910ed5195ae9f964e1b7dc8ca9178d039eabea23dc1dccc7e41a5fa829778dea279f9e7a475239cf9e5c7436ea3fb606333bf392559739e8afea782114a7eb2d32fa4da872a3eaad73af99b806e5bd6857c19eeb0fbbe31ab7aeaba2be197d72eb163067f3962f199a79c23039eba9ef6aa98eba0beb76786b97ebb3ff46ded6047b888231794cebc5064eaa5af6391bb4b8666cebeb6f0a7ea141a8b215cad73debf969384a9961f28bab999e95ec5c1c22032a5aa74b18f8efc0ecce4c750cda3c183ab22c26d6ecf8984181e8f7dfb2558b6e36ed4145a6c967ed0ba81eaeeed5edb1d3df3c03bf61c9a54b87aeee41da1cd32856bb549ecafed9ee5754f0dc25c8f84d3a75e85aee62f9f0fe391916bf49d1aa2dee7754304622bb2b2644222767ee79f2ffbbf9cf9cbc7a578744eed3d04fb09f44edb149a49b84eefee8950db8dcea5479778eb3ef3b4526eb045c3fab51ebed10efcaa8ffaee7fc2c6988863523efcf42f0dc55a82a913824dd8ef01d4d3c2d5bb6a97a3e7f4894f0469419e925af0bb9838ead76f0c13f16f8f1938d909f641979f0e8f0231d841d1c6a2f1dff9df0ebcddc0405bb9d6fb019574df1adcfb2cce8ce22a8a56a0a83f1d4d734e5a30ea947ad911f1af1e9cd9c9864eff787720e687df23632efec51a496dcdc88516ff2c5178419ba333a6f0a1ee74ef310933f4ab885af2c7f4673b6f347c5665e37e82fdd0c9086d0f3a9ee40d08bdc5528aa913824f3ceae829753e13db58aa1fbf6f4236033725f5da5404c3dca19f48447d847dc57307b7019e7caf5549297ab1dac138a7cf9d1caf58a62e02e0942899b3136aa82f60aa2001db7c7e01ae7aaaab7f61529972430fb692afe0e00d6f61640eb179ef924579e4a381bf627dd7287d609d62c5e0fb89bf6aad0cfb31de7e20f944bcdb5f6d959bbb72992ef78cd4994f3f7166790a36e1f05a08ca27d76f75d8dec781d4fd728b38d5dbdf7b41a2d6989f8fbb576b2aff9f7e95d32188b1701b819fa5d6cf8237a55895f02f5592a38ece0f835729fa5f935156d8ca06bc4f837dde80fd3847357629ca830f870ea019bb9b8567a1509258cf88099ab9b7019468017c547bff8c4054e4906b83b6dd2e62746f8f03b97d782f424c3a81a775bf8f982901048d8189a5b928745f91423813df50b378179a5f9aff91ca7d9f4f9783d6b8c9ee26df936ee80cd95f6737579bb3e05f9915d886986cab6a7e71fa626f994b7516bd6fdb8139686fab7f998df75c806abfe8b1b2caa1afa0ab7d10ecb5b03bac8b7ead9fa1a8ad93b88ddab7d382801effa276189274bcaaac86888dee8fa342799a519627f00e91bbcabfa45e89f2df61a3298902d5b59fa569efa6d2a13deab1d5b4f09fa62b35d99464729e7831b8785fa62c7696ec86c7c90f93ee66afa71283f69278a508fdbd2870cfa8deb2b75fd23e2ba92247623faa20349d20a16fb8392cd8ab2fabda3d70b1adc3743ac0c2e4bfb078ed847b645101e7cc10a8dfb6849a8ca4b5b7ec986bb6b42fb813c6d791a3569582c78d316fb886e622dd4d3a517aa659c8efb9746e25ab81d7f8db2197682fba6cab4f139f1dd48986afb28fbd6ff85f6f4aa08586bb4e8c8fbe6e3f70caefebb0e66a85c45fbec4e72a90609cd2b96df38b8fbf753553adc23f9352757dda4fbf814d9e63baa66aa1c8fe209fc089b1f3453fa792bd7d9b869fc0903c91415c8133be05ee803fc1b6ce5be1a72f6553ba14c95fc60c16497e768976998c0b0edfc6a69c76ec86c7c90f93ee66afc6f506f3a01d73478a3367728fc86dd287d3a2e7b8dde1616bdfc999f55a53cf3146b8b4b1e9ffca93e6a85d6bf0eae932677d9fcd655bab6fea8abbceb983bf0fcda6a215b674f76d098444b12fce6e3f1081819baef6e38b588fd03a6cac0a5e8cc8cac730da6fd092700b7c903388a755bebc6fd796ae15c9e3e975e66bd47c3fdae953e2439aab25ab264cdd1fe09913cd60218197b31796b07fe261c3d02e675b6b39e7ace89fe3ae27b73fe1e8a77683f144cfe66eca5f919f889eaab68cbdffeea78b95dd89740f74c05d5c3feed26be42e86b59f921a6dcc7feee70e3293417a8ee49571e99fef09897130afc79d1cabf9656ff0dc91f26a69d22cfbf6fee94ff265470f9b434b65858fe75bdff2a6ea049192ab9d6425b083dff31f9701bc885d4ca675a3790ffa330a71f177c206586df00b9ffaae7703dc743ac645d665592"
    static let maskHex = "0066ceb20000eeeb6b0201feac050302c5d43906042f39900004653da20605dbae020506eb15fe0207457d42000770abcb0709cb8347060a255eda020baf4d9a070bcf9a7c000c0b7930030c143449020c3dd761070ce7bde2010d688948000d839dd2050e7b34c90310122c450012f466de05141317810015c6203b0117b058f705181f1656001a720e52011b98ddf2011be8dbf3041e6a1cbd001ee6e978021fe883c7072058259606215dce320124ad572101261e7dc20026f770630027fde09b0029b86461072adc79b0022b668f3d022bef1f15012c7e3847062df1f6a6052e33b083032ecc0a540432e0eea20632ecac8505360caa04023771d35f0337f41abc00381bcd5a053846fccd003866868e013b566c65013b5bc1e4003d5ad15c003ef7a401074189391002443cb208064573ef6d0346d31857024706d33501478843a70647b37a8c0047e5c4310748dbbeaa0348fee01b074a107bc3074a296536034ad6f7f1004baa8fbd004bd8ec25014bf25676014cb47fc50052cb2b0b0352f9f8a70653a5b3cf035669800b0356b5f5ee04570761b4075adb004b015b6cbcad025d1e68df025fcd8e1207601165b60660f6fc4d0161cd0bfb00625e63b70464bbaa840064fadc9d076602f36f04680ddb730669d85adc056a055cdd066a19c2b0026a8a4327056e54e5f6027069edea057105b54e0372e552f80172fb08cf0375fbf8270577642b8b0077730ad40677bc20bb0278353a6c0479e53043057ade4471057e8ac96805831669b8018607231706883d5b33008958c3670689e46f2d008a10b5ce038a4191bc008ab2330f018b1b2d0a018b48e220078b725479078beae69e078e35c3e7018f2cb1cc008fc230c3079301c7e9069310baac00940385c60796057e0a0197f184910498486337029a6c9fd5009cfd4f9d079f56559e07a6332e4200a71872e802a824dff506a828929804a8b0961604a902d55e06a98d045103a9c5888f03aa0304d105aa17d2b801ab1d11fc03ab575e5a05ab5efd8205abf293bf07ac76371101ac766d2a00ad084b1b07ad6de7f907afb3379104b10a969606b12bb80704b1eea95807b25328bf07b47e994000b501854601b5a86daa03b7e300cb07b80a5fb504b81b3aec01b919010402b9c3e1f403b9e9e37705b9ea527802ba2289c801bd6a5a5c00bd6bfd0205c1f9c62e01c333752e01c4a1364601c50c2ec200c6f857a104c801a6fe02c808b48901c890e61e01c8a1cf5d03c8ce8bbb02ccd678e701ccf474e906cd08e81f01cdf202d002ced8190001cf54adca01d0288a1402d0c647a902d369070902d501de1a01d666cb5b07d68e098803d6d6d9e001d75e5bb302d8ae291806da7a880f01dae1773107db0e239702db2dc9e802dca61b1306dcc7263e00dd8d492807e188a9d804e5021eba00e5a8b40902e7b79cfd01e9c8d1dc05e9f964e102ea23dc1d00ea3fb60601ea78211402eaad73af00eb0fbbe300ebf9693802edb1d3df02ee41da1c07f347c56600f3ceae8205f91ca7d907f994b75103f998df7500fa0ab7d105fa34279906fa71283f05fb813c6d03fbd6ff8505fbf814d907fc60c16401fca93e6a01feed26be07fef0989702"
    var table: [UInt32: [UInt8]] = [:]
    var learned: [String: String] = [:]
    var masks: [UInt32: UInt8] = [:]   // 십자키 바이트의 칸별 부호표(아래 3비트)
    var maskLearned: [String: Int] = [:]
    var lastHat = 0
    var held = Set<String>()
    var repeatTimer: Timer?, repeatName: String?
    var repeatTick: (() -> Void)?
    func stopRepeat() { repeatTimer?.invalidate(); repeatTimer = nil; repeatName = nil; repeatTick = nil }
    func startRepeat(_ n: String, _ pb: PadButton) {
        stopRepeat()
        guard ["up", "down", "left", "right", "rup", "rdown"].contains(n) else { return }
        repeatName = n
        // 12/10 대표 「스틱을 계속 오른쪽으로 하고 있으면 좀 더 빠르게」: 0.4초 뒤부터 0.12초 → 1초 넘으면 0.07초 → 2초 넘으면 0.04초
        let started = Date()
        func tickRepeat() {
            guard repeatName == n else { return }
            guard held.contains(n), let t = ArcadePad.shared.target else { stopRepeat(); return }
            t.pad(pb)
            let h = Date().timeIntervalSince(started)
            let gap = h < 1.4 ? 0.12 : (h < 2.4 ? 0.07 : 0.04)
            repeatTimer = Timer.scheduledTimer(withTimeInterval: gap, repeats: false) { [weak self] _ in self?.repeatTick?() }
        }
        repeatTick = tickRepeat
        repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in self?.repeatTick?() }
    }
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
        let mx = [UInt8](BLEPad.maskHex.utf8)
        var mi = 0
        while mi + 10 <= mx.count {
            var bytes: [UInt8] = []
            for j in 0..<5 { bytes.append(nib(mx[mi + j * 2]) << 4 | nib(mx[mi + j * 2 + 1])) }
            masks[BLEPad.key(bytes[0], bytes[1], bytes[2], bytes[3])] = bytes[4]
            mi += 10
        }
        let ud0 = UserDefaults.standard
        if ud0.integer(forKey: "arcade.blepad.learnVersion") != BLEPad.learnVersion {
            for key in ["arcade.blepad.learn", "arcade.blepad.mask", "arcade.blepad.dmask2", "arcade.blepad.bsign2", "arcade.blepad.dmask3", "arcade.blepad.bsign3"] { ud0.removeObject(forKey: key) }
            ud0.set(BLEPad.learnVersion, forKey: "arcade.blepad.learnVersion")
        }
        maskLearned = (UserDefaults.standard.dictionary(forKey: "arcade.blepad.mask") as? [String: Int]) ?? [:]
        for (k, v) in maskLearned { if let kk = UInt32(k, radix: 16) { masks[kk] = UInt8(v & 7) } }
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
        loadDecodeTables()
        NotificationCenter.default.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.saveLearned(force: true); HIDProbe.save(); BLEProbe.shared.flush(force: true)
        }
    }

    static func key(_ a: UInt8, _ b: UInt8, _ c: UInt8, _ d: UInt8) -> UInt32 {
        return UInt32(a) << 24 | UInt32(b) << 16 | UInt32(c) << 8 | UInt32(d)
    }

    var active: Bool { return Date().timeIntervalSince(lastPacket) < 2 }
    // 패드가 블루투스로 붙어 있는 동안(가만히 두면 신호를 안 보내도) 「패드 있음」 — 12/9 대표 「시작 앞에 동그라미 A 어디가고 플레이버튼」
    var linked = false

    func tick() {
        if !active && !held.isEmpty { apply([]) }
        if !active { resetDecode() }
        if let vc = BLEPad.findControllerVC() {
            let hide = active && Date().timeIntervalSince(lastKnown) < 1.5   // 신호가 오는데 못 푸는 동안은 화면 패드를 남긴다(GPT 검토 12)
            if vc.view.isHidden != hide { vc.view.isHidden = hide; HIDProbe.add(hide ? "게임 화면 가상 패드 숨김(패드 붙음)" : "게임 화면 가상 패드 보임(패드 끊김)") }
        }
        if active != wasActive { wasActive = active; ArcadePad.shared.onChange?() }
        // 게임 중에는 화면이 저절로 어두워지거나 꺼지지 않게 한다(12/8 대표 「게임하는 도중에 어두워지던데」)
        let inGame = BLEPad.emulatorVC() != nil
        ArcadeCover.check(inGame: inGame)
        // 12/9 대표 「게임 할 때 뿐 아니라 덱이 돌아갈때는 화면이 어두워지지 않게」 → 앱이 앞에 떠 있는 동안은 늘 막는다(설치 중 무선 끊김도 줄임)
        let keepOn = UIApplication.shared.applicationState == .active
        if UIApplication.shared.isIdleTimerDisabled != keepOn {
            UIApplication.shared.isIdleTimerDisabled = keepOn
            HIDProbe.add(keepOn ? "앱 화면 꺼짐 막음" : "화면 꺼짐 원래대로")
        }
    }

    func feed(_ data: Data) {
        guard data.count == 20 else { return }
        if Date().timeIntervalSince(cleanLast) < 1 { return }   // v2.25: 깨끗한 꾸러미가 오는 동안은 섞인 신호를 풀지 않는다
        let b = [UInt8](data)
        lastPacket = Date()
        if !wasActive { wasActive = true; ArcadePad.shared.onChange?() }
        let k0 = BLEPad.key(b[0], b[1], b[18], b[19])
        var k = k0
        var refOpt = table[k0]
        if refOpt == nil, let r = resolveAlias(k0, b) { k = r.0; refOpt = r.1 }
        guard let ref = refOpt else {
            // 처음 보는 칸: 아는 칸들이 1.5초 넘게 모두 중립(스틱 포함)일 때 본 값을, 같은 값으로 두 번 보면 가만히 값으로 배운다(GPT 검토 7)
            let v = Array(b[2...10])
            if held.isEmpty, let ns = neutralSince, Date().timeIntervalSince(ns) > 1.5, Date().timeIntervalSince(lastKnown) < 0.5 {
                guard restCandidate[k0] == v else { restCandidate[k0] = v; return }
                restCandidate[k0] = nil
                table[k0] = v
                learned[String(format: "%08X", k0)] = v.map { String(format: "%02X", $0) }.joined()
                learnDirty = true
            }
            return
        }
        var p = [UInt8](repeating: 0, count: 9)
        for i in 0..<9 { p[i] = b[i + 2] ^ ref[i] }
        lastRaw = p
        lastKnown = Date()
        if p.contains(where: { $0 != 0 }) { lastNonNeutral = Date(); neutralSince = nil; restCandidate = [:] }
        else if neutralSince == nil { neutralSince = Date() }
        var now = Set<String>()
        // 섞는 방식: 값 c = 가만히 값 + (누름 XOR a) − a, a 는 칸마다 다름(12/8 기록 11만 줄로 확인).
        // 그래서 한 꾸러미만으로는 단추 조합·십자 방향이 여러 가지로 읽힌다 → 누르고 있는 동안 들어오는 꾸러미들의 공통 답만 받는다.
        // 칸별 a 는 미리 익힌 표(dmaskHex·bsignHex) + 쓰면서 더 익힌다. 시뮬레이션: 십자 206개 중 틀림 0, 단추 360개 중 틀림 3(A+B 누르는 순간)
        for (bi, valid, names) in [(6, BLEPad.b8bits, BLEPad.b8names), (7, BLEPad.b9bits, BLEPad.b9names)] {
            let on = decodeButtons(k, bi, Int(b[bi + 2]) - Int(ref[bi]), valid)
            for (i, bit) in valid.enumerated() where on & bit != 0 { now.insert(names[i]) }
        }
        var di = Int(b[10]) - Int(ref[8]); di = ((di % 256) + 256) % 256; if di > 127 { di -= 256 }
        let hd = Int((Double(di) / 64).rounded()) * 64
        let d = di - hd
        // L4·R4(12/9): 십자 바이트의 64 칸에 온다 — L4 = ±64, R4 = ±128(둘 다 누르면 L4 와 구별이 안 돼 R4 쪽만 본다)
        // 잡음을 거르려고 2번 연속 보이면 누름, 3번 연속 안 보이면 뗌(누르는 중에도 「가만히」 꾸러미가 섞여 옴)
        for (nm, hit) in [("L4", abs(hd) == 64), ("R4", abs(hd) == 128)] {
            if hit { backHits[nm, default: 0] += 1; backMiss[nm] = 0 } else if d != 0 || di == 0 { backMiss[nm, default: 0] += 1; if backMiss[nm, default: 0] >= BLEPad.releaseZeros { backHits[nm] = 0 } }
            if backHits[nm, default: 0] >= 2 { now.insert(nm) } else if held.contains(nm) && backMiss[nm, default: 0] < BLEPad.releaseZeros { now.insert(nm) }
        }
        let hat = decodeHat(k, d)
        if [8, 1, 2].contains(hat) { now.insert("up") }
        if [2, 3, 4].contains(hat) { now.insert("right") }
        if [4, 5, 6].contains(hat) { now.insert("down") }
        if [6, 7, 8].contains(hat) { now.insert("left") }
        // 스틱(12/9): 왼쪽 = 십자처럼, 오른쪽 = 오락실 확대·돌리기(rup·rdown·rleft·rright)
        for i in 0..<4 { _ = decodeStick(k, i, ((Int(b[i + 2]) - Int(ref[i])) % 256 + 256) % 256) }
        let names = [("left", "right"), ("up", "down"), ("rleft", "rright"), ("rup", "rdown")]
        for i in 0..<4 {
            let v = stickVal[i], (neg, pos) = names[i]
            let was = stickOn[i]
            let raw = v <= -50 ? -1 : (v >= 50 ? 1 : (abs(v) < 30 ? 0 : was))   // 12/10: 가운데를 새로 맞춘 뒤 떨림 ±12 안쪽 → 50 이면 누름·30 아래면 뗌(대표 「반응속도가 좀 느린데」)
            if stickFresh[i] {
                if raw == stickCand[i] { stickRun[i] += 1 } else { stickCand[i] = raw; stickRun[i] = 1 }
                if stickCand[i] != was && stickRun[i] >= 2 {   // 12/10: 누름도 2꾸러미(약 0.03초)로
                    stickOn[i] = stickCand[i]
                    if i < 2 { HIDProbe.add("왼쪽 스틱 \(i == 0 ? "좌우" : "위아래") → \(stickOn[i]) (값 \(v), 연속 \(stickRun[i]))") }
                }
            }
            let on = stickOn[i]
            if on < 0 { now.insert(neg) } else if on > 0 { now.insert(pos) }
        }
        apply(now)
        saveLearned()
    }

    // v2.25: 깨끗한 꾸러미. A5 LEN TYPE PAYLOAD CS(앞 바이트 합 낮은 8비트). TYPE 0x20/0xE0 + 15바이트 = 하위종류·단추 32비트(LE)·스틱 i16×4·트리거 2
    var cleanLast = Date.distantPast, cleanCount = 0, stickScale = 127, cleanMask: UInt32 = 0xFFFFFFFF
    static let cleanBits: [(Int, String)] = [(0, "A"), (1, "B"), (3, "X"), (4, "Y"), (6, "L"), (7, "R"), (8, "ZL"), (9, "ZR"), (10, "-"), (11, "+"),
                                             (13, "L3"), (14, "R3"), (16, "up"), (17, "down"), (18, "left"), (19, "right"), (23, "L4"), (24, "R4")]
    func feedFrame(_ data: Data) -> Bool {
        let b = [UInt8](data)
        guard b.count >= 4, b[0] == 0xA5 || b[0] == 0xA4 else { return false }
        let n = Int(b[1])
        guard n >= 4, n <= b.count else { return false }
        var sum = 0
        for i in 0..<(n - 1) { sum += Int(b[i]) }
        guard UInt8(sum & 0xFF) == b[n - 1] else { return false }
        guard b[0] == 0xA5, b[2] == 0x20 || b[2] == 0xE0, n >= 19 else { return true }   // 다른 맞는 꾸러미(명령 답 등)는 기록만
        let mask = UInt32(b[4]) | UInt32(b[5]) << 8 | UInt32(b[6]) << 16 | UInt32(b[7]) << 24
        var st = [0, 0, 0, 0]
        for i in 0..<4 { st[i] = Int(Int16(bitPattern: UInt16(b[8 + i * 2]) | UInt16(b[9 + i * 2]) << 8)) }
        feedClean(mask, st, Int(b[16]), Int(b[17]))
        return true
    }

    func feedClean(_ mask: UInt32, _ st: [Int], _ lt: Int, _ rt: Int) {
        cleanLast = Date(); lastPacket = cleanLast; lastKnown = cleanLast
        cleanCount += 1
        if cleanCount == 1 { HIDProbe.add("깨끗한 신호 받기 시작 — 섞인 풀이 대신 이것을 씀") }
        if !wasActive { wasActive = true; ArcadePad.shared.onChange?() }
        for v in st where abs(v) > 255 { stickScale = 32767 }
        var now = Set<String>()
        for (bit, nm) in BLEPad.cleanBits where mask & (UInt32(1) << UInt32(bit)) != 0 { now.insert(nm) }
        if lt > 128 { now.insert("ZL") }
        if rt > 128 { now.insert("ZR") }
        // 스틱: 위 = 음수(HID·안드로이드 관례 — 반대면 위아래만 뒤집으면 됨). 끝까지의 절반이면 누름, 30% 아래면 뗌
        let names = [("left", "right"), ("up", "down"), ("rleft", "rright"), ("rup", "rdown")]
        for i in 0..<4 {
            let v = st[i], on = Double(stickScale) * 0.5, off = Double(stickScale) * 0.3
            var o = stickOn[i]
            if Double(v) <= -on { o = -1 } else if Double(v) >= on { o = 1 } else if abs(Double(v)) < off { o = 0 }
            if o != stickOn[i] && i < 2 { HIDProbe.add("왼쪽 스틱 \(i == 0 ? "좌우" : "위아래") → \(o) (값 \(v), 끝 \(stickScale))") }
            stickOn[i] = o
            if o < 0 { now.insert(names[i].0) } else if o > 0 { now.insert(names[i].1) }
        }
        lastRaw = [UInt8(truncatingIfNeeded: mask), UInt8(truncatingIfNeeded: mask >> 8), UInt8(truncatingIfNeeded: mask >> 16), UInt8(truncatingIfNeeded: mask >> 24)]
        apply(now)
    }

    // v2.25(12/10): 노트20에 짝지은 뒤 왼쪽 스틱 가운데 값(2·3 바이트)이 바뀌고 그 탓에 칸 번호 뒤 두 바이트(18·19)도 바뀌어 표가 하나도 안 맞았다.
    // 앞 두 바이트(0·1)와 가만히 값 4~10 바이트는 그대로라(실측 9,968개 중 9,650개 하나로 짝지어짐), 처음 보는 칸을 옛 칸에 이어 붙이고 왼쪽 스틱 가운데만 새 값으로 쓴다.
    var alias: [UInt32: (UInt32, UInt8, UInt8)] = [:], aliasSeen: [UInt32: [UInt16: Int]] = [:], byB01: [UInt16: [UInt32]] = [:], aliasMiss: [UInt32: Int] = [:]
    func resolveAlias(_ k0: UInt32, _ b: [UInt8]) -> (UInt32, [UInt8])? {
        if let a = alias[k0], let r = table[a.0] { return (a.0, r) }
        if aliasMiss[k0, default: 0] > 40 { return nil }
        if byB01.isEmpty { for kk in table.keys { byB01[UInt16(kk >> 16), default: []].append(kk) } }
        let hits = (byB01[UInt16(k0 >> 16)] ?? []).filter { kk in
            guard let r = table[kk], kk != k0 else { return false }
            for i in 2..<9 where r[i] != b[i + 2] { return false }
            return true
        }
        guard hits.count == 1, let r = table[hits[0]] else { aliasMiss[k0, default: 0] += 1; return nil }
        alias[k0] = (hits[0], b[2], b[3])
        seedStickA(k0, hits[0], r)
        if alias.count == 1 || alias.count % 100 == 0 { HIDProbe.add("새 칸을 옛 칸에 이음 \(alias.count)개 (예: \(String(format: "%08X", k0)) → \(String(format: "%08X", hits[0])))") }
        return (hits[0], r)
    }
    // 12/11 13:20 대표 「좌스틱 아예 안먹는데?」: 칸마다 가운데를 새로 배우게 했더니 앱을 켤 때마다 처음부터 배워 그동안 왼스틱이 0.
    // 기록 3만 6천 꾸러미로 다시 보니 새 짝짓기 뒤 왼스틱 좌우 가운데는 칸마다 다른 게 아니라 늘 −8(448칸 중 441칸), 위아래는 ±3 안쪽.
    // → 옛 표의 가운데를 그대로 쓰고(풀면 −8 이 나와 ±30 안쪽이라 가운데로 읽힘), 스틱 a 를 모르는 칸은 기록에서 본 가운데 값으로 a 를 정한다.
    static let aliasRestHex = "00309a7bc8870066d0b451e7009e446eb1e300eeed6d8b6b018b0a536f5a01feaa03978702c5d23757f3040f09861492042f378e0f1e04653ba46fc8064034c6031c0641d6b972b60724dc9af08d07457b44b7310770adcd7f3a082aa47e03a70830efea1cdd088278e882b609b7eea536970a2560dcaa640a354b1c8a030a413aeb8f430ae16e797fc80b159e7d8a430b17d83844790b209dd581120baf4b9cb1700bcf9c7a48450bfbcddd1cfb0c0b772e0d9c0c1432476c1b0ce7bbe4129b0d688746284f0d9ccc47834c0dc06dadf2d80e7b32c72e200f8ac8b01664114cec2254c511c473b0f24411e203883bce11fbb14bf8a11318bd65d37b13bed75e5fb615bc5e5dc0dd15c61e3d6ef1164eb286497816c5a880558916d5d1db17d616dec3e8b5d117b056f9825317fe2318e609181f185871e11a1ed9b2830e1a8bfccaafd31a8ffa9c5a0d1adc7ebd70391b0b552173161b5b33d4b1dd1b98dbf4d3191cd15a5b7b751d4d2b12d9ca1d8599bfc2101e6a1abb62c71eb01b146ab41fd493c0558c1fe885c94224202be49e9bd120bab8904ff5215dd034762121ffd8b86c1c2226511b772924ad591f90c4255de21f933b261e7bc4814b26239d55d3c5263b0d7d907426f76e65e2f827fdde9d53492829406278112958b8882b0f29b8625f47e429d9808c443b2a1dd2b7b4f42adc77ae6ea32bef21138b352c33be2d814d2c66f370751b2dc6eded78ab2df1f8a81bdf2e33ae857c8c2ebd5f32c9f52f98a68142f82febf828ed7a2ff3b7cea63630c770e442d6310281438cb63272645e6f4732e0f0a4489632ec3f22d0a932ecaa8366ca3355726743b634337d45d24d360cac02ebb836350706a054371c993f0cad3771d561944337f41cbad794381bcb5c2e533846facb5be9386688909fd9392d7c938434396a145695d83b354ef520cf3b566a63b3383b5bbfe2547d3c19e769aa1e3c98edadf0183d5acf5a11203d9b2f8a53753e562f0a20763ed458f8071e3ef7a2ffc3c43fa9c02ca9ea4189370e8633429b36c962bc443cb4067c654573f16b110445f39f37302146a79efdef4c46d31659eca647b37c8aa98e47e5c22f7a4a4815c24a21dc481e0b7cc990484855a115eb486e7c0a768f48dbc0ac91a248fede1dc97049bc7f42a1da4a107dc57b7b4a29633834644a515edd6e894a757466fa0e4ac3fc4a88ce4ad018d881074bceb551175e4bd8ea2362184bf2587880a94c48c42e886b4cb481c372d94f6cc1e3862f4fd7044e4fdb52b468608f8352cb2d0d746252f9f6a97df853a5b5d10ad85433f1ebaf2a54af13806fc654dc89476e7d564389c7308256697e0d130d56bd310b174e56c8a1e0deea57075fb2af5d580f9cfa9a095838c631b1e1585ceb6cd0a8597741a3d1f659863446086e59fd35918eee5a3b7a8b5e1c5adbfe4d160a5b4c97be20515b6cbaab56d55d1e66e15e295d4a6c621d455edd0f7a8c885fcd9014b6c4601163b85c07601929175a2a60f6fa4b231061cd0dfdf57d625e65b9c7f762750e55080864bbac82a8df64fada9b4f896509df7233006602f571900066d88d3d8fd06763eca252cf690414d623b86942d3e0820c69b779af2fb769d4ba2b0e8b69d85cdad0366a19c4aee9726a1dca3340aa6a240651bfab6a8a452962006c9d1501f1c06e3ebeadd3656e54e3f8ea107069ebec900270c911fbb6317105b3503228710ea3d8820b71c8cab37ac472e554f6648872e77531405b72fb06d1b22573d27fc27ed877642d8da05d776588105a3f77730cd2698978353c6a1976785a3390b5c379e5f96f2f3c7ade426f2cf57b027e8d3f087b72e378639b7e8ac766dd8e7feb2c42e356831667b6e11284629fd2513184acf5f1bfef85da62725caa86072519c80688033fa2ceb3883d5d350e30885a4e758f3b89151b9479098942117b76838958c569dd8589e4712b7ddb8a10b3d0c0cd8a418fba90ab8a619297a4168a8aad1d876a8ab235118d2b8b48e41eec1a8b725277d31c8beae8a043148c074d9d722c8e35c5e944268ea7c163834c8ed8f42624498f2cafca9b9b8fc22ec58a939103a559b2279301c9e7a1d19310bcaadb9c940383c8af4794b4820f4c5896ed05099b1397e9cbdc7a45984865392f1f997fd573f1289a3b0bfcc8509b5a4af3a6d09c96487068049cfd519b12ec9f5653a0af389f5e0ad3c690a3a338c898aea542f227420aa6e9412362f4a71874e6f2a6a7de66611e6aa82894961056a839a07c666ba9012cc2c054a902d3604174a9c586916759a9e927968969a9e99619a1f6aa0302cf81acaa17d4b69b39aa68ad4d176aab1d0ffade4cab57605c5e72ab5efb845105abbc1c3ab5eaabf295c1d822ac2e46718540ac6b1581adceac766b2cd53bacb3f4a68515ad084d1de853ad6de9f79acaad82f7256718ade952f756b7afb3398f6aecb1d8b74ea1dcb1eea75660cfb25326c1f791b318f2a7e5a1b3ec243ef002b47e973e83fab4bd6937d236b50183489001b5a86bacbdf3b6c90987437cb722203c34f9b75933107029b7e3fecd7edab80a61b39f2cb81b3ceaf347b919ff027196b9c3dff238deb9e9e579e238b9ea5476f736ba2287c623fdbbe9e03a7ee8bd6a5c5a9076bd6bfb04c3d4bf64af4a7496c1f38c92c636c1f9c8306815c2f049274e4cc4a138487968c50c30c441fdc6e548f079b3c6f8599f2b15c73cab4c4948c7a8e29f2e8cc7aa05897cf3c7f97669042bc801a8006369c808b2877862c842fd85717ac84aef6a420cc890e82010b7c8a1d15b0116c93e3e6d025fca28a6c338e6ca329094c519cad846f1b42fcaea3d2523cbcbb56d2da0c0cc7ed9dfc2edccd676e96bcccd08e6216320cdf204ce5435ced817feaf25cf54abcc7910d0288c12cf60d0c649a7f1e3d0fec6b1223bd25ccc3293d4d2d2004c3500d2de21933e3ed5af44651518d5b3567960dad666cd5d6e4fd67be09c6afed68e07867841d6bbc2af2be9d6f25bb4bb54d75e5db50755d7a8bb645596d7ed941602f9d80119ffc7abd8068e9530f3d8ae27167b0cd902b2c6230cdae1792f7e18daea00cc65c8db0e2599f21bdb2dc7e6d526db431f9256c2db4f0751e55cdc1569b72f37dca61d150303dcc728407193dd8d4726317cdef48ec19082e0f8177ebd12e188a7d6eeafe2e8b6898e73e495b4865452e50220bc70b1e5a7f02452fde5a8b207573ae5eb78682319e7484f9a224ce7b79afb0835e7c8ff822ebde854fd055e08e8668b3c373ce8ebceb50b47e8f504b5e3f1e94bb1cb307ae9c8cfda51e0e9f962dfafddea23da1bb4c6ea3fb8080b38ea781f125feceaad75b1b1b5eb0fbde512b6ebc508507257ecce4a73e4ddedb1d5e1d402ee41dc1aab27eed3ce51a7a2ef3b43289305efcaa60186eaefcf44eed452f04692176124f0e8ee25f585f1d4d9329da6f310954182bbf3ceb084af56f58a64de7608f60aa4fef5baf6152799d931f627db745fd3f716698e5b71f8c403502003f914257ff5f8f91ca9d76cf8f936f07ec592f994b94f83d7f998e173a009fa0ab9cfe6cafa3429979d1cfa45e6a105f5fa712641a12afabda5d98317fb813a6bf11dfb88706485d1fba6ccb2793cfbd601832ef7fbe6e5f904b1fbec50748103fbf812d75e3afc60bf622fe4fc99a1537d3bfca9406cddd7fdae9340bc3afe098f3a6e01fe261a3b1ae9fe66eaa3d11afeed28c00ae5feee6ee52133fef09699cb0bff26526eb1b3ff31f76ed3c7ffa32ea9c714"
    var aliasRest: [UInt32: UInt8] = [:]
    func seedStickA(_ k0: UInt32, _ old: UInt32, _ r: [UInt8]) {
        if aliasRest.isEmpty {
            let u = [UInt8](BLEPad.aliasRestHex.utf8)
            func nib(_ c: UInt8) -> UInt8 { return c >= 97 ? c - 87 : (c >= 65 ? c - 55 : c - 48) }
            func by(_ i: Int) -> UInt8 { return nib(u[i]) << 4 | nib(u[i + 1]) }
            var i = 0
            while i + 12 <= u.count { aliasRest[BLEPad.key(by(i), by(i + 2), by(i + 4), by(i + 6))] = by(i + 8); i += 12 }
        }
        let sk = BLEPad.bkey(old, 2)
        guard stickA[sk] == nil, let x = aliasRest[k0] else { return }
        let d0 = (Int(x) - Int(r[0]) + 256) % 256
        var m: (UInt64, UInt64) = (0, 0)
        for a in 0..<128 where BLEPad.sx(d0, a) == -8 { if a < 64 { m.0 |= 1 << UInt64(a) } else { m.1 |= 1 << UInt64(a - 64) } }
        if m.0 | m.1 != 0 { stickA[sk] = m }
    }
    // 12/10 10:05 대표 「좌우로 자기 마음대로 움직임」: 처음 본 꾸러미의 왼스틱 값을 가운데로 삼았더니, 그때 스틱을 밀고 있던 칸은 손을 떼면 저절로 밀림.
    // → 칸마다 가장 많이 본 값(두 번 넘게 본 것)을 가운데로 삼고, 그 전까지는 이 꾸러미 값을 가운데로 봐서 왼스틱을 0으로 둔다.
    func aliasNeutral(_ k0: UInt32, _ b: [UInt8]) -> (UInt8, UInt8) {
        let v = UInt16(b[2]) << 8 | UInt16(b[3])
        var m = aliasSeen[k0] ?? [:]
        m[v, default: 0] += 1
        if m.count > 8, let low = m.min(by: { $0.value < $1.value })?.key, low != v { m[low] = nil }
        aliasSeen[k0] = m
        guard let best = m.max(by: { $0.value < $1.value }), best.value >= 2 else { return (b[2], b[3]) }
        return (UInt8(best.key >> 8), UInt8(best.key & 0xFF))
    }

    static let b8bits: [UInt8] = [1, 2, 8, 16, 64, 128], b8names = ["A", "B", "X", "Y", "L", "R"]
    static let b9bits: [UInt8] = [1, 2, 4, 8], b9names = ["ZL", "ZR", "-", "+"]
    static let dmaskHex = "00309c7d01010066ceb20101009e4270020200eeeb6b0404018b0c55010101feac05080802c5d4394040042f3990010104653da2404004d006ce080805dbae02202006019d784444064032c802020641d8b7101006eb15fe04040724da9c202007457d4201010770abcb8080082aa28002020830f1ec0202088276e6404009b7f0a3080809cb834740400a255eda04040a354d1a02020a413ced20200b15a07b08080b17d63608080b209bd310100baf4d9a80800bcf9a7c01010bfbcbdb40400c0b793008080c14344904040c3dd76180800ce7bde202020d68894801010d839dd220200dc06bab02020e7b34c908080f8ac6ae020210122c450101114cea24404011c475aeaaaa11c80ed2202011e20586111111fbaf4d222212f466de202012fad23804041318bb63010113bed960020214131781010114b63eeaa0a015bc605b808015c6203b0202162d9d52020216468dba010116c5a67e050516d5cfdd505016dec5e6444417b058f7202017fe25165050181f165601011a720e5202021a8bfacc11111ad524c155551b0b531f02021b98ddf202021be8dbf310101cd15c5d88881d8597c110101e6a1cbd01011eb01d1280801ee6e97804041eef2d8a05051fd495be80801fe883c78080202be2a00101205825964040205d4ef20202215dce32020221ffd6b6404022264f1d010124ad57210202255de4210202261e7dc2010126239b531010263b0b7b080826f770630101279988bd111127fde09b01012958b686010129b86461808029d97e8a11112a1dd4b902022adc79b004042b668f3d04042bc42cc501012bef1f1502022c33c02b01012c66f56e20202c7e384740402d628cbe88882dc6ebeb88882df1f6a620202e33b08308082ebd613404042ecc0a5410102f98a87f50502febf62601012ff3b9d0444430c76ee2020231027f45010132726260020232e0eea2404032ec4124505032ecac85202033557469080834337b43aaaa346c24410505355382104444360caa040404363509085050371c974105053771d35f080837f41abc0101381bcd5a20203846fccd01013866868e0202396a125880803a171b9302023b3550f310103b566c6502023b58ba2c44443b5bc1e401013bbba15410103c2bd83705053d2e49ff0a0a3d5ad15c01013d9b318c55553e56310c02023ed456f604043ef7a40180803f5da55601013f628c9522223fa9be2a0101414f4a748888418939100404429b38c78080443cb20840404469725f0a0a44e5592080804573ef6d080846a7a0fb010146d3185704044706d33502024757ad748888477210d31010478843a7404047b37a8c010147e5c43180804815c44c5050481e0d7a11114848539f8080486e7a0c020248dbbeaa080848fee01b808049bc814411114a107bc380804a29653608084a5160db40404a75726820204ac3fa4c40404ad016d60a0a4ad6f7f101014baa8fbd01014bceb34f05054bcf44f101014bd8ec2502024bf2567602024c48c23008084cb47fc501014e467c0d0a0a4e9c712c44444f6cbfe502024fd7025011114ff22a31888852b4665e404052cb2b0b080852f9f8a7404053a5b3cf08085433efed202054af157e040454dc87490404564387c90a0a5669800b080856b5f5ee101056bd2f0d2222570761b48080580f9afc08085838c82f0101585ced6a020259773fa5404059863248111159fd338f08085a3b7c8d10105aba22c088885adb004b02025b4c99c008085b6cbcad04045d1e68df04045d4a6a6402025edd117c01015fcd8e128080601165b6404060192719444460f6fc4d020261ac2063010161cd0bfb0101625e63b7101062751053101062b22f8d101064bbaa84010164fadc9d80806509e17408086602f36f101066d88b3b0202670b10df55556763eaa40202680ddb734040690412d810106942d5de202069b777b1101069d4bc2d010169d85adc20206a055cdd40406a19c2b004046a1dcc3502026a24084f04046a8a432720206c9d13ff88886e3ec0ab22226e54e5f604047069edea202070c90ffdaaaa7105b54e0808710ea5d6020271c8ccb5505072e552f8020272e7732f010172fb08cf080873d281c4404075fbf827202077642b8b01017765860e404077730ad4404077bc20bb040478353a6c1010785a358e222279e5304320207a09a48101017a95901344447ade447120207b02808b01017b72e57602027b7c6fad04047d456b8b01017e8ac96820207feb2a440101831669b802028462a1d4505084acf3ef505086072317404087a38768aaaa880341a42222883d5b330101885a5073404089151d92111189420f7d55558958c367404089e46f2d01018a10b5ce08088a4191bc01018a61949940408ab2330f02028b1b2d0a02028b48e22080808b72547980808beae69e80808bf6e779aaaa8c074b9b01018e35c3e702028ea7bf6502028ed8f22888888f2cb1cc01018fc230c380809103a35744449154322f55559301c7e940409310baac0101940385c6808094b48411020295094af4080896057e0a020296ed0307101097e9cdda040497f18491101098486337040498738c15222299cad03301019a3b0dfa04049a6c9fd501019b5a4cf540409c456ae401019c96466ea0a09cfd4f9d80809f56559e80809f5e0cd50101a3a336c68080a542f4291010a6332e420101a65471ac0101a65f3512a0a0a6e93f250202a71872e80404a7de685faaaaa824dff54040a82892981010a8399e7a5555a8b096161010a9012ac44040a902d55e4040a98d04510808a9c5888f0808a9e929981010a9e998174040aa0304d12020aa17d2b80202aa68ab4b2222ab1d11fc0808ab575e5a2020ab5efd822020abbc1a3c8888abf293bf8080ac2e486f1010ac6b137f1111ac7637110202ac766d2a0101acb3f2a80505ad084b1b8080ad6de7f98080af8d18d71111afb337911010b10a96964040b12bb8071010b15f5f352222b1d8b9505050b1eea9588080b25328bf8080b318f4a90505b3ec22401111b47e99400101b4bd67394040b50185460202b5a86daa0808b6c907892222b7221e3a4040b72c3d220202b759350e4040b7e300cb8080b80a5fb51010b81b3aec0202b91901040404b9c3e1f40808b9e9e3772020b9ea52780404ba2289c80202bc844b135555bd6a5a5c0101bd6bfd022020bf64b14c4444c0de1fbeaaaac1f38a940101c1f9c62e0202c2f047291010c333752e0202c4a136460202c50c2ec20101c6e546ee1010c6f857a11010c73cad4a4444c7a8e4a11010c7aa03872222c7f978675050c801a6fe0404c808b4890202c842fb838888c84af16c1010c890e61e0202c8a1cf5d0808c8ce8bbb0404c93e406b4444ca2ca7590202ca328e921111cad848ef5050cae8ff050808caea3b238080cbb56b2b0101cc0814592222cc7ed7e10404ccd678e70202ccf474e94040cd08e81f0202cdf202d00404ce65511c8080ced819000202cf54adca0202d0288a140404d0c647a90404d0fec8af0101d25cca340404d2c905060202d2d2fe4a4040d2de1f950202d36907090404d501de1a0202d5b35877a0a0d666cb5b8080d67bde9a8080d68e09880808d6bbc4b11010d6d6d9e00202d6f25db20101d75e5bb30404d7a8bd62aaaad7e1e9f80202d7ed92184040d80117018888d80690930202d8ae29184040d9c859a00101da7a880f0202dae177318080daeafeca0202db0e23970404db2dc9e80404db4321940101dc1567b9aaaadca61b134040dcc7263e0101dcdaf4185555dcfc551e2222dd8d49288080e0f819800202e188a9d81010e2e8b8872020e3b93ba30808e495b2888888e5021eba0101e5a7ee220202e5a8b4090404e5eb76660101e748519c2020e7b79cfd0202e7c801840101e854fb030505e8668d3a4040e8ebd0b34444e94bafcd0101e9c8d1dc2020e9f964e10404ea23dc1d0101ea3fb6060202ea7821140404eaad73af0101eb0fbbe30101ebc5064e0808ebf969380404ecce4c750505ed4145a6a0a0edb1d3df0404ee41da1c8080ee62f9f05050ef3b45260101efcaa8ff8888efcf42f04444f04694195555f0e8f0238080f310933f2020f347c5660101f3ceae822020f58a62e00202f60aa2000202f61640eb0808f627dd722020f75d8dec2222f7e95d320202f8f982905555f91ca7d98080f994b7510808f998df750101fa0ab7d12020fa3427994040fa45e89f8080fa569efa0404fa62c7698888fa71283f2020fabda3d70101fb6849a80101fb813c6d0808fb886e622222fba6cab48080fbd6ff852020fbe6e3f72020fbec4e722020fbf814d98080fc1b6ce50202fc60c1640202fc999f550101fca93e6a0202fdae953e0101fe09913c0808fe66eca54040feed26be8080feee70e30101fef098970404ff31f9700202"
    static let bsignHex = "00309c7d602020066ceb27040000eeeb6b6101000eeeb6b7080002c5d4396030204d006ce6100005dbae02608000770abcb60302082aa280704000830f1ec6020009cb8347603000a354d1a610000a413ced603030a413ced708000b15a07b704040b17d636602020c0b7930602000d839dd270c040dc06bab608000dc06bab704000e7b34c961b1310122c456020011c475ae7040011c80ed26020211fbaf4d6020013bed96060302141317816030014b63eea6030214b63eea7040015bc605b70400162d9d526020016468dba6010016dec5e66101017fe2516601001a8bfacc610101b98ddf2602021d8597c1608001e6a1cbd610001e6a1cbd708001ee6e978704041eef2d8a610001fe883c7602002058259660200205d4ef260a02215dce3260b0324ad57217040026f770636080026f77063704002958b6867080029d97e8a603002a1dd4b9608002adc79b0603012bc42cc5602022dc6ebeb602022df1f6a6603012f98a87f608002febf626603022ff3b9d061313327262606030234337b43608003553821061010381bcd5a60202381bcd5a704043846fccd704003866868e60100396a1258603003b3550f3610103b566c65704003c2bd837602003d0890ff603013d5ad15c704003d9b318c610003e56310c704003f5da556608003f628c95608003f628c957080841893910601004189391070400429b38c770404443cb2086030144e559207040046a7a0fb7040446d3185760100478843a770400481e0d7a60800481e0d7a70800486e7a0c6080848fee01b7040049bc8144603004a107bc3610104ac3fa4c603024ad6f7f1603024bceb34f603014bceb34f70c044bf25676708004cb47fc5602024e45b0037040052f9f8a76010052f9f8a7704005669800b6080056b5f5ee61000580f9afc7040059773fa5603035a3b7c8d610005d1e68df603025fcd8e1261000601165b66030361cd0bfb70800625e63b76010062b22f8d6100064fadc9d610006509e174610106602f36f60101690412d87040469b777b16030069d85adc60b026a055cdd601006a19c2b0610006a1dcc35602006e3ec0ab608006e54e5f6704047069edea608007069edea704007105b54e70800710ea5d66010071c8ccb56080072e552f86080072e7732f6080872e7732f7040072fb08cf6010073d281c47040075fbf8276090977642b8b6020277642b8b7080077bc20bb6030377bc20bb7040479e530436030279e5f771603007a09a481608007a959013704007b7c6fad602007feb2a4460200883d5b3360202885a507360101885a5073704008ab2330f60b018b48e220704008b725479708008beae69e704048bf6e779601018bf6e779704008c074b9b602008e35c3e7610008fc230c3602009310baac60901940385c66030294b484117040495094af47040496ed03077040097e9cdda6080897f18491603039b5a4cf5603009cfd4f9d704049f5e0cd560100a3a336c660302a65471ac61000a7de685f70400a824dff560300a828929860302a9012ac470808a902d55e70800a9c5888f60100a9e9981760200aa0304d170800aa17d2b860800ab5efd8260200abbc1a3c70400abf293bf60300ac6b137f60100ac76371160200ac766d2a61210acb3f2a860800ade954f960200af8d18d760808afb3379170808b15f5f3570400b1d8b95060303b25328bf60300b2be8b6370808b3ec224061200b501854660200b7221e3a60101b7221e3a70400b7e300cb60100b7e300cb70400b81b3aec70800b919010460101b9e9e37760200ba2289c861000bd6a5a5c60b01c1f38a9460200c1f9c62e61000c2f0472960301c2f0472970800c333752e70400c4a1364670800c6f857a170404c7f9786760301c808b48960200c8ce8bbb61800ca2ca75960302ca2ca75970800ca328e9261110ca328e9270400ccd678e760101ccf474e970800cd08e81f60808ce65511c70400ced8190060202cf54adca70404d0c647a960202d25cca3470c08d501de1a60202d67bde9a60901d6bbc4b170400d6f25db270400d7a8bd6260301d7e1e9f870404d8ae291860a00da7a880f70400daeafeca60302db2dc9e870404dc1567b960100dca61b1360800dcc7263e60a02dcfc551e61000dcfc551e70400dd8d492860300e188a9d860301e3b93ba360800e5021eba60200e5eb766670404e748519c60202e7b79cfd60800e8ebd0b360100e8ebd0b370400ea3fb60660800ea78211460101ecce4c7570404ee41da1c60800ee62f9f060300f046941970404f310933f61000f3ceae8270400f58a62e061000f58a62e070400f627dd7260200f7e95d3260303f994b75160100fa0ab7d160202fa34279960900fa71283f70c00fb813c6d61000fbe6e3f770800fbec4e7260301fbf814d970400fc1b6ce570400fca93e6a60202fdae953e60303fe261c3d60200fe66eca560101feed26be60300feee70e360302ff31f97060200"
    // 표 판 번호: 풀이 규칙이 바뀌면 올려서 예전 판에서 익힌 값을 버린다(GPT 검토 12/8 — 잘못 익힌 값이 계속 남는 문제)
    static let learnVersion = 4
    static let releaseZeros = 3
    static let btnRelease = 2   // 12/10(단추 전부·십자): Y 를 빨리 연타하면 두 번이 한 번(0.3~0.45초 누름)으로 합쳐지던 것 — 단추 뗌은 2꾸러미로
    var dmaskBase: [UInt32: UInt16] = [:], dmask: [UInt32: UInt16] = [:]                 // 십자: 칸별로 가능한 a(아래 4비트) 모음
    var bsignBase: [UInt64: (UInt8, UInt8)] = [:], bsign: [UInt64: (UInt8, UInt8)] = [:]   // 단추: 칸·바이트 → (아는 비트, 그중 a=1 인 비트)
    // 누르는 동안의 상태. 한 덩어리(segment) = 답이 바뀌지 않고 이어진 꾸러미들. 떼는 순간 덩어리가 끝까지 한 답이었을 때만 익힌다.
    var hatCands: Set<Int>? = nil, hatLast = 0, hatZeros = 0, hatSeg: [(UInt32, Int)] = [], hatSure = -1   // hatSure = 혼자서 답이 하나였던 마지막 꾸러미 자리
    var btnCands: [Int: Set<UInt8>] = [:], btnLast: [Int: UInt8] = [:], btnZeros: [Int: Int] = [:], btnSeg: [Int: [(UInt64, Int)]] = [:], btnSure: [Int: Int] = [:]
    var learnDirty = false, lastSave = Date()
    var lastKnown = Date.distantPast, lastNonNeutral = Date.distantPast
    var restCandidate: [UInt32: [UInt8]] = [:]
    var neutralSince: Date? = nil
    var conflicts = 0

    static func bkey(_ k: UInt32, _ bi: Int) -> UInt64 { return UInt64(k) << 8 | UInt64(bi) }

    func loadDecodeTables() {
        func hexBytes<C: Collection>(_ u: C) -> [UInt8] where C.Element == UInt8 {
            func nib(_ c: UInt8) -> UInt8 { return c >= 97 ? c - 87 : (c >= 65 ? c - 55 : c - 48) }
            let a = Array(u); var out: [UInt8] = []; var i = 0
            while i + 1 < a.count { out.append(nib(a[i]) << 4 | nib(a[i + 1])); i += 2 }
            return out
        }
        let dm = hexBytes(BLEPad.dmaskHex.utf8)
        var i = 0
        while i + 6 <= dm.count { dmaskBase[BLEPad.key(dm[i], dm[i + 1], dm[i + 2], dm[i + 3])] = UInt16(dm[i + 4]) << 8 | UInt16(dm[i + 5]); i += 6 }
        // bsign: 칸 8글자 + 바이트 1글자 + 아는 비트 2글자 + a 비트 2글자
        let u = [UInt8](BLEPad.bsignHex.utf8)
        i = 0
        while i + 13 <= u.count {
            let kb = hexBytes(u[i..<i + 8]), km = hexBytes(u[i + 9..<i + 13])
            bsignBase[BLEPad.bkey(BLEPad.key(kb[0], kb[1], kb[2], kb[3]), Int(u[i + 8]) - 48)] = (km[0], km[1])
            i += 13
        }
        dmask = dmaskBase; bsign = bsignBase
        // 판 번호는 init 맨 앞에서 이미 확인함. 저장값 0xFFFF·(0,0) = 「기본표를 버림」 표시(GPT 2차)
        let ud = UserDefaults.standard
        for (k, v) in (ud.dictionary(forKey: "arcade.blepad.dmask3") as? [String: Int]) ?? [:] { if let kk = UInt32(k, radix: 16) { dmask[kk] = UInt16(v & 0xFFFF) } }
        for (k, v) in (ud.dictionary(forKey: "arcade.blepad.bsign3") as? [String: Int]) ?? [:] { if let kk = UInt64(k, radix: 16) { bsign[kk] = (UInt8((v >> 8) & 0xFF), UInt8(v & 0xFF)) } }
        HIDProbe.add("패드 풀이표: 십자 \(dmask.count)칸 · 단추 \(bsign.count)칸 (판 \(BLEPad.learnVersion))")
        loadStick()
    }

    // 익힌 값 저장: 15초에 한 번 넘지 않게(앱이 뒤로 갈 때는 바로)
    func saveLearned(force: Bool = false) {
        guard learnDirty, force || Date().timeIntervalSince(lastSave) > 15 else { return }
        learnDirty = false; lastSave = Date()
        var a: [String: Int] = [:], b: [String: Int] = [:]
        for (k, v) in dmask where dmaskBase[k] != v && !(dmaskBase[k] == nil && v == 0xFFFF) { a[String(k, radix: 16)] = Int(v) }
        UserDefaults.standard.set(learned, forKey: "arcade.blepad.learn")
        for (k, v) in bsign {
            if let o = bsignBase[k], o == v { continue }
            if bsignBase[k] == nil && v == (0, 0) { continue }
            b[String(k, radix: 16)] = Int(v.0) << 8 | Int(v.1)
        }
        UserDefaults.standard.set(a, forKey: "arcade.blepad.dmask3")
        UserDefaults.standard.set(b, forKey: "arcade.blepad.bsign3")
        UserDefaults.standard.set(BLEPad.learnVersion, forKey: "arcade.blepad.learnVersion")
    }

    // 끊김·시간 초과 때: 누르던 상태를 버린다(익히지 않음)
    func resetDecode() {
        restCandidate = [:]; neutralSince = nil
        hatCands = nil; hatLast = 0; hatZeros = 0; hatSeg = []; hatSure = -1
        stickVal = [0, 0, 0, 0]; stickZeros = [0, 0, 0, 0]; stickOn = [0, 0, 0, 0]; stickCand = [0, 0, 0, 0]; stickRun = [0, 0, 0, 0]; backHits = [:]; backMiss = [:]
        btnCands = [:]; btnLast = [:]; btnZeros = [:]; btnSeg = [:]; btnSure = [:]
    }

    static func hatOf(_ d: Int, _ m: Int) -> Int { return ((d + m) & 0xFF) ^ m }
    func hatCandidates(_ ms: UInt16, _ d: Int) -> Set<Int> {
        var c = Set<Int>()
        for m in 0..<16 where ms & (1 << m) != 0 { let h = BLEPad.hatOf(d, m); if (1...8).contains(h) { c.insert(h) } }
        return c
    }

    // 덩어리가 끝났을 때(뗌): 처음부터 끝까지 한 방향이었으면 그 꾸러미들로 칸별 a 를 좁힌다
    func learnHatSegment() {
        defer { hatSeg = []; hatSure = -1 }
        guard let c = hatCands, c.count == 1, let hat = c.first, hatSure >= 0 else { return }
        for (k, d) in hatSeg.prefix(hatSure + 1) {
            let ms = dmask[k] ?? 0xFFFF
            var nm: UInt16 = 0
            for m in 0..<16 where ms & (1 << m) != 0 && BLEPad.hatOf(d, m) == hat { nm |= 1 << m }
            if nm != 0 && nm != ms { dmask[k] = nm; learnDirty = true }
        }
    }

    // 스틱(12/9 기록 3번 확인): 값 = 가만히 값 + (x XOR a) − a, x = 스틱값 XOR 0x80(가운데 0, ←·↑ 끝 −128, →·↓ 끝 +127).
    // ←·↑ 끝은 a 와 상관없이 늘 +128 차이로 온다. →·↓ 끝값으로 칸마다 a(아래 7비트 — 맨 윗비트는 결과에 영향 없음)를 「스틱 보정」 때 익힌다.
    // 같은 칸 a 는 연결이 바뀌어도 같았다(12/7 23:26 판과 12/8 16:34 판 겹친 29칸 중 28칸 일치).
    var stickA: [UInt64: (UInt64, UInt64)] = [:]
    var stickVotes: [UInt64: [UInt16]] = [:]
    var calibStickAxes = Set<Int>()
    var stickVal = [0, 0, 0, 0], stickZeros = [0, 0, 0, 0], stickOn = [0, 0, 0, 0]
    var stickFresh = [true, true, true, true], stickCand = [0, 0, 0, 0], stickRun = [0, 0, 0, 0]
    var backHits: [String: Int] = [:], backMiss: [String: Int] = [:]
    static func sx(_ d: Int, _ a: Int) -> Int { let x = ((d + a) & 0xFF) ^ a; return x > 127 ? x - 256 : x }
    static func has(_ m: (UInt64, UInt64), _ a: Int) -> Bool { return a < 64 ? (m.0 >> UInt64(a)) & 1 == 1 : (m.1 >> UInt64(a - 64)) & 1 == 1 }
    func decodeStick(_ k: UInt32, _ i: Int, _ d: Int) -> Int {
        stickFresh[i] = true
        // 노트20 기록(12/9, 같은 패드): 가만히 둔 왼쪽 스틱은 같은 칸끼리 원래 값 차이가 ±15 안쪽으로 흔들린다 → ±20 안쪽은 가운데로 본다
        let sd = d > 127 ? d - 256 : d
        if abs(sd) <= 20 && !calibStickAxes.contains(i) { stickVal[i] = 0; stickZeros[i] = BLEPad.releaseZeros; return 0 }
        // 누르는 중에도 「가만히」 꾸러미가 섞여 온다 → 3개 연속일 때만 가운데로
        if d == 0 { stickZeros[i] += 1; if stickZeros[i] >= BLEPad.releaseZeros { stickVal[i] = 0 }; return stickVal[i] }
        stickZeros[i] = 0
        let sk = BLEPad.bkey(k, i + 2)
        if calibStickAxes.contains(i) {
            var v = stickVotes[sk] ?? [UInt16](repeating: 0, count: 129)
            for a in 0..<128 where BLEPad.sx(d, a) >= 96 { v[a] += 1 }
            v[128] += 1
            stickVotes[sk] = v
            stickVal[i] = 127
            return 127
        }
        if let m = stickA[sk] {
            var xs: [Int] = []
            for a in 0..<128 where BLEPad.has(m, a) { xs.append(BLEPad.sx(d, a)) }
            if !xs.isEmpty { xs.sort(); stickVal[i] = xs[xs.count / 2]; return stickVal[i] }
        }
        stickFresh[i] = false   // 표에 없는 칸: 짐작하지 않고, 이 꾸러미는 스틱 판단에 넣지 않는다(12/9 — 앞 값을 다시 쓰던 것이 저절로 눌림의 한 원인)
        return stickVal[i]
    }
    // 보정 한 단계가 끝나면: 칸마다 가장 많이 맞은 a 들만 남기고, 앞에 익힌 것과 겹치면 겹친 것만
    func finishStickCalib() {
        for (sk, v) in stickVotes {
            let mx = v[0..<128].max() ?? 0
            guard mx > 0 else { continue }
            let need = max(1, Int(mx) - Int(mx) / 5)
            var m: (UInt64, UInt64) = (0, 0)
            for a in 0..<128 where Int(v[a]) >= need { if a < 64 { m.0 |= 1 << UInt64(a) } else { m.1 |= 1 << UInt64(a - 64) } }
            if let o = stickA[sk], (o.0 & m.0) | (o.1 & m.1) != 0 { m = (o.0 & m.0, o.1 & m.1) }
            stickA[sk] = m
        }
        stickVotes = [:]
        var out: [String: String] = [:]
        for (k, m) in stickA { out[String(k, radix: 16)] = String(format: "%016llx%016llx", m.0, m.1) }
        UserDefaults.standard.set(out, forKey: "arcade.blepad.stick1")
    }
    func loadStick() {
        for (k, v) in (UserDefaults.standard.dictionary(forKey: "arcade.blepad.stick1") as? [String: String]) ?? [:] {
            guard let kk = UInt64(k, radix: 16), v.count == 32, let a = UInt64(v.prefix(16), radix: 16), let b = UInt64(v.suffix(16), radix: 16) else { continue }
            stickA[kk] = (a, b)
        }
        HIDProbe.add("스틱 표: \(stickA.count)칸")
    }
    func stickSlots(_ i: Int) -> Int { return stickA.keys.filter { Int($0 & 0xFF) == i + 2 }.count + stickVotes.keys.filter { Int($0 & 0xFF) == i + 2 && stickA[$0] == nil }.count }

    // 십자 보정(12/8): 안내가 「이 방향을 누르고 계세요」일 때 정답을 알고 있으니, 오는 꾸러미마다 그 칸의 a 를 바로 정한다.
    // ← (7) 은 a 의 아래 세 비트, ↖ (8) 은 넷째 비트를 알려 준다. 표에 없는 칸 때문에 짧게 누를 때 방향을 못 가리던 문제(톡톡 누름) 해결용.
    var calibHat = 0
    func calibrate(_ k: UInt32, _ d: Int) {
        var nm: UInt16 = 0
        for m in 0..<16 where BLEPad.hatOf(d, m) == calibHat { nm |= 1 << m }
        guard nm != 0 else { return }
        let ms = dmask[k] ?? 0xFFFF
        let nw = ms & nm != 0 ? ms & nm : nm
        if nw != dmask[k] { dmask[k] = nw; learnDirty = true }
    }
    // 아래 세 비트가 정해진 칸 수(↖ 말고는 이것만 알면 방향이 하나로 나온다)
    func knownHatSlots() -> Int {
        var n = 0
        for (_, m) in dmask { var lo = Set<Int>(); for b in 0..<16 where m & (1 << b) != 0 { lo.insert(b & 7) }; if lo.count == 1 { n += 1 } }
        return n
    }
    func decodeHat(_ k: UInt32, _ d: Int) -> Int {
        if calibHat != 0 && d != 0 { calibrate(k, d) }
        if d == 0 {
            hatZeros += 1
            // 누르는 중에도 「안 누름」 꾸러미가 섞여 온다(12/8 기록: Y 는 2개 연속까지) → 3개 연속(약 90ms)일 때만 뗌
            if hatZeros >= BLEPad.btnRelease && hatCands != nil { learnHatSegment(); hatCands = nil; hatLast = 0 }
            return hatZeros >= BLEPad.btnRelease ? 0 : hatLast
        }
        hatZeros = 0
        var ms = dmask[k] ?? 0xFFFF
        var c = hatCandidates(ms, d)
        if c.isEmpty && ms != 0xFFFF {
            // 익힌 값과 모순 → 그 칸 익힌 값을 버리고 기본표(없으면 전부)로
            conflicts += 1
            ms = dmaskBase[k].flatMap { hatCandidates($0, d).isEmpty ? nil : $0 } ?? 0xFFFF
            dmask[k] = ms                     // 0xFFFF 도 저장해 「기본표 버림」이 다음 실행에도 남게
            learnDirty = true
            c = hatCandidates(ms, d)
            hatSeg = []; hatSure = -1; hatCands = nil   // 모순 난 덩어리는 익히지 않는다
        }
        guard !c.isEmpty else { return hatLast }
        if let h = hatCands, !h.intersection(c).isEmpty {
            hatCands = h.intersection(c)
            hatSeg.append((k, d))
        } else {
            // 앞 답과 맞지 않음 = 방향을 바꿨다. 바꾸기 전 덩어리는 끝 무렵 꾸러미가 새 방향일 수 있어 익히지 않고 버린다(GPT 검토 4)
            hatCands = c
            hatSeg = [(k, d)]
            hatSure = -1
        }
        if c.count == 1 { hatSure = hatSeg.count - 1 }
        let hold = hatCands ?? c
        // 답이 하나로 좁혀지면 그것, 아니면 앞 방향이 후보에 남아 있을 때만 유지, 그 밖에는 0(모름 — 추측하지 않음, GPT 검토 5)
        let hat = hold.count == 1 ? hold.first! : (hold.contains(hatLast) ? hatLast : 0)
        hatLast = hat
        return hat
    }

    // 단추 바이트 하나: d = Σ(누른 비트 × ±1), 부호는 그 칸 a 의 비트. 비교는 256 나머지로.
    func buttonCandidates(_ d: Int, _ valid: [UInt8], _ known: UInt8, _ neg: UInt8) -> [(UInt8, UInt8)] {
        var out: [(UInt8, UInt8)] = []
        let n = valid.count
        for sub in 0..<(1 << n) {
            var set: UInt8 = 0
            for i in 0..<n where sub & (1 << i) != 0 { set |= valid[i] }
            let unk = set & ~known
            var s2 = unk
            while true {
                let negs = (neg & known & set) | s2
                var sum = 0
                for i in 0..<8 { let bit = UInt8(1 << i); if set & bit != 0 { sum += (negs & bit != 0 ? -1 : 1) * Int(bit) } }
                if ((sum - d) % 256 + 256) % 256 == 0 { out.append((set, negs)) }
                if s2 == 0 { break }
                s2 = (s2 &- 1) & unk
            }
        }
        return out
    }

    func learnButtonSegment(_ bi: Int, _ valid: [UInt8]) {
        defer { btnSeg[bi] = []; btnSure[bi] = -1 }
        guard let c = btnCands[bi], c.count == 1, let on = c.first, on != 0, let sure = btnSure[bi], sure >= 0 else { return }
        for (sk, d) in (btnSeg[bi] ?? []).prefix(sure + 1) {
            let (known, neg) = bsign[sk] ?? (0, 0)
            let sols = buttonCandidates(d, valid, known, neg).filter { $0.0 == on }.map { $0.1 }
            guard let f = sols.first else { continue }
            // 모든 풀이가 같은 부호를 주는 비트만 익힌다(R 128 은 +128·−128 이 같은 바이트라 늘 빠짐, GPT 검토 9)
            var agree = on
            for s in sols { agree &= ~(s ^ f) }
            let nk = known | agree, nn = (neg & ~agree) | (f & agree)
            if nk != known || nn != neg { bsign[sk] = (nk, nn); learnDirty = true }
        }
    }

    func decodeButtons(_ k: UInt32, _ bi: Int, _ raw: Int, _ valid: [UInt8]) -> UInt8 {
        var d = ((raw % 256) + 256) % 256
        if d == 0 {
            btnZeros[bi, default: 0] += 1
            if btnZeros[bi, default: 0] >= BLEPad.btnRelease && btnCands[bi] != nil { learnButtonSegment(bi, valid); btnCands[bi] = nil; btnLast[bi] = 0 }
            return btnZeros[bi, default: 0] >= BLEPad.btnRelease ? 0 : (btnLast[bi] ?? 0)
        }
        if d > 127 { d -= 256 }
        btnZeros[bi] = 0
        let sk = BLEPad.bkey(k, bi)
        var (known, neg) = bsign[sk] ?? (0, 0)
        var cands = buttonCandidates(d, valid, known, neg)
        if cands.isEmpty && known != 0 {
            conflicts += 1
            if let base = bsignBase[sk], !buttonCandidates(d, valid, base.0, base.1).isEmpty { (known, neg) = base } else { (known, neg) = (0, 0) }
            bsign[sk] = (known, neg)          // (0,0) 도 저장해 「기본표 버림」이 남게
            learnDirty = true
            cands = buttonCandidates(d, valid, known, neg)
            btnSeg[bi] = []; btnSure[bi] = -1; btnCands[bi] = nil
        }
        let sets = Set(cands.map { $0.0 })
        guard !sets.isEmpty else { return btnLast[bi] ?? 0 }
        if let h = btnCands[bi], !h.intersection(sets).isEmpty {
            btnCands[bi] = h.intersection(sets)
            btnSeg[bi, default: []].append((sk, d))
        } else {
            btnCands[bi] = sets
            btnSeg[bi] = [(sk, d)]
            btnSure[bi] = -1
        }
        if sets.count == 1 { btnSure[bi] = (btnSeg[bi]?.count ?? 1) - 1 }
        let hold = btnCands[bi] ?? sets
        let last = btnLast[bi] ?? 0
        let on: UInt8
        if hold.count == 1 { on = hold.first! }
        else if hold.contains(last) { on = last }
        else {
            // 처음 누를 때 여러 답이 가능하면 단추 수가 가장 적은 것, 같으면 작은 값(늘 같은 답이 나오게)
            on = hold.min { ($0.nonzeroBitCount, $0) < ($1.nonzeroBitCount, $1) } ?? 0
        }
        btnLast[bi] = on
        return on
    }

    func apply(_ now: Set<String>) {
        guard now != held else { return }
        let down = now.subtracting(held), up = held.subtracting(now)
        held = now
        lastChange = Date()
        for n in down { emit(n, true) }
        for n in up { emit(n, false) }
        let raw = lastRaw.map { String(format: "%02X", $0) }.joined(separator: " ")
        if HIDProbe.view == nil { HIDProbe.add("패드 누름: " + (held.isEmpty ? "없음" : held.sorted().joined(separator: " ")) + " [" + raw + "]") }
        onState?("누름: " + (held.isEmpty ? "없음" : held.sorted().joined(separator: " ")) + "   [" + raw + "]")
    }

    // 오락실 화면
    static let arcadeMap: [String: PadButton] = ["A": .a, "B": .b, "X": .x, "Y": .y, "L": .lb, "R": .rb, "+": .menu,
                                                 "up": .up, "down": .down, "left": .left, "right": .right,
                                                 "rup": .zoomIn, "rdown": .zoomOut, "rleft": .rotL, "rright": .rotR]
    // 게임: 화면의 가상 패드(PVControllerViewController)를 대신 눌러 준다 — iCade 설정은 iOS 12 에서 앱을 꺼뜨려 쓰지 않는다(12/8)
    var dirs = Set<String>()
    var lastDir: JSDPadDirection = .none
    var pressedButtons: [String: JSButton] = [:]

    func emit(_ n: String, _ down: Bool) {
        if HIDProbe.view != nil { return }   // 시험 화면에서는 단추를 보내지 않는다(+ 가 화면을 닫던 것)
        if let t = ArcadePad.shared.target, let pb = BLEPad.arcadeMap[n] {
            if down { t.pad(pb); startRepeat(n, pb) } else if repeatName == n { stopRepeat() }
            return
        }
        if ArcadePad.shared.target != nil { return }
        if hotkey(n, down) { return }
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
            // 뗄 때 「.none」을 보내면 프로비넌스(SNES 등)는 아무것도 떼지 않는다(case .none: break) → 방향이 계속 눌린 채 남아
            // 핸들이 꺾인 채로 있고, 다시 눌러도 새로 누른 것으로 안 쳐서 캐릭터 고르기에서 칸이 안 넘어갔다(12/8). 직전 방향을 정확히 뗀다.
            if dir == .none { if lastDir != .none { d.dPad(pad, didRelease: lastDir) } } else { d.dPad(pad, didPress: dir) }
            lastDir = dir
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

    // 노트20 레트로아크와 같은 단축키(12/8 모딩 세션 회신 R-1208-2020-yv, 11/28 폰 설정 기준)
    //   − (셀렉트) 를 누른 채: R = 저장·불러오기 메뉴(게임 멈춤, 슬롯 고르고 저장/불러오기) · A 슬롯 − · Y 슬롯 + · ZR 누르는 동안 빨리(500%)
    //   ZL 되감기는 Provenance 에 없음 → 안내만 · + 와 − 같이 = 게임 끝내기 · − 누른 채 X = Provenance 메뉴
    //   바로 저장·바로 불러오기는 노트20처럼 없앰(대표 「계속 잘못 로딩되고 세이브 한다」 11/28)
    var consumed = Set<String>()
    var saveSlot = 0
    var saveMenu: ArcadeSaveMenu?
    static func emulatorVC() -> PVEmulatorViewController? {
        func walk(_ v: UIViewController?) -> PVEmulatorViewController? {
            guard let v = v else { return nil }
            if let e = v as? PVEmulatorViewController { return e }
            for c in v.children { if let f = walk(c) { return f } }
            return walk(v.presentedViewController)
        }
        return walk(UIApplication.shared.keyWindow?.rootViewController)
    }
    // 게임에 눌려 있던 것을 모두 뗀다(메뉴를 열 때 − 등이 눌린 채 남지 않게)
    func releaseGameInputs() {
        guard let vc = BLEPad.findControllerVC() else { return }
        let props = BLEPad.props(vc)
        if let bd = vc as? JSButtonDelegate { for (_, b) in pressedButtons { bd.buttonReleased(b) } }
        pressedButtons = [:]
        if let d = vc as? JSDPadDelegate, let pad = props["dPad"] as? JSDPad, lastDir != .none { d.dPad(pad, didRelease: lastDir) }
        lastDir = .none; dirs = []
        if let ss = vc as? StartSelectDelegate { ss.releaseStart(forPlayer: 0); ss.releaseSelect(forPlayer: 0) }
    }
    func openSaveMenu(_ e: PVEmulatorViewController) {
        guard saveMenu == nil else { return }
        releaseGameInputs()
        let m = ArcadeSaveMenu(emulator: e, slot: saveSlot)
        m.onClose = { [weak self] slot in self?.saveSlot = slot; self?.saveMenu = nil; self?.consumed.removeAll() }   // 메뉴 중 뗀 단추가 기록에 남아 나중 뗌을 삼키지 않게
        saveMenu = m
        m.open()
    }
    func hotkey(_ n: String, _ down: Bool) -> Bool {
        // 등 뒤 단추(12/9): L4 = 저장·불러오기 메뉴, R4 = 누르는 동안 빨리 감기. 게임 밖에서는 아무 일 안 함
        if n == "L4" || n == "R4" { return true }   // 기능 없음(12/9 대표 「따로 기능 부여하지 말아줘」)
        if !down, consumed.remove(n) != nil {
            if n == "ZR", let e = BLEPad.emulatorVC() { e.core.gameSpeed = .normal; BLEPad.toast(e, "보통 속도") }
            return true
        }
        guard down, let e = BLEPad.emulatorVC() else { return false }
        let sel = held.contains("-") && n != "-"
        if n == "+" && held.contains("-") || n == "-" && held.contains("+") {
            consumed.insert(n)
            BLEPad.toast(e, "게임을 끝냅니다")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { e.quit(optionallySave: true) }
            return true
        }
        guard sel else { return false }
        consumed.insert(n)
        switch n {
        case "R":
            consumed.insert("-")
            openSaveMenu(e)
        case "ZR": e.core.gameSpeed = GameSpeed(rawValue: 2) ?? .normal; BLEPad.toast(e, "빨리 감기 ▶\u{FE0E}▶\u{FE0E}")
        case "ZL": BLEPad.toast(e, "되감기는 이 에뮬에 없습니다")
        case "A": saveSlot = max(0, saveSlot - 1); BLEPad.toast(e, "상태 슬롯 \(saveSlot)")
        case "Y": saveSlot = min(9, saveSlot + 1); BLEPad.toast(e, "상태 슬롯 \(saveSlot)")
        case "X": BLEPad.pressMenu(e)
        default: consumed.remove(n); return false
        }
        return true
    }
    static func toast(_ e: UIViewController, _ t: String) {
        let l = UILabel()
        l.text = "  " + t + "  "
        l.font = UIFont.boldSystemFont(ofSize: 20)
        l.textColor = .white
        l.backgroundColor = UIColor(white: 0, alpha: 0.7)
        l.layer.cornerRadius = 10
        l.clipsToBounds = true
        l.sizeToFit()
        l.center = CGPoint(x: e.view.bounds.midX, y: 40)
        e.view.addSubview(l)
        UIView.animate(withDuration: 0.4, delay: 1.2, options: [], animations: { l.alpha = 0 }, completion: { _ in l.removeFromSuperview() })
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

final class ArcadeKeyCatcher: UIView, UIKeyInput {
    override var canBecomeFirstResponder: Bool { return true }
    var hasText: Bool { return false }
    func insertText(_ text: String) {
        let codes = text.unicodeScalars.map { String(format: "U+%04X", $0.value) }.joined(separator: " ")
        HIDProbe.add("키보드 글자 「\(text)」 \(codes)")
    }
    func deleteBackward() { HIDProbe.add("키보드 지우기(⌫)") }
    override var keyCommands: [UIKeyCommand]? {
        let keys = [UIKeyCommand.inputEscape, UIKeyCommand.inputUpArrow, UIKeyCommand.inputDownArrow, UIKeyCommand.inputLeftArrow, UIKeyCommand.inputRightArrow, "\t", "\r", " "]
        var list: [UIKeyCommand] = []
        for k in keys {
            for m: UIKeyModifierFlags in [[], .command, .alternate, .control, .shift] {
                list.append(UIKeyCommand(input: k, modifierFlags: m, action: #selector(key(_:))))
            }
        }
        return list
    }
    @objc func key(_ c: UIKeyCommand) {
        let names = [UIKeyCommand.inputEscape: "Esc", UIKeyCommand.inputUpArrow: "↑", UIKeyCommand.inputDownArrow: "↓", UIKeyCommand.inputLeftArrow: "←", UIKeyCommand.inputRightArrow: "→", "\t": "Tab", "\r": "Enter", " ": "Space"]
        HIDProbe.add("키보드 키 \(names[c.input ?? ""] ?? (c.input ?? "?")) 조합 \(c.modifierFlags.rawValue)")
    }
    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        HIDProbe.add("누름(press) 종류 " + presses.map { String($0.type.rawValue) }.joined(separator: ","))
        super.pressesBegan(presses, with: event)
    }
}

final class ArcadeHIDTestViewController: UIViewController {
    let text = UITextView()
    let guide = UILabel()
    var steps: [String] = []
    var stepTimer: Timer?

    // 십자 보정: ← 2분, ↖ 1분. 누르고 있는 동안 남은 시간과 「알아낸 칸 수」를 보여 준다.
    func runHatCalib() {
        stepTimer?.invalidate()
        let plan: [(String, Int, Int)] = [("아무것도 누르지 마세요", 0, 3), ("십자 ← 를 계속 누르고 계세요", 7, 120), ("놓으세요", 0, 3), ("십자 ↖ (왼쪽 위 대각선) 를 계속 누르고 계세요", 8, 60), ("놓으세요", 0, 3)]
        var idx = -1, left = 0
        let pad = BLEPad.shared
        func step() {
            idx += 1
            guard idx < plan.count else {
                pad.calibHat = 0; pad.saveLearned(force: true); BLEProbe.shared.mark("끝 — 십자 보정 저장")
                guide.text = "끝 — 십자 표 \(pad.knownHatSlots())칸 저장했습니다"; guide.textColor = .white
                stepTimer?.invalidate(); return
            }
            left = plan[idx].2
            pad.calibHat = plan[idx].1
            BLEProbe.shared.mark(plan[idx].0 + (plan[idx].1 != 0 ? " 누르고 계세요(보정)" : ""))
        }
        step()
        stepTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if left <= 0 { step() } else { left -= 1 }
            guard idx < plan.count else { return }
            self.guide.text = plan[idx].0 + "  · \(left)초 · 십자 표 \(pad.knownHatSlots())/1105칸"
            self.guide.textColor = plan[idx].1 != 0 ? ArcadeLayout.green : .white
        }
    }

    // 스틱 보정(12/9): 두 스틱을 함께 → 끝까지 90초, ↓ 끝까지 90초. ←·↑ 는 보정 없이 풀린다.
    func runStickCalib() {
        stepTimer?.invalidate()
        let plan: [(String, Set<Int>, Int)] = [("아무것도 누르지 마세요", [], 3), ("두 스틱을 모두 → (오른쪽) 끝까지 밀고 계세요", [0, 2], 90), ("놓으세요", [], 3),
                                              ("두 스틱을 모두 ↓ (아래) 끝까지 밀고 계세요", [1, 3], 90), ("놓으세요", [], 3)]
        var idx = -1, left = 0
        let pad = BLEPad.shared
        func step() {
            if idx >= 0 && !plan[idx].1.isEmpty { pad.calibStickAxes = []; pad.finishStickCalib() }
            idx += 1
            guard idx < plan.count else {
                BLEProbe.shared.mark("끝 — 스틱 보정 저장")
                guide.text = "끝 — 스틱 표 \(pad.stickA.count)칸 저장했습니다"; guide.textColor = .white
                stepTimer?.invalidate(); return
            }
            left = plan[idx].2
            pad.calibStickAxes = plan[idx].1
            BLEProbe.shared.mark(plan[idx].0 + (plan[idx].1.isEmpty ? "" : " (스틱 보정)"))
        }
        step()
        stepTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if left <= 0 { step() } else { left -= 1 }
            guard idx < plan.count else { return }
            let ax = Array(plan[idx].1).sorted()
            let cnt = ax.isEmpty ? "" : "  · 왼쪽 \(pad.stickSlots(ax[0]))칸 · 오른쪽 \(pad.stickSlots(ax[1]))칸"
            self.guide.text = plan[idx].0 + "  · \(left)초" + cnt
            self.guide.textColor = plan[idx].1.isEmpty ? .white : ArcadeLayout.green
        }
    }

    func runVibeTest() {
        stepTimer?.invalidate()
        var i = 0
        let n = BLEProbe.vibeTries.count
        func one() {
            guard i < n else { guide.text = "진동 시험 끝 — 떨린 번호를 알려 주세요"; guide.textColor = .white; stepTimer?.invalidate(); return }
            BLEProbe.shared.mark("진동 시험 \(i + 1)")
            BLEProbe.shared.vibe(i)
            guide.text = "진동 시험 \(i + 1) / \(n) — 패드가 떨리면 이 번호를 기억해 주세요"; guide.textColor = ArcadeLayout.gold
            i += 1
        }
        one()
        stepTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { _ in one() }
    }

    func runGuide() {
        let keys = ["A", "B", "X", "Y", "십자 ↑", "십자 ↓", "십자 ←", "십자 →", "십자 ↗", "십자 ↘", "십자 ↙", "십자 ↖", "L", "R", "L4(뒤 왼쪽)", "R4(뒤 오른쪽)", "B+R 같이", "B+십자 → 같이", "ZL(L2)", "ZR(R2)", "+", "−",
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
    // 키보드로 오는 단추(G-touch 의 L·+·캡처·C 추정) 기록 — 12/8
    let keyCatcher = ArcadeKeyCatcher(frame: .zero)
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        view.addSubview(keyCatcher)
        keyCatcher.becomeFirstResponder()
        HIDProbe.add("키보드 입력 받기 켬(첫 응답자 \(keyCatcher.isFirstResponder))")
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
        let titles = ["닫기", "숨은 기기 찾기", "찾기 멈춤", "저장", "BLE 찾기", "단추 안내 시작", "십자 보정(3분)", "스틱 보정(3분)", "진동 시험"]
        for (i, t) in titles.enumerated() {
            let b = UIButton(type: .system)
            b.frame = CGRect(x: 4 + CGFloat(i) * 113, y: 16, width: 109, height: 44)
            b.setTitle(t, for: .normal)
            b.titleLabel?.font = UIFont.boldSystemFont(ofSize: 15)
            b.titleLabel?.adjustsFontSizeToFitWidth = true
            b.backgroundColor = ArcadeUI.idle
            b.setTitleColor(.white, for: .normal)
            b.layer.cornerRadius = 14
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
        case 0: stepTimer?.invalidate(); BLEPad.shared.calibHat = 0; if !BLEPad.shared.calibStickAxes.isEmpty { BLEPad.shared.calibStickAxes = []; BLEPad.shared.finishStickCalib() }; BLEPad.shared.saveLearned(force: true); BLEProbe.shared.flush(force: true); HIDProbe.scan(false); BLEProbe.shared.stop(); HIDProbe.save(); HIDProbe.view = nil; dismiss(animated: true, completion: nil)
        case 4: BLEProbe.shared.start()
        case 5: runGuide()
        case 6: runHatCalib()
        case 7: runStickCalib()
        case 8: runVibeTest()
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
        ArcadeUI.styleCard(panel)
        addSubview(panel)
        self.panel = panel
        let t = UILabel(frame: CGRect(x: 20, y: 18, width: panel.bounds.width - 40, height: 70))
        t.text = title
        t.numberOfLines = 2
        t.textAlignment = .center
        ArcadeUI.styleTitle(t)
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
        let hint = UILabel(frame: CGRect(x: 28, y: 206, width: panel.bounds.width - 56, height: 30))
        hint.textAlignment = .center
        hint.textColor = ArcadeUI.sub
        hint.font = UIFont.systemFont(ofSize: 15)
        panel.addSubview(hint)
        let bar = ArcadeHintBar(frame: hint.frame)
        panel.addSubview(bar)
        ArcadeUI.hint(bar, hint, pad: [("◀\u{FE0E}▶\u{FE0E}", "고르기"), (padNames?.0 ?? "A", "시작")], back: "닫기", touch: "누르면 시작 · 바깥을 누르면 닫기")
        paint()
    }
    required init?(coder: NSCoder) { fatalError() }

    func paint() {
        for (i, b) in buttons.enumerated() {
            ArcadeUI.paint(b, on: i == focus)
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
        // 게임을 띄우려고 오락실을 닫은 직후엔 다시 띄우지 않는다(이게 에뮬 화면을 막아 선택 화면으로 돌아오던 원인, 12/8)
        if Date() < ArcadeShown.holdUntil { HIDProbe.add("오락실 다시 띄우기 보류(게임 띄우는 중)"); return }
        let vc = ArcadeViewController()
        vc.library = self
        vc.modalPresentationStyle = .fullScreen
        present(vc, animated: false, completion: { ArcadeCover.remove() })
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
        // 팩을 꽂으면 「Save State Detected」 묻지 않고 늘 처음부터(12/8 대표 「무조건 리스타트로」)
        if PVSettingsModel.shared.askToAutoLoad { PVSettingsModel.shared.askToAutoLoad = false }
        if PVSettingsModel.shared.autoLoadSaves { PVSettingsModel.shared.autoLoadSaves = false }
        let b = UIBarButtonItem(title: "🕹 오락실", style: .plain, target: self, action: #selector(showArcade))
        navigationItem.rightBarButtonItems = (navigationItem.rightBarButtonItems ?? []) + [b]
    }
}

// 게임 중 목록 화면을 덮는 그림. 게임이 끝나 목록이 드러나도 오락실 모습이 보이고, 오락실이 다시 뜨면 걷는다.
enum ArcadeCover {
    static weak var view: UIView?
    static var since = Date()
    static func put(on lib: UIViewController, from: UIView) {
        remove()
        let r = UIGraphicsImageRenderer(bounds: from.bounds)
        let img = r.image { _ in _ = from.drawHierarchy(in: from.bounds, afterScreenUpdates: false) }
        guard let host = lib.navigationController?.view ?? lib.view else { return }
        let v = UIImageView(image: img)
        v.backgroundColor = .black
        v.contentMode = .scaleAspectFill
        v.frame = host.bounds
        v.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        v.isUserInteractionEnabled = true      // 덮인 동안 원래 목록을 잘못 누르지 않게
        host.addSubview(v)
        view = v
        since = Date()
    }
    static func remove() { view?.removeFromSuperview(); view = nil }
    // 안전장치: 게임도 오락실도 안 뜬 채 10초가 지나면(게임 실패 등) 걷어 원래 목록이 보이게
    static func check(inGame: Bool) {
        guard let v = view else { return }
        if inGame { since = Date(); return }
        var top = v.window?.rootViewController
        while let p = top?.presentedViewController { top = p }
        if top is UIAlertController { remove(); return }
        if Date().timeIntervalSince(since) > 10 { remove() }
    }
}

enum ArcadeShown {
    static var original = false; static var holdUntil = Date.distantPast
    // 게임을 끝내고 오락실이 다시 뜰 때 하던 팩(기종·게임)에서 시작(12/9 대표)
    static var lastSys: String? { get { return UserDefaults.standard.string(forKey: "arcade.last.sys") } set { UserDefaults.standard.set(newValue, forKey: "arcade.last.sys") } }
    static var lastMD5: String? { get { return UserDefaults.standard.string(forKey: "arcade.last.md5") } set { UserDefaults.standard.set(newValue, forKey: "arcade.last.md5") } }
    static var resume = true
}

// 오락실을 닫고 에뮬이 뜰 때까지 사이에 프로비넌스 목록이 비치지 않게 덮는 창(12/8 대표 「미관상 안 좋다」)
enum ArcadeCurtain {
    static var window: UIWindow?
    static func show(_ from: UIView) {
        guard let snap = from.snapshotView(afterScreenUpdates: false) else { return }
        let w = UIWindow(frame: UIScreen.main.bounds)
        w.windowLevel = UIWindow.Level.alert + 1
        let vc = UIViewController()
        vc.view.backgroundColor = .black
        snap.frame = vc.view.bounds
        snap.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        vc.view.addSubview(snap)
        w.rootViewController = vc
        w.isUserInteractionEnabled = false
        window?.isHidden = true
        w.isHidden = false
        window = w
        let started = Date()
        // 에뮬 화면이 뜨면(띄운 화면·자식 화면 모두 찾음) 0.5초 뒤, 알림 창이 뜨면 바로, 6초가 지나면 무조건 걷는다(GPT 검토 13)
        func scan() -> (emu: Bool, alert: Bool) {
            var emu = false, alert = false
            func walk(_ c: UIViewController) {
                let n = String(describing: type(of: c))
                if n.contains("EmulatorViewController") { emu = true }
                if c is UIAlertController || n.contains("Alert") { alert = true }
                c.children.forEach(walk)
                if let p = c.presentedViewController { walk(p) }
            }
            if let r = UIApplication.shared.delegate?.window??.rootViewController { walk(r) }
            return (emu, alert)
        }
        var emuAt: Date? = nil
        func poll() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                guard window === w else { return }
                let st = scan()
                if st.emu && emuAt == nil { emuAt = Date() }
                if st.alert || Date().timeIntervalSince(started) > 6 || (emuAt.map { Date().timeIntervalSince($0) > 0.5 } ?? false) { hide(w) }
                else { poll() }
            }
        }
        poll()
    }
    static func hide(_ w: UIWindow) {
        guard window === w else { return }
        UIView.animate(withDuration: 0.3, animations: { w.alpha = 0 }, completion: { _ in w.isHidden = true; if window === w { window = nil } })
    }
}

// 저장·불러오기 메뉴(노트20 레트로아크 빠른 메뉴 「상태 저장」과 같게: 상태 슬롯 ◀\u{FE0E}▶\u{FE0E} · 상태 저장 · 상태 불러오기, 12/8 대표)
// 프로비넌스엔 번호 칸이 없어서, 게임마다 「슬롯 번호 → 저장 id」 를 따로 기억한다. 같은 슬롯에 다시 저장하면 그 슬롯의 예전 저장은 지운다(덮어쓰기).
final class ArcadeSaveMenu: UIView, ArcadePadTarget {
    let e: PVEmulatorViewController
    var slot: Int
    var row = 1
    var onClose: ((Int) -> Void)?
    let card = UIView(), title = UILabel(), shot = UIImageView(), info = UILabel()
    var rows: [UILabel] = []
    let items = ["상태 슬롯", "상태 저장", "상태 불러오기", "게임으로 돌아가기"]
    var busy = false
    init(emulator: PVEmulatorViewController, slot: Int) {
        e = emulator; self.slot = slot
        super.init(frame: emulator.view.bounds)
    }
    required init?(coder: NSCoder) { fatalError() }
    var mapKey: String { return "arcade.slots." + e.game.md5Hash.uppercased() }
    func state(_ n: Int) -> PVSaveState? {
        guard let id = (UserDefaults.standard.dictionary(forKey: mapKey) as? [String: String])?[String(n)] else { return nil }
        return e.game.saveStates.filter("id == %@", id).first
    }
    func setState(_ n: Int, _ id: String) {
        var m = (UserDefaults.standard.dictionary(forKey: mapKey) as? [String: String]) ?? [:]
        m[String(n)] = id
        UserDefaults.standard.set(m, forKey: mapKey)
    }
    func open() {
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        backgroundColor = UIColor(white: 0, alpha: 0.6)
        e.core.setPauseEmulation(true)
        let w: CGFloat = 640, h: CGFloat = 330
        card.frame = CGRect(x: (bounds.width - w) / 2, y: (bounds.height - h) / 2, width: w, height: h)
        card.autoresizingMask = [.flexibleLeftMargin, .flexibleRightMargin, .flexibleTopMargin, .flexibleBottomMargin]
        ArcadeUI.styleCard(card)
        addSubview(card)
        title.text = "상태 저장 / 불러오기"
        ArcadeUI.styleTitle(title)
        title.frame = CGRect(x: 24, y: 16, width: 360, height: 32)
        card.addSubview(title)
        for (i, _) in items.enumerated() {
            let l = UILabel()
            l.font = UIFont.boldSystemFont(ofSize: 20)
            l.frame = CGRect(x: 24, y: 62 + CGFloat(i) * 52, width: 300, height: 44)
            l.layer.cornerRadius = 12
            l.clipsToBounds = true
            card.addSubview(l)
            rows.append(l)
        }
        shot.frame = CGRect(x: 344, y: 64, width: 272, height: 204)
        shot.contentMode = .scaleAspectFit      // 비율 그대로(한쪽만 늘리지 않음)
        shot.backgroundColor = .black
        shot.layer.cornerRadius = 8
        shot.clipsToBounds = true
        card.addSubview(shot)
        info.frame = CGRect(x: 344, y: 272, width: 272, height: 24)
        info.font = UIFont.systemFont(ofSize: 15)
        info.textColor = UIColor(white: 0.8, alpha: 1)
        info.textAlignment = .center
        card.addSubview(info)
        let hint = UILabel(frame: CGRect(x: 24, y: h - 40, width: w - 48, height: 30))
        let p = ArcadePad.shared
        hint.font = UIFont.systemFont(ofSize: 15)
        hint.textColor = ArcadeUI.sub
        card.addSubview(hint)
        let bar = ArcadeHintBar(frame: hint.frame)
        card.addSubview(bar)
        bar.isHidden = true; hint.isHidden = true
        if p.connected { bar.isHidden = false; bar.set(left: (p.name("b"), "돌아가기"), right: [("▲▼", "고르기"), ("◀\u{FE0E}▶\u{FE0E}", "슬롯"), (p.name("a"), "확인")]) }
        e.view.addSubview(self)
        ArcadePad.shared.target = self
        refresh()
    }
    func refresh() {
        for (i, l) in rows.enumerated() {
            l.text = "  " + (i == 0 ? "상태 슬롯   ◀\u{FE0E}  \(slot)  ▶\u{FE0E}" : items[i])
            ArcadeUI.paint(l, on: i == row)
        }
        if let st = state(slot) {
            shot.image = st.image.flatMap { UIImage(contentsOfFile: $0.url.path) }
            let f = DateFormatter(); f.dateFormat = "M월 d일 HH:mm"
            info.text = "슬롯 \(slot) · " + f.string(from: st.date)
        } else {
            shot.image = nil
            info.text = "슬롯 \(slot) · 비어 있음"
        }
    }
    func close(resume: Bool = true) {
        if ArcadePad.shared.target === self { ArcadePad.shared.target = nil }
        removeFromSuperview()
        if resume { e.core.setPauseEmulation(false) }
        onClose?(slot)
    }
    func pad(_ b: PadButton) {
        guard !busy else { return }
        switch b {
        case .up: row = (row + rows.count - 1) % rows.count; refresh()
        case .down: row = (row + 1) % rows.count; refresh()
        case .left: slot = max(0, slot - 1); refresh()
        case .right: slot = min(9, slot + 1); refresh()
        case .b, .menu: close()
        case .a:
            switch row {
            case 1: save()
            case 2: load()
            case 3: close()
            default: break
            }
        default: break
        }
    }
    func save() {
        busy = true
        let n = slot
        let old = state(n)
        // 메뉴가 찍히지 않게 잠깐 숨기고 게임 화면을 찍는다
        isHidden = true
        let pic = e.captureScreenshot()
        isHidden = false
        e.createNewSaveState(auto: false, screenshot: pic) { [weak self] r in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.busy = false
                guard case .success = r, let st = self.e.game.saveStates.sorted(byKeyPath: "date", ascending: false).first(where: { !$0.isAutosave }) else {
                    BLEPad.toast(self.e, "저장 못 함"); return
                }
                if let o = old, o.id != st.id { try? PVSaveState.delete(o) }
                self.setState(n, st.id)
                self.close()
                BLEPad.toast(self.e, "슬롯 \(n)에 저장했습니다")
            }
        }
    }
    func load() {
        guard let st = state(slot) else { BLEPad.toast(e, "슬롯 \(slot) 비어 있음"); return }
        let n = slot
        close(resume: false)
        e.loadSaveState(st)       // 불러오면 프로비넌스가 게임을 다시 돌린다
        BLEPad.toast(e, "슬롯 \(n)에서 불러왔습니다")
    }
}

// 노트20 안내 줄의 흰 단추 표시(글자 하나 = 원, 여러 글자 = 알약)
final class ArcadeBadge: UILabel {
    var dark = false { didSet { backgroundColor = dark ? .black : .white; textColor = dark ? .white : .black } }
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .white
        textColor = .black
        font = UIFont.boldSystemFont(ofSize: 15)
        textAlignment = .center
        clipsToBounds = true
    }
    required init?(coder: NSCoder) { fatalError() }
    override func sizeThatFits(_ size: CGSize) -> CGSize {
        let t = super.sizeThatFits(size)
        let h: CGFloat = 28
        return CGSize(width: max(h, t.width + ((text ?? "").count > 1 ? 22 : 0)), height: h)
    }
    override func layoutSubviews() { super.layoutSubviews(); layer.cornerRadius = bounds.height / 2 }
    // 시작 단추 안 검은 원 「A」: 따로 얹지 않고 단추 그림으로 넣어 글자와 함께 가운데 정렬(12/9 대표 「원이랑 정렬도 안맞고」)
    static func image(_ t: String, _ d: CGFloat = 32) -> UIImage {
        let f = UIFont.systemFont(ofSize: d * 0.66, weight: .black)
        let s = NSAttributedString(string: t, attributes: [.font: f, .foregroundColor: UIColor.white])
        let ts = s.size()
        let w = max(d, ceil(ts.width) + 14)
        return UIGraphicsImageRenderer(size: CGSize(width: w, height: d)).image { _ in
            UIColor.black.setFill()
            UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: w, height: d), cornerRadius: d / 2).fill()
            s.draw(at: CGPoint(x: (w - ts.width) / 2, y: (d - ts.height) / 2))
        }.withRenderingMode(.alwaysOriginal)
    }
    static func setPlay(_ b: UIButton, _ key: String?) {
        b.titleLabel?.font = UIFont.boldSystemFont(ofSize: 22)
        if let k = key {
            b.setImage(ArcadeBadge.image(k), for: .normal)
            b.setTitle("시작", for: .normal)
            b.imageEdgeInsets = UIEdgeInsets(top: 0, left: -5, bottom: 0, right: 5)
            b.titleEdgeInsets = UIEdgeInsets(top: 0, left: 5, bottom: 0, right: -5)
        } else {
            b.setImage(nil, for: .normal)
            b.setTitle("▶\u{FE0E}  시작", for: .normal)
            b.imageEdgeInsets = .zero; b.titleEdgeInsets = .zero
        }
    }
}

final class ArcadeHintBar: UIView {
    private var views: [(ArcadeBadge, UILabel)] = []
    private var leftCount = 0
    func set(left: (String, String), right: [(String, String)]) {
        views.forEach { $0.0.removeFromSuperview(); $0.1.removeFromSuperview() }
        views = []
        for (k, t) in [left] + right {
            let b = ArcadeBadge()
            b.text = k
            if k == "☰" { b.font = UIFont.boldSystemFont(ofSize: 18) }
            let l = UILabel()
            l.text = t
            l.font = UIFont.systemFont(ofSize: 16)
            l.textColor = UIColor(white: 0.82, alpha: 1)
            addSubview(b); addSubview(l)
            views.append((b, l))
        }
        leftCount = 1
        setNeedsLayout()
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        let h = bounds.height
        func place(_ pair: (ArcadeBadge, UILabel), x: CGFloat) -> CGFloat {
            let bs = pair.0.sizeThatFits(.zero)
            let bw = pair.0.text == "☰" || pair.0.text == "◀\u{FE0E}▶\u{FE0E}" ? max(bs.width, 44) : bs.width
            pair.0.frame = CGRect(x: x, y: (h - 28) / 2, width: bw, height: 28)
            pair.1.sizeToFit()
            pair.1.frame = CGRect(x: x + bw + 8, y: (h - pair.1.bounds.height) / 2, width: pair.1.bounds.width, height: pair.1.bounds.height)
            return bw + 8 + pair.1.bounds.width
        }
        guard !views.isEmpty else { return }
        views.forEach { $0.0.isHidden = false; $0.1.isHidden = false; $0.1.font = UIFont.systemFont(ofSize: 16) }
        let leftW = place(views[0], x: 0) + 30
        var gap: CGFloat = 30
        var widths: [CGFloat] = views.dropFirst().map { place($0, x: 0) }
        func total() -> CGFloat { return widths.reduce(0, +) + gap * CGFloat(max(widths.count - 1, 0)) }
        if total() > bounds.width - leftW {
            gap = 16
            for p in views.dropFirst() { p.1.font = UIFont.systemFont(ofSize: 14) }
            widths = views.dropFirst().map { place($0, x: 0) }
        }
        var shown = widths.count
        while shown > 0 && widths.prefix(shown).reduce(0, +) + gap * CGFloat(shown - 1) > bounds.width - leftW { shown -= 1 }
        var x = bounds.width
        for (i, p) in views.dropFirst().enumerated().reversed() {
            if i >= shown { p.0.isHidden = true; p.1.isHidden = true; continue }
            x -= widths[i]
            _ = place(p, x: x)
            x -= gap
        }
    }
}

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

// MARK: - 세이브 동기화 바탕(EMUSYNC1 손님) — 통신·지문. 맥에서도 시험할 수 있게 UIKit 을 쓰지 않는다(12/9 말끔이 v2.24)
// 규칙 원본: 드라이브 23_스마트폰모딩/아이패드미니2/98_AI저장소/2026-12/261209_스마트폰모딩_기기세이브동기화_규칙.md

enum ArcadeMD5 {
    static let s: [UInt32] = [7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22,
                              5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20,
                              4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23,
                              6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21]
    static let k: [UInt32] = (0..<64).map { UInt32(abs(sin(Double($0 + 1))) * 4294967296.0) }

    static func hex(_ data: Data) -> String {
        var a0: UInt32 = 0x67452301, b0: UInt32 = 0xefcdab89, c0: UInt32 = 0x98badcfe, d0: UInt32 = 0x10325476
        var msg = [UInt8](data)
        let bits = UInt64(msg.count) &* 8
        msg.append(0x80)
        while msg.count % 64 != 56 { msg.append(0) }
        for i in 0..<8 { msg.append(UInt8(truncatingIfNeeded: bits >> UInt64(8 * i))) }
        var m = [UInt32](repeating: 0, count: 16)
        var chunk = 0
        while chunk < msg.count {
            for i in 0..<16 {
                let j = chunk + i * 4
                m[i] = UInt32(msg[j]) | (UInt32(msg[j + 1]) << 8) | (UInt32(msg[j + 2]) << 16) | (UInt32(msg[j + 3]) << 24)
            }
            var a = a0, b = b0, c = c0, d = d0
            for i in 0..<64 {
                var f: UInt32
                var g: Int
                switch i {
                case 0..<16: f = (b & c) | (~b & d); g = i
                case 16..<32: f = (d & b) | (~d & c); g = (5 * i + 1) % 16
                case 32..<48: f = b ^ c ^ d; g = (3 * i + 5) % 16
                default: f = c ^ (b | ~d); g = (7 * i) % 16
                }
                f = f &+ a &+ k[i] &+ m[g]
                a = d; d = c; c = b
                b = b &+ ((f << s[i]) | (f >> (32 - s[i])))
            }
            a0 = a0 &+ a; b0 = b0 &+ b; c0 = c0 &+ c; d0 = d0 &+ d
            chunk += 64
        }
        var out = ""
        for v in [a0, b0, c0, d0] {
            for i in 0..<4 { out += String(format: "%02x", Int((v >> UInt32(8 * i)) & 0xff)) }
        }
        return out
    }

    // 규칙 4절: 끝의 0xFF 를 모두 뗀 나머지의 md5. 빈 세이브 = 0바이트이거나 전부 0xFF
    static func trimmed(_ d: Data) -> Data {
        var n = d.count
        while n > 0 && d[d.startIndex + n - 1] == 0xFF { n -= 1 }
        return d.prefix(n)
    }
    static func save(_ d: Data) -> (md5: String, empty: Bool) {
        let t = trimmed(d)
        return (hex(t), t.isEmpty)
    }
}

struct EmuReply {
    let status: Int
    let headers: [String: String]
    let body: Data
    var text: String { return String(data: body, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "" }
}

enum EmuNet {
    static let port: UInt16 = 47401

    static func sockaddrFor(_ host: String, _ port: UInt16) -> sockaddr_in? {
        var a = sockaddr_in()
        a.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        a.sin_family = sa_family_t(AF_INET)
        a.sin_port = port.bigEndian
        guard inet_pton(AF_INET, host, &a.sin_addr) == 1 else { return nil }
        return a
    }

    static func setTimeout(_ fd: Int32, _ sec: Double) {
        var tv = timeval(tv_sec: Int(sec), tv_usec: Int32((sec - Double(Int(sec))) * 1_000_000))
        setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))
        setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))
    }

    // 연결 시간 제한(ms) 안에 붙으면 fd, 아니면 nil
    static func connectTCP(_ host: String, _ port: UInt16, timeoutMs: Int32) -> Int32? {
        guard var addr = sockaddrFor(host, port) else { return nil }
        let fd = socket(AF_INET, SOCK_STREAM, 0)
        guard fd >= 0 else { return nil }
        var on: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &on, socklen_t(MemoryLayout<Int32>.size))
        let fl = fcntl(fd, F_GETFL, 0)
        _ = fcntl(fd, F_SETFL, fl | O_NONBLOCK)
        let r = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.connect(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
        }
        if r != 0 {
            guard errno == EINPROGRESS else { Darwin.close(fd); return nil }
            var p = pollfd(fd: fd, events: Int16(POLLOUT), revents: 0)
            guard Darwin.poll(&p, 1, timeoutMs) == 1 else { Darwin.close(fd); return nil }
            var err: Int32 = 0
            var len = socklen_t(MemoryLayout<Int32>.size)
            getsockopt(fd, SOL_SOCKET, SO_ERROR, &err, &len)
            guard err == 0 else { Darwin.close(fd); return nil }
        }
        _ = fcntl(fd, F_SETFL, fl & ~O_NONBLOCK)
        return fd
    }

    static func enc(_ s: String) -> String {
        var ok = CharacterSet.alphanumerics
        ok.insert(charactersIn: "-._~")
        return s.addingPercentEncoding(withAllowedCharacters: ok) ?? s
    }

    // HTTP/1.0 한 번(요청마다 연결 하나). 연결 4초·읽기 20초. 실패 = 한국어 한 줄
    static func http(_ host: String, _ port: UInt16, _ method: String, _ path: String, code: String?, body: Data? = nil) -> Swift.Result<EmuReply, EmuError> {
        guard let fd = connectTCP(host, port, timeoutMs: 4000) else { return .failure(EmuError("\(host) 에 연결 못 함")) }
        defer { Darwin.close(fd) }
        setTimeout(fd, 20)
        var head = "\(method) \(path) HTTP/1.0\r\nHost: \(host):\(port)\r\nConnection: close\r\n"
        if let c = code { head += "X-Code: \(c)\r\n" }
        if let b = body { head += "Content-Type: application/octet-stream\r\nContent-Length: \(b.count)\r\n" }
        head += "\r\n"
        var out = Data(head.utf8)
        if let b = body { out.append(b) }
        var sent = 0
        while sent < out.count {
            let n = out.withUnsafeBytes { (p: UnsafeRawBufferPointer) -> Int in
                Darwin.send(fd, p.baseAddress!.advanced(by: sent), out.count - sent, 0)
            }
            if n <= 0 { return .failure(EmuError("보내다 끊김")) }
            sent += n
        }
        var got = Data()
        var buf = [UInt8](repeating: 0, count: 65536)
        while true {
            let n = Darwin.recv(fd, &buf, buf.count, 0)
            if n < 0 { return .failure(EmuError("받다 끊김(시간 초과)")) }
            if n == 0 { break }
            got.append(contentsOf: buf[0..<n])
            if got.count > 6 * 1024 * 1024 { return .failure(EmuError("응답이 너무 큼")) }
        }
        guard let sep = got.range(of: Data("\r\n\r\n".utf8)) else { return .failure(EmuError("응답이 덜 옴")) }
        let headText = String(data: got.subdata(in: 0..<sep.lowerBound), encoding: .utf8) ?? ""
        let payload = got.subdata(in: sep.upperBound..<got.count)
        var lines = headText.components(separatedBy: "\r\n")
        let first = lines.isEmpty ? "" : lines.removeFirst()
        let parts = first.split(separator: " ")
        let status = parts.count > 1 ? Int(parts[1]) ?? 0 : 0
        var h: [String: String] = [:]
        for l in lines {
            guard let c = l.firstIndex(of: ":") else { continue }
            h[l[..<c].lowercased()] = l[l.index(after: c)...].trimmingCharacters(in: .whitespaces)
        }
        if let cl = h["content-length"], let want = Int(cl), want != payload.count { return .failure(EmuError("덜 왔음(\(payload.count)/\(want)바이트)")) }
        return .success(EmuReply(status: status, headers: h, body: payload))
    }

    // 와이파이(en0) IPv4 주소와 방송 주소
    static func wifi() -> (ip: String, broadcast: String)? {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0 else { return nil }
        defer { freeifaddrs(list) }
        var p = list
        var found: (String, String)?
        while let c = p {
            let i = c.pointee
            let name = String(cString: i.ifa_name)
            if name.hasPrefix("en"), let a = i.ifa_addr, a.pointee.sa_family == sa_family_t(AF_INET), let m = i.ifa_netmask, found == nil || name == "en0" {
                let ip = a.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { $0.pointee.sin_addr }
                let mask = m.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { $0.pointee.sin_addr }
                let bc = in_addr(s_addr: ip.s_addr | ~mask.s_addr)
                found = (String(cString: inet_ntoa(ip)), String(cString: inet_ntoa(bc)))
            }
            p = i.ifa_next
        }
        return found
    }

    // 2) UDP 방송 「EMUSYNC1?」 → 「EMUSYNC1!\t이름\t포트」
    static func discoverUDP(wait: Double = 2.5) -> (host: String, port: UInt16, name: String)? {
        let fd = socket(AF_INET, SOCK_DGRAM, 0)
        guard fd >= 0 else { return nil }
        defer { Darwin.close(fd) }
        var on: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_BROADCAST, &on, socklen_t(MemoryLayout<Int32>.size))
        setTimeout(fd, 0.3)
        let q = Array("EMUSYNC1?".utf8)
        var targets = ["255.255.255.255"]
        if let w = wifi() { targets.append(w.broadcast) }
        for t in targets {
            guard var a = sockaddrFor(t, port) else { continue }
            _ = withUnsafePointer(to: &a) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { sendto(fd, q, q.count, 0, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
            }
        }
        let end = Date().addingTimeInterval(wait)
        var buf = [UInt8](repeating: 0, count: 1024)
        while Date() < end {
            var from = sockaddr_in()
            var len = socklen_t(MemoryLayout<sockaddr_in>.size)
            let n = withUnsafeMutablePointer(to: &from) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { recvfrom(fd, &buf, buf.count, 0, $0, &len) }
            }
            guard n > 0, let s = String(bytes: buf[0..<n], encoding: .utf8), s.hasPrefix("EMUSYNC1!") else { continue }
            let f = s.trimmingCharacters(in: .whitespacesAndNewlines).components(separatedBy: "\t")
            let host = String(cString: inet_ntoa(from.sin_addr))
            return (host, f.count > 2 ? UInt16(f[2]) ?? port : port, f.count > 1 ? f[1] : "상대")
        }
        return nil
    }

    // 3) 같은 /24 망 1~254 를 TCP 47401 로 두드림(24개 동시, 연결 350ms) → 열린 곳 /hello 확인
    static func scan(stop: @escaping () -> Bool) -> (host: String, name: String)? {
        guard let w = wifi() else { return nil }
        let p = w.ip.split(separator: ".")
        guard p.count == 4 else { return nil }
        let base = p[0...2].joined(separator: ".")
        let gate = DispatchSemaphore(value: 24)
        let group = DispatchGroup()
        let lock = NSLock()
        var open: [String] = []
        for i in 1...254 {
            let h = "\(base).\(i)"
            if h == w.ip { continue }
            gate.wait()
            if stop() { gate.signal(); break }
            lock.lock(); let done = !open.isEmpty; lock.unlock()
            if done { gate.signal(); break }
            group.enter()
            DispatchQueue.global().async {
                if let fd = connectTCP(h, port, timeoutMs: 350) { Darwin.close(fd); lock.lock(); open.append(h); lock.unlock() }
                gate.signal(); group.leave()
            }
        }
        group.wait()
        for h in open {
            if let r = hello(h, port) { return (h, r.name) }
        }
        return nil
    }

    // GET /hello → 「EMUSYNC1\t이름\t집중 게임」
    static func hello(_ host: String, _ port: UInt16) -> (name: String, focus: String)? {
        guard case .success(let r) = http(host, port, "GET", "/hello", code: nil), r.status == 200 else { return nil }
        let f = r.text.components(separatedBy: "\t")
        guard f.first == "EMUSYNC1" else { return nil }
        return (f.count > 1 && !f[1].isEmpty ? f[1] : "상대", f.count > 2 ? f[2] : "")
    }
}

struct EmuError: Error {
    let text: String
    init(_ t: String) { text = t }
}

// MARK: 짝짓기·판단(규칙 5절) — 손님 쪽이 다 정한다

struct EmuSave { let size: Int; let md5: String; let mtime: Double; let empty: Bool }

struct EmuMine {
    let dir: String
    let stem: String
    let title: String
    var save: EmuSave?
}

enum EmuAct { case send, recv, same, conflict, noRom }

struct EmuItem {
    let dir: String
    let my: String       // 이 기기 롬 이름(없으면 빈 칸 = 이 기기에 롬 없음)
    let their: String    // 상대 롬 이름(없으면 빈 칸 = 상대에 롬 없음)
    let title: String
    let mine: EmuSave?
    let theirs: EmuSave?
    var act: EmuAct
    var key: String { return "\(dir)/\(my)=\(their)" }
}

enum EmuPlan {
    static let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-. ()+'&,![]")
    static func validName(_ s: String) -> Bool {
        return !s.isEmpty && s.count <= 150 && s.unicodeScalars.allSatisfy { allowed.contains($0) }
    }

    // /list 읽기: S = 세이브, R = 롬
    static func parseList(_ text: String) -> (saves: [String: [String: EmuSave]], roms: [String: Set<String>]) {
        var saves: [String: [String: EmuSave]] = [:]
        var roms: [String: Set<String>] = [:]
        for line in text.components(separatedBy: "\n") {
            let f = line.trimmingCharacters(in: CharacterSet(charactersIn: "\r")).components(separatedBy: "\t")
            if f.count >= 7, f[0] == "S" {
                saves[f[1], default: [:]][f[2]] = EmuSave(size: Int(f[3]) ?? 0, md5: f[4].lowercased(), mtime: Double(f[5]) ?? 0, empty: f[6] == "1")
            } else if f.count >= 3, f[0] == "R" {
                roms[f[1], default: []].insert(f[2])
            }
        }
        return (saves, roms)
    }

    // 빈 세이브는 맞춘 기록이 없으면 「없음」으로 본다
    static func real(_ s: EmuSave?, recorded: String?) -> EmuSave? {
        guard let s = s else { return nil }
        if s.empty && recorded != s.md5 { return nil }
        return s
    }

    // push = 「보내는 쪽」(이 기기 세이브로 상대를 덮음), 아니면 「서로 맞추기」
    static func build(mine: [EmuMine], listText: String, push: Bool, aliases: [[String]], state: [String: String], only: Set<String>?) -> [EmuItem] {
        let (saves, roms) = parseList(listText)
        var used: [String: Set<String>] = [:]
        var out: [EmuItem] = []
        func names(_ dir: String) -> Set<String> { return roms[dir, default: []].union(saves[dir, default: [:]].keys) }
        for m in mine where validName(m.stem) {
            if let o = only, !o.contains("\(m.dir)/\(m.stem)") { continue }
            let have = names(m.dir)
            var their = ""
            if have.contains(m.stem) { their = m.stem }
            else {
                for g in aliases where g.contains(m.stem) {
                    if let a = g.first(where: { $0 != m.stem && have.contains($0) && !(used[m.dir]?.contains($0) ?? false) }) { their = a; break }
                }
            }
            if !their.isEmpty { used[m.dir, default: []].insert(their) }
            let key = "\(m.dir)/\(m.stem)=\(their)"
            let rec = state[key]
            let a = real(m.save, recorded: rec)
            let theirRom = !their.isEmpty && roms[m.dir, default: []].contains(their)
            let b = their.isEmpty ? nil : real(saves[m.dir]?[their], recorded: rec)
            if a == nil && b == nil { continue }
            var act: EmuAct
            if let x = a, let y = b, x.md5 == y.md5 { act = .same }
            else if push {
                guard a != nil else { continue }
                act = theirRom ? .send : .noRom
            } else if a == nil { act = .recv }
            else if b == nil { act = theirRom ? .send : .noRom }
            else if b!.md5 == rec { act = .send }
            else if a!.md5 == rec { act = .recv }
            else { act = .conflict }
            out.append(EmuItem(dir: m.dir, my: m.stem, their: their, title: m.title, mine: a, theirs: b, act: act))
        }
        // 상대에만 세이브가 있고 이 기기에 롬이 없는 것 = 롬 없어 건너뜀(이 게임만일 땐 안 셈)
        if only == nil && !push {
            for (dir, ss) in saves {
                for (stem, s) in ss where !s.empty && !(used[dir]?.contains(stem) ?? false) {
                    if mine.contains(where: { $0.dir == dir && $0.stem == stem }) { continue }
                    out.append(EmuItem(dir: dir, my: "", their: stem, title: stem, mine: nil, theirs: s, act: .noRom))
                }
            }
        }
        return out
    }

    // 덮어쓸 때 원래 크기에 맞춤: 끝 0xFF 뗀 길이가 원래 크기 이하면 0xFF 로 채움
    static func fit(_ data: Data, toSize orig: Int?) -> Data {
        guard let o = orig else { return data }
        let t = ArcadeMD5.trimmed(data)
        guard t.count <= o else { return data }
        var d = Data(t)
        d.append(Data(repeating: 0xFF, count: o - t.count))
        return d
    }
}

// MARK: 받는 쪽(서버) — 파일 창고만 한다. 판단은 손님이 한다(규칙 1절·3절)
struct EmuStore {
    var list: () -> String                                   // S·R 줄
    var get: (_ dir: String, _ stem: String) -> Data?
    var hasRom: (_ dir: String, _ stem: String) -> Bool
    var put: (_ dir: String, _ stem: String, _ data: Data) throws -> Void
}

final class EmuServer {
    let name: String, code: String, store: EmuStore
    var focus = ""
    var onLog: ((String) -> Void)?
    private var tcp: Int32 = -1, udp: Int32 = -1
    private var running = false

    init(name: String, code: String, store: EmuStore) { self.name = name; self.code = code; self.store = store }

    func start() -> Bool {
        guard !running else { return true }
        tcp = socket(AF_INET, SOCK_STREAM, 0)
        udp = socket(AF_INET, SOCK_DGRAM, 0)
        guard tcp >= 0, udp >= 0 else { stop(); return false }
        var on: Int32 = 1
        for fd in [tcp, udp] { setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &on, socklen_t(MemoryLayout<Int32>.size)) }
        var a = sockaddr_in()
        a.sin_len = UInt8(MemoryLayout<sockaddr_in>.size); a.sin_family = sa_family_t(AF_INET)
        a.sin_port = EmuNet.port.bigEndian; a.sin_addr.s_addr = INADDR_ANY
        for fd in [tcp, udp] {
            let r = withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
            if r != 0 { stop(); return false }
        }
        guard listen(tcp, 16) == 0 else { stop(); return false }
        running = true
        let t = tcp, u = udp
        Thread.detachNewThread { [weak self] in
            while true {
                let c = accept(t, nil, nil)
                if c < 0 { break }
                DispatchQueue.global().async { self?.serve(c) ?? { Darwin.close(c) }() }
            }
        }
        Thread.detachNewThread { [weak self] in
            var buf = [UInt8](repeating: 0, count: 256)
            while true {
                var from = sockaddr_in(); var len = socklen_t(MemoryLayout<sockaddr_in>.size)
                let n = withUnsafeMutablePointer(to: &from) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { recvfrom(u, &buf, buf.count, 0, $0, &len) } }
                if n < 0 { break }
                guard let me = self, String(bytes: buf[0..<n], encoding: .utf8)?.hasPrefix("EMUSYNC1?") == true else { continue }
                let ans = Array("EMUSYNC1!\t\(me.name)\t\(EmuNet.port)".utf8)
                _ = withUnsafePointer(to: &from) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { sendto(u, ans, ans.count, 0, $0, len) } }
            }
        }
        return true
    }

    func stop() {
        running = false
        if tcp >= 0 { shutdown(tcp, SHUT_RDWR); Darwin.close(tcp); tcp = -1 }
        if udp >= 0 { shutdown(udp, SHUT_RDWR); Darwin.close(udp); udp = -1 }
    }
    deinit { stop() }

    private func reply(_ fd: Int32, _ status: Int, _ body: Data, md5: String? = nil) {
        let words = [200: "OK", 400: "Bad Request", 403: "Forbidden", 404: "Not Found", 409: "Conflict", 413: "Too Large"]
        var h = "HTTP/1.0 \(status) \(words[status] ?? "X")\r\nContent-Type: application/octet-stream\r\nContent-Length: \(body.count)\r\nConnection: close\r\n"
        if let m = md5 { h += "X-Md5: \(m)\r\n" }
        var out = Data((h + "\r\n").utf8); out.append(body)
        var sent = 0
        while sent < out.count {
            let n = out.withUnsafeBytes { (p: UnsafeRawBufferPointer) -> Int in Darwin.send(fd, p.baseAddress!.advanced(by: sent), out.count - sent, 0) }
            if n <= 0 { break }
            sent += n
        }
    }
    private func err(_ fd: Int32, _ status: Int, _ t: String) { reply(fd, status, Data((t + "\n").utf8)) }

    private func serve(_ fd: Int32) {
        defer { Darwin.close(fd) }
        var on: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &on, socklen_t(MemoryLayout<Int32>.size))
        EmuNet.setTimeout(fd, 20)
        var got = Data()
        var buf = [UInt8](repeating: 0, count: 65536)
        var headEnd: Range<Data.Index>? = nil
        while headEnd == nil {
            let n = Darwin.recv(fd, &buf, buf.count, 0)
            if n <= 0 { return }
            got.append(contentsOf: buf[0..<n])
            headEnd = got.range(of: Data("\r\n\r\n".utf8))
            if got.count > 64 * 1024 && headEnd == nil { return }
        }
        let headText = String(data: got.subdata(in: 0..<headEnd!.lowerBound), encoding: .utf8) ?? ""
        var lines = headText.components(separatedBy: "\r\n")
        let first = lines.isEmpty ? [] : lines.removeFirst().split(separator: " ").map(String.init)
        guard first.count >= 2 else { return err(fd, 400, "요청을 못 읽음") }
        var h: [String: String] = [:]
        for l in lines { if let c = l.firstIndex(of: ":") { h[l[..<c].lowercased()] = l[l.index(after: c)...].trimmingCharacters(in: .whitespaces) } }
        let method = first[0]
        let comps = URLComponents(string: first[1])
        let path = comps?.path ?? first[1]
        var q: [String: String] = [:]
        for it in comps?.queryItems ?? [] { q[it.name] = it.value ?? "" }
        if path == "/hello" { return reply(fd, 200, Data("EMUSYNC1\t\(name)\t\(focus)".utf8)) }
        guard h["x-code"] == code else { onLog?("코드가 틀린 요청"); return err(fd, 403, "코드가 맞지 않습니다") }
        if path == "/list" { return reply(fd, 200, Data(store.list().utf8)) }
        let dir = q["dir"] ?? "", stem = (q["stem"] ?? "").precomposedStringWithCanonicalMapping
        guard EmuPlan.validName(dir), EmuPlan.validName(stem) else { return err(fd, 400, "이름이 맞지 않습니다") }
        if path == "/get" && method == "GET" {
            guard let d = store.get(dir, stem) else { return err(fd, 404, "세이브가 없습니다") }
            onLog?("보냄 \(dir)/\(stem)")
            return reply(fd, 200, d, md5: ArcadeMD5.save(d).md5)
        }
        if path == "/put" && method == "POST" {
            guard let want = Int(h["content-length"] ?? "") else { return err(fd, 400, "본문 길이가 없습니다") }
            guard want <= 4 * 1024 * 1024 else { return err(fd, 413, "4MB 를 넘습니다") }
            var body = got.subdata(in: headEnd!.upperBound..<got.count)
            while body.count < want {
                let n = Darwin.recv(fd, &buf, buf.count, 0)
                if n <= 0 { break }
                body.append(contentsOf: buf[0..<n])
            }
            guard body.count == want else { return err(fd, 400, "본문이 덜 왔습니다") }
            let m = ArcadeMD5.save(body)
            guard !m.empty else { return err(fd, 400, "빈 세이브라 받지 않습니다") }
            guard store.hasRom(dir, stem) else { return err(fd, 409, "이 기기에 그 게임 롬이 없습니다") }
            do { try store.put(dir, stem, body) } catch { return err(fd, 400, "저장 못 함") }
            onLog?("받음 \(dir)/\(stem)")
            return reply(fd, 200, Data(m.md5.utf8), md5: m.md5)
        }
        err(fd, 404, "없는 요청입니다")
    }
}

// MARK: - 공통 꾸밈(12/9 대표 「인터페이스 디자인도 다 통일시켜줘」) — 모든 창이 같은 판·같은 고른 칸·같은 안내 줄
// 판 = 검은 남색 + 흰 테두리 2 + 모서리 18, 제목 = 금색 굵게 24, 고른 칸 = 초록 + 검은 글씨 + 흰 테두리 3(시작 단추와 같음), 안 고른 칸 = 옅은 흰색 + 흰 글씨

enum ArcadeUI {
    static let card = UIColor(red: 0.05, green: 0.05, blue: 0.08, alpha: 0.97)
    static let dim = UIColor(white: 0, alpha: 0.72)
    static let idle = UIColor(white: 1, alpha: 0.12)
    static let sub = UIColor(white: 0.78, alpha: 1)
    static let radius: CGFloat = 18

    static func styleCard(_ v: UIView) {
        v.backgroundColor = card
        v.layer.cornerRadius = radius
        v.layer.borderWidth = 2
        v.layer.borderColor = UIColor(white: 1, alpha: 0.85).cgColor
    }
    static func styleTitle(_ l: UILabel) {
        l.font = UIFont.boldSystemFont(ofSize: 24)
        l.textColor = ArcadeLayout.gold
    }
    static func paint(_ v: UIView, on: Bool) {
        v.backgroundColor = on ? ArcadeLayout.green : idle
        v.layer.borderWidth = on ? 3 : 0
        v.layer.borderColor = UIColor.white.cgColor
        if let b = v as? UIButton { b.setTitleColor(on ? .black : .white, for: .normal) }
        if let l = v as? UILabel { l.textColor = on ? .black : .white }
    }
    // 아래 안내 줄: 패드가 있으면 흰 단추 표시, 없으면 회색 글 한 줄
    static func hint(_ bar: ArcadeHintBar, _ label: UILabel, pad: [(String, String)], back: String, touch: String) {
        let p = ArcadePad.shared
        if p.connected {
            bar.isHidden = false; label.isHidden = true
            bar.set(left: (p.name("b"), back), right: pad)
        } else {
            bar.isHidden = true; label.isHidden = false
            label.text = touch
        }
    }
}

// 가운데 판 하나(메뉴·동기화·확인 창 공용). 칸은 한 줄(cols=1) 목록이나 바둑판(cols>1)
final class ArcadePanel: UIView, ArcadePadTarget {
    let card = UIView(), titleL = UILabel(), body = UITextView()
    let hintBar = ArcadeHintBar(), hintL = UILabel()
    var buttons: [UIButton] = []
    var actions: [() -> Void] = []
    var focus = 0, cols = 1
    var onBack: (() -> Void)?
    var onClosed: (() -> Void)?

    init(in host: UIView) {
        super.init(frame: host.bounds)
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        backgroundColor = ArcadeUI.dim
        ArcadeUI.styleCard(card)
        card.autoresizingMask = [.flexibleLeftMargin, .flexibleRightMargin, .flexibleTopMargin, .flexibleBottomMargin]
        addSubview(card)
        ArcadeUI.styleTitle(titleL)
        titleL.adjustsFontSizeToFitWidth = true
        titleL.minimumScaleFactor = 0.6
        card.addSubview(titleL)
        body.backgroundColor = .clear
        body.isEditable = false
        body.isSelectable = false
        body.textContainerInset = .zero
        body.textContainer.lineFragmentPadding = 0
        card.addSubview(body)
        hintL.font = UIFont.systemFont(ofSize: 15)
        hintL.textColor = ArcadeUI.sub
        hintL.textAlignment = .center
        card.addSubview(hintL)
        card.addSubview(hintBar)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(outside(_:))))
        host.addSubview(self)
    }
    required init?(coder: NSCoder) { fatalError() }

    // 판을 새 내용으로 다시 그린다. big = 숫자 적는 칸처럼 크게 가운데
    func show(_ title: String, _ text: String, _ items: [(String, () -> Void)], cols: Int = 1, focus: Int = 0, big: Bool = false, back: (() -> Void)?) {
        buttons.forEach { $0.removeFromSuperview() }
        buttons = []
        actions = items.map { $0.1 }
        self.cols = max(1, cols)
        self.focus = min(max(focus, 0), max(items.count - 1, 0))
        onBack = back
        let W: CGFloat = 720, pad: CGFloat = 28
        let rows = (items.count + self.cols - 1) / self.cols
        let ih: CGFloat = self.cols > 1 && rows > 1 ? 60 : 56, gap: CGFloat = 12
        let itemsH = rows > 0 ? CGFloat(rows) * ih + CGFloat(rows - 1) * gap : 0
        titleL.text = title
        body.text = text
        body.font = big ? UIFont.monospacedDigitSystemFont(ofSize: 44, weight: .bold) : UIFont.systemFont(ofSize: 19)
        body.textColor = .white
        body.textAlignment = big ? .center : .left
        let maxH: CGFloat = 720
        let fixed = 20 + 34 + 14 + 16 + itemsH + 14 + 36
        let want = text.isEmpty ? 0 : ceil(body.sizeThatFits(CGSize(width: W - pad * 2, height: 9999)).height) + 4
        let bodyH = min(want, maxH - fixed)
        let H = fixed + bodyH
        card.frame = CGRect(x: (bounds.width - W) / 2, y: (bounds.height - H) / 2, width: W, height: H)
        titleL.frame = CGRect(x: pad, y: 20, width: W - pad * 2, height: 34)
        body.frame = CGRect(x: pad, y: 68, width: W - pad * 2, height: bodyH)
        body.isScrollEnabled = want > bodyH
        body.contentOffset = .zero
        let top = 68 + bodyH + (bodyH > 0 ? 16 : 0)
        let iw = (W - pad * 2 - gap * CGFloat(self.cols - 1)) / CGFloat(self.cols)
        for (i, it) in items.enumerated() {
            let b = UIButton(type: .custom)
            b.frame = CGRect(x: pad + CGFloat(i % self.cols) * (iw + gap), y: top + CGFloat(i / self.cols) * (ih + gap), width: iw, height: ih)
            b.setTitle(it.0, for: .normal)
            b.titleLabel?.font = UIFont.boldSystemFont(ofSize: self.cols > 2 ? 26 : 21)
            b.titleLabel?.adjustsFontSizeToFitWidth = true
            b.titleLabel?.minimumScaleFactor = 0.6
            b.contentHorizontalAlignment = self.cols == 1 ? .left : .center
            b.contentEdgeInsets = UIEdgeInsets(top: 0, left: self.cols == 1 ? 20 : 8, bottom: 0, right: 8)
            b.layer.cornerRadius = 14
            b.tag = i
            b.addTarget(self, action: #selector(tapped(_:)), for: .touchUpInside)
            card.addSubview(b)
            buttons.append(b)
        }
        hintL.frame = CGRect(x: pad, y: H - 44, width: W - pad * 2, height: 30)
        hintBar.frame = CGRect(x: pad, y: H - 44, width: W - pad * 2, height: 30)
        let moves = self.cols > 1 ? "◀\u{FE0E}▶\u{FE0E}▲▼" : "▲▼"
        var padItems: [(String, String)] = []
        if items.count > 1 { padItems.append((moves, "움직이기")) }
        if !items.isEmpty { padItems.append((ArcadePad.shared.name("a"), "고르기")) }
        ArcadeUI.hint(hintBar, hintL, pad: padItems, back: back == nil ? "" : "뒤로",
                      touch: items.isEmpty ? "" : (back == nil ? "누르면 고르기" : "누르면 고르기 · 바깥을 누르면 뒤로"))
        paint()
    }

    func paint() { for (i, b) in buttons.enumerated() { ArcadeUI.paint(b, on: i == focus) } }

    func pad(_ b: PadButton) {
        let n = buttons.count
        switch b {
        case .left where cols > 1: if focus % cols > 0 { focus -= 1; paint() }
        case .right where cols > 1: if focus % cols < cols - 1 && focus + 1 < n { focus += 1; paint() }
        case .up:
            if n > 0 && focus - cols >= 0 { focus -= cols; paint() }
            else if body.isScrollEnabled { body.setContentOffset(CGPoint(x: 0, y: max(0, body.contentOffset.y - 120)), animated: true) }
        case .down:
            if n > 0 && focus + cols < n { focus += cols; paint() }
            else if n > 0 && cols > 1 && focus / cols < (n - 1) / cols { focus = n - 1; paint() }
            else if body.isScrollEnabled { body.setContentOffset(CGPoint(x: 0, y: min(max(0, body.contentSize.height - body.bounds.height), body.contentOffset.y + 120)), animated: true) }
        case .a: if actions.indices.contains(focus) { actions[focus]() }
        case .b, .menu: onBack?()
        default: break
        }
    }

    @objc func tapped(_ b: UIButton) {
        focus = b.tag; paint()
        if actions.indices.contains(b.tag) { actions[b.tag]() }
    }
    @objc func outside(_ g: UITapGestureRecognizer) {
        if card.bounds.contains(g.location(in: card)) { return }
        onBack?()
    }
    func close() {
        actions = []; onBack = nil
        removeFromSuperview()
        let c = onClosed; onClosed = nil
        c?()
    }
}

// MARK: - 세이브 동기화(손님) 화면 흐름: 메뉴 → 찾기 → 미리 보기 → 옮기기 → 충돌 고르기 → 요약

final class ArcadeSync {
    let panel: ArcadePanel
    let only: [(dir: String, stem: String)]     // 「이 게임만」 후보(지금 고른 게임과 묶음)
    let onlyTitle: String
    var mine: [EmuMine] = []
    var stopped = false
    var host = "", port = EmuNet.port, peer = "상대"
    var items: [EmuItem] = []
    var tally = (send: 0, recv: 0, same: 0, conflict: 0, noRom: 0, fail: 0)
    var firstFail = ""
    let q = DispatchQueue(label: "arcade.sync")

    static var code: String { get { return UserDefaults.standard.string(forKey: "arcade.sync.code") ?? "" } set { UserDefaults.standard.set(newValue, forKey: "arcade.sync.code") } }
    static var savedHost: String { get { return UserDefaults.standard.string(forKey: "arcade.sync.host") ?? "" } set { UserDefaults.standard.set(newValue, forKey: "arcade.sync.host") } }
    static var savedPort: UInt16 { get { let p = UserDefaults.standard.integer(forKey: "arcade.sync.port"); return p > 0 && p < 65536 ? UInt16(p) : EmuNet.port } set { UserDefaults.standard.set(Int(newValue), forKey: "arcade.sync.port") } }
    static var savedPeer: String { get { return UserDefaults.standard.string(forKey: "arcade.sync.peer") ?? "" } set { UserDefaults.standard.set(newValue, forKey: "arcade.sync.peer") } }

    static var battery: URL { return PVEmulatorConfiguration.documentsPath.appendingPathComponent("Battery States", isDirectory: true) }
    static var stateURL: URL { return ArcadeStore.root.appendingPathComponent("sync_dev_state.json") }
    static var backupRoot: URL { return ArcadeStore.root.appendingPathComponent("sync_backup", isDirectory: true) }
    static let saveExt = ["sav", "srm", "sram", "sra", "eep", "fla", "mcr"]

    // 프로비넌스 기종 → 폰 롬 폴더 이름(노트20·안드로원과 같게). 오락실/sync_systems.tsv 로 바꿀 수 있다
    static var dirMap: [String: String] {
        // 폰 systems.tsv 셋째 칸 그대로(규칙 문서 부록 ①, 12/9 모딩 세션 회신) — 폰에 없는 기종(PC엔진·세가CD·32X)은 넣지 않는다
        var m = ["com.provenance.snes": "snes", "com.provenance.gba": "gba", "com.provenance.genesis": "megadrive",
                 "com.provenance.nes": "nes", "com.provenance.gb": "gb", "com.provenance.gbc": "gbc",
                 "com.provenance.gamegear": "gg", "com.provenance.mastersystem": "sms", "com.provenance.msx": "msx",
                 "com.provenance.ngp": "ngp", "com.provenance.ngpc": "ngp"]
        if let t = try? String(contentsOf: ArcadeStore.root.appendingPathComponent("sync_systems.tsv"), encoding: .utf8) {
            for l in t.components(separatedBy: .newlines) where !l.hasPrefix("#") {
                let f = l.components(separatedBy: "\t")
                if f.count >= 2, !f[0].isEmpty, !f[1].isEmpty { m[f[0]] = f[1] }
            }
        }
        return m
    }
    // 이름이 다른 같은 게임(노트20 lib/sync_alias.tsv 와 같은 표). 오락실/sync_alias.tsv 가 있으면 더한다
    static var aliases: [[String]] {
        var a = [["FinalFantasy6TEdition_Modded_KR_v3.0.7", "FinalFantasy6TEditionMSU1_Modded_KR_v3.0.7"]]
        if let t = try? String(contentsOf: ArcadeStore.root.appendingPathComponent("sync_alias.tsv"), encoding: .utf8) {
            for l in t.components(separatedBy: .newlines) where !l.hasPrefix("#") {
                let f = l.components(separatedBy: "\t").map { ArcadeSync.aliasName($0) }.filter { !$0.isEmpty }
                if f.count > 1 { a.append(f) }
            }
        }
        return a
    }

    // 짝 표엔 롬 파일 이름(.sfc 등 포함)도 올 수 있다 → 확장자를 떼어 stem 으로
    static func aliasName(_ x: String) -> String {
        let t = x.trimmingCharacters(in: .whitespaces)
        let ext = (t as NSString).pathExtension.lowercased()
        let roms: Set<String> = ["sfc", "smc", "gba", "md", "gen", "bin", "smd", "nes", "gb", "gbc", "gg", "sms", "rom", "mx1", "mx2", "ngp", "ngc", "zip", "7z"]
        return roms.contains(ext) ? (t as NSString).deletingPathExtension : t
    }

    init(host view: UIView, current: [PVGame], title: String) {
        panel = ArcadePanel(in: view)
        let map = ArcadeSync.dirMap
        only = current.compactMap { g in map[g.systemIdentifier].map { (dir: $0, stem: ArcadeSync.stem(g)) } }
        onlyTitle = title
        // 렐름은 이 줄에서만 읽는다(뒤 일꾼 줄로 넘기지 않음)
        for g in RomDatabase.sharedInstance.realm.objects(PVGame.self) {
            guard let d = map[g.systemIdentifier] else { continue }
            mine.append(EmuMine(dir: d, stem: ArcadeSync.stem(g), title: g.title, save: nil))
        }
    }

    static func stem(_ g: PVGame) -> String {
        return ((g.romPath as NSString).lastPathComponent as NSString).deletingPathExtension.precomposedStringWithCanonicalMapping
    }
    static func saveFile(_ stem: String) -> URL? {
        let dir = battery.appendingPathComponent(stem, isDirectory: true)
        let files = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.contentModificationDateKey], options: [.skipsHiddenFiles])) ?? []
        let saves = files.filter { saveExt.contains($0.pathExtension.lowercased()) }
        return saves.first { $0.deletingPathExtension().lastPathComponent == stem } ?? saves.first
    }
    static func info(_ u: URL) -> EmuSave? {
        guard let d = try? Data(contentsOf: u), d.count <= 4 * 1024 * 1024 else { return nil }
        let m = ArcadeMD5.save(d)
        let t = ((try? u.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date()).timeIntervalSince1970
        return EmuSave(size: d.count, md5: m.md5, mtime: t, empty: m.empty)
    }
    static func loadState() -> [String: String] {
        guard let d = try? Data(contentsOf: stateURL), let o = (try? JSONSerialization.jsonObject(with: d, options: [])) as? [String: Any] else { return [:] }
        return (o["synced"] as? [String: String]) ?? [:]
    }
    static func saveState(_ s: [String: String]) {
        guard let d = try? JSONSerialization.data(withJSONObject: ["synced": s], options: [.prettyPrinted]) else { return }
        let tmp = stateURL.appendingPathExtension("tmp")
        do {
            try d.write(to: tmp)
            if FileManager.default.fileExists(atPath: stateURL.path) { _ = try FileManager.default.replaceItemAt(stateURL, withItemAt: tmp) }
            else { try FileManager.default.moveItem(at: tmp, to: stateURL) }
        } catch { HIDProbe.add("동기화 기록 저장 실패 \(error)") }
    }

    func ui(_ f: @escaping () -> Void) { DispatchQueue.main.async { [weak self] in if self?.stopped == false { f() } } }
    func end() { stopped = true; server?.stop(); server = nil; panel.close() }

    // 받는 쪽(서버): 주소·코드를 띄우고 상대(노트20·안드로원·다른 아이패드)가 찾아오길 기다린다
    var server: EmuServer?
    var serverLog: [String] = []
    static var myCode: String {
        if let c = UserDefaults.standard.string(forKey: "arcade.sync.mycode"), c.count == 6 { return c }
        let c = String(Int.random(in: 100000...999999))
        UserDefaults.standard.set(c, forKey: "arcade.sync.mycode")
        return c
    }
    func serve(onlyThis: Bool) {
        let roms = mine
        func has(_ d: String, _ st: String) -> Bool { return roms.contains { $0.dir == d && $0.stem == st } }
        let store = EmuStore(list: {
            var lines: [String] = []
            for m in roms where EmuPlan.validName(m.stem) {
                lines.append("R\t\(m.dir)\t\(m.stem)")
                if let u = ArcadeSync.saveFile(m.stem), let i = ArcadeSync.info(u) {
                    lines.append("S\t\(m.dir)\t\(m.stem)\t\(i.size)\t\(i.md5)\t\(Int(i.mtime))\t\(i.empty ? 1 : 0)")
                }
            }
            return lines.joined(separator: "\n") + "\n"
        }, get: { d, st in
            guard has(d, st), let u = ArcadeSync.saveFile(st) else { return nil }
            return try? Data(contentsOf: u)
        }, hasRom: { d, st in has(d, st) }, put: { _, st, data in try ArcadeSync.writeLocal(st, data) })
        let srv = EmuServer(name: "아이패드", code: ArcadeSync.myCode, store: store)
        if onlyThis, let f = only.first { srv.focus = "\(f.dir)/\(f.stem)" }
        guard srv.start() else { fail("받는 쪽을 못 켰습니다", "47401 번 자리를 열지 못했습니다. 앱을 껐다 켠 뒤 다시 해 주세요."); return }
        server = srv
        serverLog = []
        let f = DateFormatter(); f.dateFormat = "HH:mm:ss"
        srv.onLog = { [weak self] t in self?.ui { self?.serverLog.append(f.string(from: Date()) + "  " + t); self?.serveScreen(onlyThis) } }
        HIDProbe.add("받는 쪽 켬 \(EmuNet.wifi()?.ip ?? "?") 집중 「\(srv.focus)」")
        serveScreen(onlyThis)
    }
    func serveScreen(_ onlyThis: Bool) {
        let ip = EmuNet.wifi()?.ip ?? "(와이파이 주소 모름)"
        var text = "이 아이패드 주소  \(ip):\(EmuNet.port)\n코드  \(ArcadeSync.myCode)\n상대 기기에서 찾아가기(서로 맞추기·보내는 쪽)를 고르세요. 이 화면을 켜 두는 동안만 받습니다."
        if onlyThis { text += "\n이 게임만: \(onlyTitle)" }
        text += "\n\n" + (serverLog.isEmpty ? "기다리는 중…" : serverLog.suffix(8).joined(separator: "\n"))
        panel.show("받는 쪽 · 켜짐", text, [("끄기", { [weak self] in self?.server?.stop(); self?.server = nil; self?.start() })],
                   back: { [weak self] in self?.server?.stop(); self?.server = nil; self?.start() })
    }

    // 1) 첫 메뉴
    func start() {
        let where_ = ArcadeSync.savedHost.isEmpty ? "아직 모름(찾아서 붙습니다)" : "\(ArcadeSync.savedPeer.isEmpty ? "상대" : ArcadeSync.savedPeer) · \(ArcadeSync.savedHost)"
        let text = "찾아가기 = 상대가 「받는 쪽」을 켜 둠 · 코드 \(ArcadeSync.code) · 상대 \(where_)\n세이브(배터리 저장)만 주고받고, 상태 저장은 옮기지 않습니다."
        var list: [(String, () -> Void)] = [("받는 쪽 켜기 · 상대가 이 아이패드로 찾아옴", { [weak self] in self?.serve(onlyThis: false) })]
        if !only.isEmpty { list.append(("받는 쪽 켜기 · 이 게임만 (\(onlyTitle))", { [weak self] in self?.serve(onlyThis: true) })) }
        list.append(("찾아가기 · 서로 맞추기 · 전부", { [weak self] in self?.find(push: false, onlyThis: false) }))
        if !only.isEmpty { list.append(("찾아가기 · 서로 맞추기 · 이 게임만", { [weak self] in self?.find(push: false, onlyThis: true) })) }
        list += [("찾아가기 · 보내는 쪽 (이 기기 세이브로 상대를 덮기)", { [weak self] in self?.find(push: true, onlyThis: false) }),
                 ("코드 다시 적기", { [weak self] in self?.askCode(then: { self?.start() }) }),
                 ("주소 직접 적기", { [weak self] in self?.askAddress() }),
                 ("닫기", { [weak self] in self?.end() })]
        panel.show("세이브 동기화", text, list, back: { [weak self] in self?.end() })
    }

    // 숫자판(코드 6자리 · 주소)
    func keypad(_ title: String, _ value: String, dots: Bool, limit: Int, focus: Int, done: @escaping (String) -> Void, back: @escaping () -> Void) {
        var v = value
        var keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
        if dots { keys.append(".") }
        keys += ["⌫", "확인"]
        let items: [(String, () -> Void)] = keys.enumerated().map { (i, k) in
            (k, { [weak self] in
                if k == "확인" { done(v); return }
                if k == "⌫" { if !v.isEmpty { v.removeLast() } } else if v.count < limit { v += k }
                self?.keypad(title, v, dots: dots, limit: limit, focus: i, done: done, back: back)
            })
        }
        let shown = dots ? (v.isEmpty ? " " : v) : (v + String(repeating: "_", count: Swift.max(0, limit - v.count))).map { String($0) }.joined(separator: " ")
        panel.show(title, shown, items, cols: 5, focus: focus, big: true, back: back)
    }
    func askCode(then: @escaping () -> Void) {
        keypad("상대 화면의 6자리 코드", ArcadeSync.code, dots: false, limit: 6, focus: 0, done: { [weak self] v in
            guard v.count == 6 else { return }
            ArcadeSync.code = v
            then()
            _ = self
        }, back: { [weak self] in self?.start() })
    }
    func askAddress() {
        keypad("상대 주소(예 192.168.0.12)", ArcadeSync.savedHost, dots: true, limit: 15, focus: 0, done: { [weak self] v in
            guard EmuNet.sockaddrFor(v, EmuNet.port) != nil else { return }
            ArcadeSync.savedHost = v; ArcadeSync.savedPort = EmuNet.port
            self?.start()
        }, back: { [weak self] in self?.start() })
    }

    func busy(_ t: String) {
        panel.show("세이브 동기화", t, [("그만두기", { [weak self] in self?.end() })], back: { [weak self] in self?.end() })
    }

    // 2) 상대 찾기: 저장한 주소 → UDP 방송 → /24 두드리기 → 주소 직접
    func find(push: Bool, onlyThis: Bool) {
        if ArcadeSync.code.count != 6 { askCode(then: { [weak self] in self?.find(push: push, onlyThis: onlyThis) }); return }
        busy("상대 기기를 찾는 중입니다…")
        q.async { [weak self] in
            guard let self = self else { return }
            var found: (String, UInt16, String, String)?
            let h = ArcadeSync.savedHost
            if !h.isEmpty, let r = EmuNet.hello(h, ArcadeSync.savedPort) { found = (h, ArcadeSync.savedPort, r.name, r.focus) }
            if found == nil, !self.stopped {
                self.ui { self.busy("상대 기기를 찾는 중입니다… (방송으로 찾기)") }
                if let u = EmuNet.discoverUDP(), let r = EmuNet.hello(u.host, u.port) { found = (u.host, u.port, r.name, r.focus) }
            }
            if found == nil, !self.stopped {
                self.ui { self.busy("상대 기기를 찾는 중입니다… (같은 망 254곳 두드리기, 10초쯤)") }
                if let s = EmuNet.scan(stop: { [weak self] in self?.stopped ?? true }) {
                    let r = EmuNet.hello(s.host, EmuNet.port)
                    found = (s.host, EmuNet.port, s.name, r?.focus ?? "")
                }
            }
            guard !self.stopped else { return }
            guard let f = found else {
                self.ui {
                    self.panel.show("상대를 못 찾았습니다", "상대 기기에서 「받는 쪽」을 켰는지, 두 기기가 같은 와이파이인지 봐 주세요.\n상대 화면의 주소를 직접 적어도 됩니다.",
                                    [("다시 찾기", { [weak self] in self?.find(push: push, onlyThis: onlyThis) }),
                                     ("주소 직접 적기", { [weak self] in self?.askAddress() }),
                                     ("닫기", { [weak self] in self?.end() })], back: { [weak self] in self?.start() })
                }
                return
            }
            self.host = f.0; self.port = f.1; self.peer = f.2
            ArcadeSync.savedHost = f.0; ArcadeSync.savedPort = f.1; ArcadeSync.savedPeer = f.2
            HIDProbe.add("동기화 상대 \(f.2) \(f.0):\(f.1) 집중 「\(f.3)」")
            self.plan(push: push, onlyThis: onlyThis, focus: f.3)
        }
    }

    // 3) 목록 받기 → 짝짓기 → 미리 보기 (일꾼 줄)
    func plan(push: Bool, onlyThis: Bool, focus: String) {
        ui { self.busy("\(self.peer)의 세이브 목록을 받는 중입니다…") }
        let res = EmuNet.http(host, port, "GET", "/list", code: ArcadeSync.code)
        guard !stopped else { return }
        var text = ""
        switch res {
        case .failure(let e): fail("목록을 못 받았습니다", e.text); return
        case .success(let r):
            if r.status == 403 { ui { self.panel.show("코드가 맞지 않습니다", r.text.isEmpty ? "상대 화면의 6자리 코드를 다시 적어 주세요." : r.text,
                                                      [("코드 다시 적기", { [weak self] in self?.askCode(then: { self?.find(push: push, onlyThis: onlyThis) }) }), ("닫기", { [weak self] in self?.end() })],
                                                      back: { [weak self] in self?.start() }) }
                return }
            guard r.status == 200 else { fail("목록을 못 받았습니다", r.text.isEmpty ? "응답 \(r.status)" : r.text); return }
            text = r.text
        }
        for i in mine.indices { mine[i].save = ArcadeSync.saveFile(mine[i].stem).flatMap { ArcadeSync.info($0) } }
        var onlySet: Set<String>? = nil
        if !focus.isEmpty { onlySet = [focus] }            // 상대가 「이 게임만」을 골랐으면 그 게임만
        else if onlyThis { onlySet = Set(only.map { "\($0.dir)/\($0.stem)" }) }
        items = EmuPlan.build(mine: mine, listText: text, push: push, aliases: ArcadeSync.aliases, state: ArcadeSync.loadState(), only: onlySet)
        ui { self.preview(push: push) }
    }

    func label(_ a: EmuAct) -> String {
        switch a {
        case .send: return "이 기기 → \(peer)"
        case .recv: return "\(peer) → 이 기기"
        case .same: return "같음"
        case .conflict: return "충돌(고르기)"
        case .noRom: return "롬 없어 건너뜀"
        }
    }

    func preview(push: Bool) {
        let order: [EmuAct] = [.send, .recv, .conflict, .noRom, .same]
        var lines: [String] = []
        for a in order {
            let xs = items.filter { $0.act == a }
            guard !xs.isEmpty else { continue }
            lines.append("【\(label(a)) \(xs.count)】")
            for x in xs.prefix(a == .same || a == .noRom ? 12 : 200) { lines.append("  " + x.title + (x.my.isEmpty || x.my == x.their || x.their.isEmpty ? "" : "  (상대 이름 \(x.their))")) }
            if (a == .same || a == .noRom) && xs.count > 12 { lines.append("  … 외 \(xs.count - 12)개") }
        }
        let work = items.filter { $0.act == .send || $0.act == .recv || $0.act == .conflict }.count
        if lines.isEmpty { lines = ["맞출 세이브가 없습니다."] }
        let head = "\(peer) (\(host)) · \(push ? "보내는 쪽" : "서로 맞추기")\n"
        if work == 0 {
            finishSame()
            panel.show("미리 보기", head + lines.joined(separator: "\n"), [("닫기", { [weak self] in self?.end() })], back: { [weak self] in self?.end() })
        } else {
            panel.show("미리 보기 · 옮길 것 \(work)개", head + lines.joined(separator: "\n"),
                       [("맞추기", { [weak self] in self?.run() }), ("그만두기", { [weak self] in self?.end() })], cols: 2,
                       back: { [weak self] in self?.start() })
        }
    }

    // 같음은 맞춤 기록에 적어 둔다
    func finishSame() {
        var st = ArcadeSync.loadState()
        for x in items where x.act == .same { if let m = x.mine { st[x.key] = m.md5 } }
        ArcadeSync.saveState(st)
    }

    // 4) 옮기기(하나가 실패해도 나머지는 계속)
    func run() {
        busy("옮기는 중입니다…")
        q.async { [weak self] in
            guard let self = self else { return }
            var st = ArcadeSync.loadState()
            self.tally = (0, 0, 0, 0, 0, 0)
            let todo = self.items.filter { $0.act == .send || $0.act == .recv }
            for (i, x) in todo.enumerated() where !self.stopped {
                self.ui { self.busy("옮기는 중입니다… \(i + 1) / \(todo.count)\n\(x.title)") }
                let r = x.act == .send ? self.send(x) : self.recv(x)
                if let md5 = r { st[x.key] = md5; if x.act == .send { self.tally.send += 1 } else { self.tally.recv += 1 }; ArcadeSync.saveState(st) }
            }
            for x in self.items {
                if x.act == .same { self.tally.same += 1; if let m = x.mine { st[x.key] = m.md5 } }
                if x.act == .noRom { self.tally.noRom += 1 }
            }
            ArcadeSync.saveState(st)
            let conflicts = self.items.filter { $0.act == .conflict }
            self.ui { self.resolve(conflicts, 0) }
        }
    }

    func note(_ t: String, _ x: EmuItem) {
        tally.fail += 1
        if firstFail.isEmpty { firstFail = "\(x.title): \(t)" }
        HIDProbe.add("동기화 실패 \(x.key) \(t)")
    }

    func send(_ x: EmuItem) -> String? {
        guard let u = ArcadeSync.saveFile(x.my), let d = try? Data(contentsOf: u) else { note("이 기기 세이브를 못 읽음", x); return nil }
        let md5 = ArcadeMD5.save(d).md5
        switch EmuNet.http(host, port, "POST", "/put?dir=\(EmuNet.enc(x.dir))&stem=\(EmuNet.enc(x.their))", code: ArcadeSync.code, body: d) {
        case .failure(let e): note(e.text, x); return nil
        case .success(let r):
            guard r.status == 200 else { note(r.text.isEmpty ? "응답 \(r.status)" : r.text, x); return nil }
            guard r.text.lowercased() == md5 else { note("보낸 지문이 다름", x); return nil }
            return md5
        }
    }

    func recv(_ x: EmuItem) -> String? {
        switch EmuNet.http(host, port, "GET", "/get?dir=\(EmuNet.enc(x.dir))&stem=\(EmuNet.enc(x.their))", code: ArcadeSync.code) {
        case .failure(let e): note(e.text, x); return nil
        case .success(let r):
            guard r.status == 200 else { note(r.text.isEmpty ? "응답 \(r.status)" : r.text, x); return nil }
            let m = ArcadeMD5.save(r.body)
            if let h = r.headers["x-md5"], h.lowercased() != m.md5 { note("받은 지문이 다름", x); return nil }
            if let t = x.theirs, t.md5 != m.md5 { note("받는 사이에 바뀜", x); return nil }
            guard !m.empty else { note("빈 세이브라 안 씀", x); return nil }
            do { try ArcadeSync.writeLocal(x.my, r.body) } catch { note("못 씀 \(error.localizedDescription)", x); return nil }
            return m.md5
        }
    }

    // 덮어쓰기: ① 사본(최근 3개) ② 원래 크기에 맞춤 ③ .tmp 로 쓰고 이름 바꾸기
    static func writeLocal(_ stem: String, _ data: Data) throws {
        let fm = FileManager.default
        let folder = battery.appendingPathComponent(stem, isDirectory: true)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true, attributes: nil)
        var target = folder.appendingPathComponent(stem + ".sav")
        var out = data
        if let old = saveFile(stem) {
            target = old
            let size = (try? Data(contentsOf: old))?.count
            let bdir = backupRoot.appendingPathComponent(stem, isDirectory: true)
            try fm.createDirectory(at: bdir, withIntermediateDirectories: true, attributes: nil)
            let f = DateFormatter(); f.dateFormat = "yyyyMMdd_HHmmss_SSS"; f.locale = Locale(identifier: "en_US_POSIX")
            try fm.copyItem(at: old, to: bdir.appendingPathComponent(f.string(from: Date()) + "." + old.pathExtension))
            let olds = ((try? fm.contentsOfDirectory(at: bdir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []).sorted { $0.lastPathComponent > $1.lastPathComponent }
            for u in olds.dropFirst(3) { try? fm.removeItem(at: u) }
            out = EmuPlan.fit(data, toSize: size)
        }
        let tmp = target.appendingPathExtension("tmp")
        try out.write(to: tmp)
        if fm.fileExists(atPath: target.path) { _ = try fm.replaceItemAt(target, withItemAt: tmp) }
        else { try fm.moveItem(at: tmp, to: target) }
    }

    // 5) 충돌은 하나씩: 이 기기 것 / 상대 것 / 건너뛰기
    func resolve(_ list: [EmuItem], _ i: Int) {
        guard i < list.count else { summary(); return }
        let x = list[i]
        let f = DateFormatter(); f.dateFormat = "M월 d일 HH:mm"
        func desc(_ s: EmuSave?) -> String { guard let s = s else { return "없음" }; return "\(s.size / 1024)KB · \(f.string(from: Date(timeIntervalSince1970: s.mtime)))" }
        let text = "\(x.title)\n\n이 기기: \(desc(x.mine))\n\(peer): \(desc(x.theirs))\n\n두 쪽 모두 지난번 맞춘 뒤 바뀌었습니다. 남길 쪽을 고르세요. 덮이는 쪽은 사본이 남습니다.\n(시각은 두 기기 시계가 다를 수 있어 참고만 하세요)"
        let pick: (EmuAct?) -> Void = { [weak self] a in
            guard let self = self else { return }
            guard let a = a else { self.tally.conflict += 1; self.resolve(list, i + 1); return }
            self.busy("옮기는 중입니다…\n\(x.title)")
            self.q.async {
                var y = x; y.act = a
                let r = a == .send ? self.send(y) : self.recv(y)
                if let md5 = r { var st = ArcadeSync.loadState(); st[x.key] = md5; ArcadeSync.saveState(st); if a == .send { self.tally.send += 1 } else { self.tally.recv += 1 } }
                self.ui { self.resolve(list, i + 1) }
            }
        }
        panel.show("충돌 \(i + 1) / \(list.count)", text,
                   [("이 기기 것으로", { pick(.send) }), ("\(peer) 것으로", { pick(.recv) }), ("건너뛰기", { pick(nil) })], cols: 3,
                   back: { pick(nil) })
    }

    func summary() {
        let t = tally
        var line = "이 기기→\(peer) \(t.send) · \(peer)→이 기기 \(t.recv) · 같음 \(t.same) · 충돌 \(t.conflict) · 롬 없어 건너뜀 \(t.noRom) · 실패 \(t.fail)"
        if !firstFail.isEmpty { line += " (\(firstFail))" }
        HIDProbe.add("동기화 끝: " + line)
        panel.show("동기화 끝", line, [("닫기", { [weak self] in self?.end() })], back: { [weak self] in self?.end() })
    }

    func fail(_ title: String, _ why: String) {
        ui { self.panel.show(title, why, [("다시 하기", { [weak self] in self?.start() }), ("닫기", { [weak self] in self?.end() })], back: { [weak self] in self?.end() }) }
    }
}
