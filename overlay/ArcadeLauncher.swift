
// MARK: - 방과후 오락실 (iPad mini 2, iOS 12, 1024x768pt 가로) — 말끔이 v1 (12/7)
// 빌드 때 PVGameLibraryViewController.swift 끝에 붙는다(같은 모듈, 프로젝트 파일 수정 없음).
// 재료: 앱 문서 폴더 Documents/오락실/ (모딩 세션 export_ipad.py 내보내기 통째로: games.json + images/ + systems/ + videos/)
// 설계: 드라이브 23_스마트폰모딩/아이패드미니2/98_AI저장소/2026-12/오락실_재료/README_아이패드_화면설계.md


// MARK: 재료 읽기

struct ArcadeSystem {
    let id: String            // sfc
    let name: String          // 슈퍼패미컴
    let provenanceID: String  // com.provenance.snes
    let images: [String: String]
}

struct ArcadeEntry {
    let game: PVGame
    let title: String
    let line: String          // 장르 · 연도 · 제작사
    let desc: String
    let images: [String: String]   // 키 → 재료 폴더 안 상대 경로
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
        for g in (obj["games"] as? [[String: Any]]) ?? [] {
            if let m = g["rom_md5"] as? String, !m.isEmpty { metaByMD5[m.uppercased()] = g }
            if let r = g["rom"] as? String { metaByRom[ArcadeStore.key(r)] = g }
        }
    }

    static func key(_ path: String) -> String {
        return ((path as NSString).lastPathComponent as NSString).deletingPathExtension.precomposedStringWithCanonicalMapping.lowercased()
    }

    func entry(for g: PVGame) -> ArcadeEntry {
        let m = metaByMD5[g.md5Hash.uppercased()] ?? metaByRom[ArcadeStore.key(g.romPath)]
        var imgs: [String: String] = [:]
        for (k, v) in (m?["images"] as? [String: Any]) ?? [:] {
            if let f = (v as? [String: Any])?["file"] as? String { imgs[k] = f }
        }
        if let v = m?["video"] as? String { imgs["video"] = v }
        else if let v = (m?["video"] as? [String: Any])?["file"] as? String { imgs["video"] = v }
        let title = (m?["title"] as? String) ?? g.title
        let parts: [String] = [(m?["genre"] as? String) ?? (g.genres ?? ""),
                               (m?["year"] as? String) ?? (g.publishDate ?? ""),
                               (m?["maker"] as? String) ?? (g.publisher ?? g.developer ?? "")]
        let desc = (m?["desc"] as? String) ?? (g.gameDescription ?? "")
        return ArcadeEntry(game: g, title: title, line: parts.filter { !$0.isEmpty }.joined(separator: " · "), desc: desc, images: imgs)
    }

    func url(_ rel: String?) -> URL? {
        guard let rel = rel, !rel.isEmpty else { return nil }
        let u = ArcadeStore.root.appendingPathComponent(rel)
        return FileManager.default.fileExists(atPath: u.path) ? u : nil
    }

    // 그림은 화면 크기로 줄여 읽는다(RAM 1GB). maxPixel = 긴 변 픽셀.
    static func thumb(_ url: URL?, maxPixel: Int) -> UIImage? {
        guard let url = url, let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let opts: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                     kCGImageSourceCreateThumbnailWithTransform: true,
                                     kCGImageSourceShouldCacheImmediately: true,
                                     kCGImageSourceThumbnailMaxPixelSize: maxPixel]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else { return nil }
        return UIImage(cgImage: cg, scale: 2, orientation: .up)
    }
}

// MARK: 표지 칸

final class ArcadeCoverCell: UICollectionViewCell {
    let imageView = UIImageView()
    let label = UILabel()
    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = UIColor(white: 0.14, alpha: 1)
        contentView.layer.cornerRadius = 6
        contentView.clipsToBounds = true
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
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
        contentView.layer.borderWidth = on ? 4 : 0
        contentView.layer.borderColor = UIColor.white.cgColor
    }
}

// MARK: 가운데 칸이 크게 보이는 가로 줄 배치

final class ArcadeShelfLayout: UICollectionViewFlowLayout {
    static let small = CGSize(width: 90, height: 125)
    static let gap: CGFloat = 22
    override init() {
        super.init()
        scrollDirection = .horizontal
        itemSize = ArcadeShelfLayout.small
        minimumLineSpacing = ArcadeShelfLayout.gap
    }
    required init?(coder: NSCoder) { fatalError() }
    override func shouldInvalidateLayout(forBoundsChange newBounds: CGRect) -> Bool { return true }
    override func layoutAttributesForElements(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? {
        guard let cv = collectionView, let attrs = super.layoutAttributesForElements(in: rect.insetBy(dx: -200, dy: 0)) else { return nil }
        let mid = cv.contentOffset.x + cv.bounds.width / 2
        return attrs.map { a in
            let c = a.copy() as! UICollectionViewLayoutAttributes
            let d = min(abs(c.center.x - mid) / 120, 1)
            let s = 1.2 - 0.2 * d   // 가운데 150pt, 나머지 125pt
            c.transform = CGAffineTransform(scaleX: s, y: s)
            c.zIndex = Int(100 - d * 100)
            return c
        }
    }
    override func targetContentOffset(forProposedContentOffset p: CGPoint, withScrollingVelocity v: CGPoint) -> CGPoint {
        guard let cv = collectionView else { return p }
        let step = itemSize.width + minimumLineSpacing
        let idx = round((p.x + cv.contentInset.left) / step)
        return CGPoint(x: idx * step - cv.contentInset.left, y: p.y)
    }
}

// MARK: 홈

final class ArcadeViewController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegate {
    weak var library: PVGameLibraryViewController?
    let store = ArcadeStore()
    var tabs: [ArcadeTab] = []
    var entries: [ArcadeEntry] = []
    var tabIndex = 0
    var current = 0
    var token: NotificationToken?
    var clockTimer: Timer?
    let coverCache = NSCache<NSString, UIImage>()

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
    let shelfBack = UIView()
    let hintLabel = UILabel()
    let emptyLabel = UILabel()
    let menuButton = UIButton(type: .custom)
    var shelf: UICollectionView!

    static let gold = UIColor(red: 0.96, green: 0.78, blue: 0.42, alpha: 1)
    static let green = UIColor(red: 0.18, green: 0.80, blue: 0.36, alpha: 1)

    override var prefersStatusBarHidden: Bool { return true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { return .landscape }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.04, green: 0.04, blue: 0.07, alpha: 1)

        heroView.contentMode = .scaleAspectFill
        heroView.clipsToBounds = true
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
        tabBar.spacing = 6
        view.addSubview(tabBar)
        countLabel.font = UIFont.systemFont(ofSize: 17)
        countLabel.textColor = UIColor(white: 0.9, alpha: 1)
        countLabel.textAlignment = .right
        view.addSubview(countLabel)
        menuButton.setTitle("☰", for: .normal)
        menuButton.titleLabel?.font = UIFont.systemFont(ofSize: 22)
        menuButton.addTarget(self, action: #selector(openOriginal), for: .touchUpInside)
        view.addSubview(menuButton)

        logoView.contentMode = .scaleAspectFit
        view.addSubview(logoView)
        titleLabel.font = UIFont.boldSystemFont(ofSize: 39)
        titleLabel.textColor = .white
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.6
        lineLabel.font = UIFont.systemFont(ofSize: 18)
        lineLabel.textColor = ArcadeViewController.gold
        descLabel.font = UIFont.systemFont(ofSize: 17)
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
        playButton.setTitle("▶  시작", for: .normal)
        playButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 24)
        playButton.setTitleColor(.black, for: .normal)
        playButton.backgroundColor = ArcadeViewController.green
        playButton.layer.cornerRadius = 25
        playButton.addTarget(self, action: #selector(play), for: .touchUpInside)
        view.addSubview(playButton)
        packButton.setTitle("ⓘ  팩 구경", for: .normal)
        packButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 22)
        packButton.setTitleColor(.white, for: .normal)
        packButton.backgroundColor = UIColor(white: 0, alpha: 0.35)
        packButton.layer.cornerRadius = 25
        packButton.layer.borderWidth = 2
        packButton.layer.borderColor = UIColor(white: 1, alpha: 0.8).cgColor
        packButton.addTarget(self, action: #selector(openPack), for: .touchUpInside)
        view.addSubview(packButton)

        shelfBack.backgroundColor = UIColor(red: 0.04, green: 0.04, blue: 0.07, alpha: 1)
        view.addSubview(shelfBack)
        shelf = UICollectionView(frame: .zero, collectionViewLayout: ArcadeShelfLayout())
        shelf.backgroundColor = .clear
        shelf.showsHorizontalScrollIndicator = false
        shelf.decelerationRate = .fast
        shelf.register(ArcadeCoverCell.self, forCellWithReuseIdentifier: "c")
        shelf.dataSource = self
        shelf.delegate = self
        view.addSubview(shelf)
        hintLabel.text = "손가락으로 밀어 고르기 · 가운데 표지를 누르면 시작 · ⓘ 로 팩 구경"
        hintLabel.font = UIFont.systemFont(ofSize: 13)
        hintLabel.textColor = UIColor(white: 0.75, alpha: 1)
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
        heroView.isUserInteractionEnabled = true
        heroView.addGestureRecognizer(swl)
        heroView.addGestureRecognizer(swr)

        token = RomDatabase.sharedInstance.realm.objects(PVGame.self).observe { [weak self] change in
            if case .update = change { self?.reloadTabs() }
        }
        reloadTabs()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        clockTimer?.invalidate()
        clockTimer = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in self?.updateCount() }
        updateCount()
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

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let w = view.bounds.width, h = view.bounds.height
        let heroH = min(h - 192, w * 9 / 16)
        heroView.frame = CGRect(x: 0, y: 0, width: w, height: heroH)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        topShade.frame = CGRect(x: 0, y: 0, width: w, height: 90)
        bottomShade.frame = CGRect(x: 0, y: 0, width: w, height: heroH)
        CATransaction.commit()
        appLabel.frame = CGRect(x: 24, y: 12, width: 140, height: 30)
        tabBar.frame = CGRect(x: 180, y: 10, width: w - 180 - 200, height: 34)
        countLabel.frame = CGRect(x: w - 200, y: 12, width: 140, height: 30)
        menuButton.frame = CGRect(x: w - 52, y: 8, width: 40, height: 36)
        let baseY = heroH - 250
        logoView.frame = CGRect(x: 32, y: max(60, baseY - 125), width: 310, height: 115)
        titleLabel.frame = CGRect(x: 32, y: baseY, width: 700, height: 48)
        lineLabel.frame = CGRect(x: 32, y: baseY + 52, width: 700, height: 24)
        descLabel.frame = CGRect(x: 32, y: baseY + 82, width: 590, height: 48)
        playButton.frame = CGRect(x: 32, y: baseY + 145, width: 180, height: 50)
        packButton.frame = CGRect(x: 228, y: baseY + 145, width: 190, height: 50)
        shelfBack.frame = CGRect(x: 0, y: heroH, width: w, height: h - heroH)
        shelf.frame = CGRect(x: 0, y: heroH, width: w, height: h - heroH - 24)
        let inset = (w - ArcadeShelfLayout.small.width) / 2
        shelf.contentInset = UIEdgeInsets(top: 0, left: inset, bottom: 0, right: inset)
        hintLabel.frame = CGRect(x: 24, y: h - 24, width: w - 48, height: 20)
        emptyLabel.frame = view.bounds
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
        for (i, t) in tabs.enumerated() {
            let b = UIButton(type: .custom)
            b.tag = i
            b.setTitle("  \(t.name)  ", for: .normal)
            b.titleLabel?.font = i == tabIndex ? UIFont.boldSystemFont(ofSize: 17) : UIFont.systemFont(ofSize: 17)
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
            entries = games.map { self.store.entry(for: $0) }.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        }
        let empty = entries.isEmpty
        emptyLabel.isHidden = !empty
        for v in [playButton, packButton, titleLabel, lineLabel, descLabel, logoView, hintLabel] as [UIView] { v.isHidden = empty }
        if current >= entries.count { current = 0 }
        coverCache.removeAllObjects()
        shelf.reloadData()
        shelf.layoutIfNeeded()
        scrollTo(current, animated: false)
        showCurrent(fade: false)
    }

    func updateCount() {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        countLabel.text = entries.isEmpty ? f.string(from: Date()) : "\(current + 1) / \(entries.count)   \(f.string(from: Date()))"
    }

    func coverImage(_ e: ArcadeEntry) -> UIImage? {
        let k = e.game.id as NSString
        if let c = coverCache.object(forKey: k) { return c }
        let img = ArcadeStore.thumb(store.url(e.images["cover"]), maxPixel: 300)
        if let img = img { coverCache.setObject(img, forKey: k) }
        return img
    }

    func showCurrent(fade: Bool) {
        updateCount()
        guard current < entries.count else { heroView.image = nil; return }
        let e = entries[current]
        titleLabel.text = e.title
        lineLabel.text = e.line
        descLabel.text = e.desc
        logoView.image = ArcadeStore.thumb(store.url(e.images["logo"]), maxPixel: 620)
        let sysBG: String? = tabs.indices.contains(tabIndex) ? tabs[tabIndex].sys?.images["bg"] : nil
        let hero = ArcadeStore.thumb(store.url(e.images["hero"] ?? sysBG), maxPixel: 1600)
        let hv = heroView
        let apply: (UIImage?) -> Void = { img in
            if fade {
                UIView.transition(with: hv, duration: 0.25, options: .transitionCrossDissolve, animations: { hv.image = img }, completion: nil)
            } else {
                hv.image = img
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
        guard i < entries.count else { return }
        let step = ArcadeShelfLayout.small.width + ArcadeShelfLayout.gap
        shelf.setContentOffset(CGPoint(x: CGFloat(i) * step - shelf.contentInset.left, y: 0), animated: animated)
    }

    func centeredIndex() -> Int {
        let step = ArcadeShelfLayout.small.width + ArcadeShelfLayout.gap
        let i = Int(round((shelf.contentOffset.x + shelf.contentInset.left) / step))
        return max(0, min(entries.count - 1, i))
    }

    // MARK: 동작

    @objc func tabTapped(_ b: UIButton) { switchTab(b.tag) }

    @objc func swipeSystem(_ g: UISwipeGestureRecognizer) {
        guard tabs.count > 1 else { return }
        switchTab((tabIndex + (g.direction == .left ? 1 : tabs.count - 1)) % tabs.count)
    }

    func switchTab(_ i: Int) {
        guard i != tabIndex else { return }
        tabIndex = i
        current = 0
        buildTabBar()
        loadEntries()
    }

    @objc func openOriginal() {
        ArcadeShown.original = true
        dismiss(animated: true, completion: nil)
    }

    @objc func openPack() {
        guard current < entries.count else { return }
        let vc = ArcadePackViewController(entry: entries[current], store: store, heroImage: heroView.image)
        vc.onPlay = { [weak self] in self?.play() }
        vc.modalPresentationStyle = .overFullScreen
        vc.modalTransitionStyle = .crossDissolve
        present(vc, animated: true, completion: nil)
    }

    @objc func play() {
        guard current < entries.count, let lib = library else { return }
        let e = entries[current]
        let sys: ArcadeSystem? = tabs.indices.contains(tabIndex) ? tabs[tabIndex].sys : nil
        let insert = ArcadeInsertView(frame: view.bounds,
                                      gear: ArcadeStore.thumb(store.url(sys?.images["gear"]), maxPixel: 1600),
                                      cart: ArcadeStore.thumb(store.url(e.images["cart"] ?? sys?.images["cart"]), maxPixel: 600),
                                      cover: coverImage(e))
        view.addSubview(insert)
        insert.run { [weak self] in
            guard let self = self else { return }
            // 에뮬에 메모리를 넘기기 전에 그림 캐시 비우기
            self.coverCache.removeAllObjects()
            self.heroView.image = nil
            self.logoView.image = nil
            insert.removeFromSuperview()
            let g = e.game
            self.dismiss(animated: false) { lib.load(g, sender: lib.view, core: nil, saveState: nil) }
        }
    }

    // MARK: 표지 줄

    func collectionView(_ c: UICollectionView, numberOfItemsInSection s: Int) -> Int { return entries.count }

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
        current = ip.item
        scrollTo(ip.item, animated: true)
        showCurrent(fade: true)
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

    init(frame: CGRect, gear: UIImage?, cart: UIImage?, cover: UIImage?) {
        super.init(frame: frame)
        backgroundColor = UIColor(white: 0, alpha: 0.92)
        gearView.image = gear
        gearView.contentMode = .scaleAspectFit
        gearView.frame = bounds.insetBy(dx: 80, dy: 120)
        addSubview(gearView)
        cartView.image = cart ?? cover
        cartView.contentMode = .scaleAspectFit
        let cw: CGFloat = 260
        cartView.frame = CGRect(x: (bounds.width - cw) / 2, y: -cw, width: cw, height: cw * 0.67)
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
        UIView.animate(withDuration: 0.15, animations: { self.alpha = 1 })
        UIView.animate(withDuration: 0.55, delay: 0.15, options: .curveEaseIn, animations: {
            self.cartView.center = CGPoint(x: self.bounds.midX, y: self.gearView.frame.minY + 40)
        }, completion: { _ in
            UIView.animate(withDuration: 0.12, animations: {
                self.cartView.transform = CGAffineTransform(translationX: 0, y: 18)
            }, completion: { _ in
                UIView.animate(withDuration: 0.35, animations: { self.screenGlow.alpha = 0.9 }, completion: { _ in self.finish() })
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

// MARK: 팩 구경

final class ArcadePackViewController: UIViewController, UIScrollViewDelegate {
    let entry: ArcadeEntry
    let store: ArcadeStore
    let heroImage: UIImage?
    var onPlay: (() -> Void)?
    var pages: [(name: String, url: URL)] = []
    let back = UIImageView()
    let card = UIView()
    let pager = UIScrollView()
    let pageLabel = UILabel()
    let dots = UIPageControl()
    let textScroll = UIScrollView()

    static let order: [(key: String, name: String)] = [("cover", "앞면"), ("box3d", "상자"), ("boxflat", "펼친 상자"), ("side", "옆면"),
                                                       ("cart", "팩"), ("shot", "게임 화면"), ("title", "타이틀")]

    init(entry: ArcadeEntry, store: ArcadeStore, heroImage: UIImage?) {
        self.entry = entry
        self.store = store
        self.heroImage = heroImage
        super.init(nibName: nil, bundle: nil)
        for o in ArcadePackViewController.order {
            if let u = store.url(entry.images[o.key]) { pages.append((name: o.name, url: u)) }
        }
    }
    required init?(coder: NSCoder) { fatalError() }
    override var prefersStatusBarHidden: Bool { return true }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        back.frame = view.bounds
        back.image = heroImage
        back.contentMode = .scaleAspectFill
        back.clipsToBounds = true
        back.alpha = 0.35
        view.addSubview(back)

        let close = UIButton(type: .custom)
        close.setTitle("◀ 돌아가기", for: .normal)
        close.titleLabel?.font = UIFont.boldSystemFont(ofSize: 18)
        close.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        close.frame = CGRect(x: 20, y: 16, width: 140, height: 36)
        view.addSubview(close)

        let w = view.bounds.width, h = view.bounds.height
        textScroll.frame = CGRect(x: 32, y: 70, width: 340, height: h - 200)
        view.addSubview(textScroll)
        let t = UILabel()
        t.text = entry.title; t.font = UIFont.boldSystemFont(ofSize: 32); t.textColor = .white; t.numberOfLines = 0
        let l = UILabel()
        l.text = entry.line; l.font = UIFont.systemFont(ofSize: 18); l.textColor = ArcadeViewController.gold; l.numberOfLines = 0
        let d = UILabel()
        d.text = entry.desc; d.font = UIFont.systemFont(ofSize: 17); d.textColor = UIColor(white: 0.9, alpha: 1); d.numberOfLines = 0
        var y: CGFloat = 0
        for lab in [t, l, d] {
            let s = lab.sizeThatFits(CGSize(width: 340, height: 2000))
            lab.frame = CGRect(x: 0, y: y, width: 340, height: s.height)
            y += s.height + 12
            textScroll.addSubview(lab)
        }
        textScroll.contentSize = CGSize(width: 340, height: y)

        let play = UIButton(type: .custom)
        play.setTitle("▶  시작", for: .normal)
        play.titleLabel?.font = UIFont.boldSystemFont(ofSize: 24)
        play.setTitleColor(.black, for: .normal)
        play.backgroundColor = ArcadeViewController.green
        play.layer.cornerRadius = 28
        play.frame = CGRect(x: 32, y: h - 110, width: 200, height: 56)
        play.addTarget(self, action: #selector(playTapped), for: .touchUpInside)
        view.addSubview(play)

        card.frame = CGRect(x: 400, y: 70, width: w - 430, height: h - 140)
        card.backgroundColor = UIColor(white: 0.03, alpha: 0.95)
        card.layer.cornerRadius = 22
        card.layer.borderWidth = 3
        card.layer.borderColor = UIColor(white: 1, alpha: 0.85).cgColor
        card.clipsToBounds = true
        view.addSubview(card)
        pageLabel.frame = CGRect(x: 24, y: 14, width: 300, height: 26)
        pageLabel.font = UIFont.boldSystemFont(ofSize: 18)
        pageLabel.textColor = ArcadeViewController.gold
        card.addSubview(pageLabel)
        pager.frame = CGRect(x: 0, y: 48, width: card.bounds.width, height: card.bounds.height - 90)
        pager.isPagingEnabled = true
        pager.showsHorizontalScrollIndicator = false
        pager.delegate = self
        card.addSubview(pager)
        let pw = pager.bounds.width, ph = pager.bounds.height
        for (i, p) in pages.enumerated() {
            let iv = UIImageView(frame: CGRect(x: CGFloat(i) * pw + 24, y: 0, width: pw - 48, height: ph))
            iv.contentMode = .scaleAspectFit
            iv.layer.magnificationFilter = .nearest   // 작은 스샷은 픽셀 그대로 키우기
            iv.image = ArcadeStore.thumb(p.url, maxPixel: 1400)
            pager.addSubview(iv)
        }
        pager.contentSize = CGSize(width: CGFloat(pages.count) * pw, height: ph)
        dots.numberOfPages = pages.count
        dots.frame = CGRect(x: 0, y: card.bounds.height - 38, width: card.bounds.width, height: 30)
        card.addSubview(dots)
        let down = UISwipeGestureRecognizer(target: self, action: #selector(closeTapped))
        down.direction = .down
        view.addGestureRecognizer(down)
        updatePage()
    }

    func updatePage() {
        guard !pages.isEmpty else { pageLabel.text = "그림 없음"; return }
        let i = max(0, min(pages.count - 1, Int(round(pager.contentOffset.x / max(pager.bounds.width, 1)))))
        dots.currentPage = i
        pageLabel.text = "\(pages[i].name)   \(i + 1) / \(pages.count)"
    }
    func scrollViewDidScroll(_ s: UIScrollView) { updatePage() }
    @objc func closeTapped() { dismiss(animated: true, completion: nil) }
    @objc func playTapped() {
        let p = onPlay
        dismiss(animated: false) { p?() }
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
