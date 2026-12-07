
// MARK: - 방과후 오락실 (iPad mini 2, iOS 12, 1024x768 가로) — 말끔이 뼈대 v0
// 빌드 때 PVGameLibraryViewController.swift 끝에 붙는다(같은 모듈, 프로젝트 파일 수정 없음).
// 재료(선택): Documents/Arcade/games.tsv  (롬파일명\t제목\t소개\t제작사\t연도)
//            Documents/Arcade/hero/<롬이름>.jpg|png  (큰 그림), Documents/Arcade/cover/<롬이름>.jpg|png (표지)

struct ArcadeMeta { var title: String; var desc: String; var maker: String; var year: String }

final class ArcadeStore {
    static let root = PVEmulatorConfiguration.documentsPath.appendingPathComponent("Arcade", isDirectory: true)
    var meta: [String: ArcadeMeta] = [:]
    init() {
        try? FileManager.default.createDirectory(at: ArcadeStore.root.appendingPathComponent("hero"), withIntermediateDirectories: true, attributes: nil)
        try? FileManager.default.createDirectory(at: ArcadeStore.root.appendingPathComponent("cover"), withIntermediateDirectories: true, attributes: nil)
        guard let s = try? String(contentsOf: ArcadeStore.root.appendingPathComponent("games.tsv"), encoding: .utf8) else { return }
        for line in s.components(separatedBy: .newlines) {
            let c = line.components(separatedBy: "\t")
            guard c.count >= 2, !c[0].isEmpty, !c[0].hasPrefix("#") else { continue }
            let key = ArcadeStore.key(c[0])
            meta[key] = ArcadeMeta(title: c[1], desc: c.count > 2 ? c[2].replacingOccurrences(of: "\\n", with: "\n") : "",
                                   maker: c.count > 3 ? c[3] : "", year: c.count > 4 ? c[4] : "")
        }
    }
    static func key(_ path: String) -> String {
        return ((path as NSString).lastPathComponent as NSString).deletingPathExtension.precomposedStringWithCanonicalMapping.lowercased()
    }
    func image(_ kind: String, for game: PVGame) -> UIImage? {
        let base = (game.romPath as NSString).lastPathComponent
        let stem = (base as NSString).deletingPathExtension
        for ext in ["jpg", "png", "jpeg"] {
            let u = ArcadeStore.root.appendingPathComponent(kind).appendingPathComponent(stem + "." + ext)
            if let img = UIImage(contentsOfFile: u.path) { return img }
        }
        return nil
    }
}

final class ArcadeCoverCell: UICollectionViewCell {
    let imageView = UIImageView()
    let label = UILabel()
    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = UIColor(white: 0.12, alpha: 1)
        contentView.layer.cornerRadius = 8
        contentView.clipsToBounds = true
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        label.textColor = .white
        label.font = UIFont.boldSystemFont(ofSize: 13)
        label.numberOfLines = 3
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
    override var isSelected: Bool {
        didSet {
            contentView.layer.borderWidth = isSelected ? 4 : 0
            contentView.layer.borderColor = UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 1).cgColor
            transform = isSelected ? CGAffineTransform(scaleX: 1.08, y: 1.08) : .identity
        }
    }
}

final class ArcadeViewController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {
    weak var library: PVGameLibraryViewController?
    let store = ArcadeStore()
    var systems: [PVSystem] = []
    var games: [PVGame] = []
    var systemIndex = 0
    var gameIndex = 0
    var token: NotificationToken?

    let tabs = UISegmentedControl()
    let heroView = UIImageView()
    let titleLabel = UILabel()
    let infoLabel = UILabel()
    let descLabel = UILabel()
    let playButton = UIButton(type: .system)
    let settingsButton = UIButton(type: .system)
    let emptyLabel = UILabel()
    lazy var shelf: UICollectionView = {
        let l = UICollectionViewFlowLayout()
        l.scrollDirection = .horizontal
        l.minimumLineSpacing = 18
        l.sectionInset = UIEdgeInsets(top: 10, left: 24, bottom: 10, right: 24)
        let c = UICollectionView(frame: .zero, collectionViewLayout: l)
        c.backgroundColor = .clear
        c.showsHorizontalScrollIndicator = false
        c.register(ArcadeCoverCell.self, forCellWithReuseIdentifier: "c")
        c.dataSource = self
        c.delegate = self
        return c
    }()

    override var prefersStatusBarHidden: Bool { return true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { return .landscape }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.06, green: 0.05, blue: 0.10, alpha: 1)
        heroView.contentMode = .scaleAspectFill
        heroView.clipsToBounds = true
        heroView.alpha = 0.55
        view.addSubview(heroView)
        tabs.tintColor = UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 1)
        tabs.addTarget(self, action: #selector(tabChanged), for: .valueChanged)
        view.addSubview(tabs)
        titleLabel.font = UIFont.boldSystemFont(ofSize: 34)
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 2
        infoLabel.font = UIFont.systemFont(ofSize: 17)
        infoLabel.textColor = UIColor(white: 0.8, alpha: 1)
        descLabel.font = UIFont.systemFont(ofSize: 16)
        descLabel.textColor = UIColor(white: 0.9, alpha: 1)
        descLabel.numberOfLines = 5
        [titleLabel, infoLabel, descLabel].forEach { l in
            l.layer.shadowColor = UIColor.black.cgColor; l.layer.shadowOpacity = 0.9; l.layer.shadowRadius = 3; l.layer.shadowOffset = .zero
            view.addSubview(l)
        }
        playButton.setTitle("▶  게임 시작", for: .normal)
        playButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 24)
        playButton.setTitleColor(.black, for: .normal)
        playButton.backgroundColor = UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 1)
        playButton.layer.cornerRadius = 10
        playButton.addTarget(self, action: #selector(play), for: .touchUpInside)
        view.addSubview(playButton)
        settingsButton.setTitle("⚙︎ 원래 화면", for: .normal)
        settingsButton.setTitleColor(UIColor(white: 0.85, alpha: 1), for: .normal)
        settingsButton.addTarget(self, action: #selector(openOriginal), for: .touchUpInside)
        view.addSubview(settingsButton)
        emptyLabel.text = "게임이 없습니다.\n「원래 화면」에서 게임을 넣어 주세요."
        emptyLabel.textColor = .white
        emptyLabel.numberOfLines = 0
        emptyLabel.textAlignment = .center
        view.addSubview(emptyLabel)
        view.addSubview(shelf)
        token = RomDatabase.sharedInstance.realm.objects(PVGame.self).observe { [weak self] _ in self?.reload() }
        reload()
    }

    deinit { token?.invalidate() }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let b = view.bounds
        heroView.frame = b
        tabs.frame = CGRect(x: 24, y: 20, width: b.width - 220, height: 36)
        settingsButton.frame = CGRect(x: b.width - 180, y: 20, width: 160, height: 36)
        titleLabel.frame = CGRect(x: 32, y: 90, width: b.width * 0.6, height: 90)
        infoLabel.frame = CGRect(x: 32, y: 180, width: b.width * 0.6, height: 24)
        descLabel.frame = CGRect(x: 32, y: 212, width: b.width * 0.55, height: 120)
        playButton.frame = CGRect(x: 32, y: 345, width: 220, height: 56)
        shelf.frame = CGRect(x: 0, y: b.height - 300, width: b.width, height: 290)
        emptyLabel.frame = b
    }

    func reload() {
        let all = RomDatabase.sharedInstance.realm.objects(PVGame.self)
        var seen: [String: PVSystem] = [:]
        for g in all { if let s = g.system, seen[s.identifier] == nil { seen[s.identifier] = s } }
        systems = seen.values.sorted { $0.name < $1.name }
        tabs.removeAllSegments()
        for (i, s) in systems.enumerated() {
            tabs.insertSegment(withTitle: s.shortName.isEmpty ? s.name : s.shortName, at: i, animated: false)
        }
        if systemIndex >= systems.count { systemIndex = 0 }
        if !systems.isEmpty { tabs.selectedSegmentIndex = systemIndex }
        loadGames()
    }

    func loadGames() {
        if systems.isEmpty { games = [] } else {
            let id = systems[systemIndex].identifier
            games = RomDatabase.sharedInstance.realm.objects(PVGame.self).filter("systemIdentifier == %@", id)
                .sorted { title(of: $0) < title(of: $1) }
        }
        emptyLabel.isHidden = !games.isEmpty
        [playButton, titleLabel, infoLabel, descLabel].forEach { $0.isHidden = games.isEmpty }
        if gameIndex >= games.count { gameIndex = 0 }
        shelf.reloadData()
        if !games.isEmpty {
            let ip = IndexPath(item: gameIndex, section: 0)
            shelf.selectItem(at: ip, animated: false, scrollPosition: .centeredHorizontally)
        }
        showDetail()
    }

    func title(of g: PVGame) -> String { return store.meta[ArcadeStore.key(g.romPath)]?.title ?? g.title }

    func showDetail() {
        guard gameIndex < games.count else { heroView.image = nil; return }
        let g = games[gameIndex]
        let m = store.meta[ArcadeStore.key(g.romPath)]
        titleLabel.text = title(of: g)
        let maker = m?.maker ?? (g.publisher ?? g.developer ?? "")
        let year = m?.year ?? (g.publishDate ?? "")
        infoLabel.text = [maker, year].filter { !$0.isEmpty }.joined(separator: " · ")
        descLabel.text = m?.desc ?? (g.gameDescription ?? "")
        if let h = store.image("hero", for: g) { heroView.image = h } else { loadArtwork(g) { [weak self] img in self?.heroView.image = img } }
    }

    func loadArtwork(_ g: PVGame, done: @escaping (UIImage?) -> Void) {
        let key = g.customArtworkURL.isEmpty ? g.originalArtworkURL : g.customArtworkURL
        guard !key.isEmpty else { done(nil); return }
        _ = PVMediaCache.shareInstance().image(forKey: key) { _, img in DispatchQueue.main.async { done(img) } }
    }

    @objc func tabChanged() { systemIndex = tabs.selectedSegmentIndex; gameIndex = 0; loadGames() }

    @objc func openOriginal() { ArcadeShown.original = true; dismiss(animated: true, completion: nil) }

    @objc func play() {
        guard gameIndex < games.count, let lib = library else { return }
        let g = games[gameIndex]
        // 팩 꽂기 연출(임시): 선택한 표지가 아래로 내려가며 사라진 뒤 실행
        if let cell = shelf.cellForItem(at: IndexPath(item: gameIndex, section: 0)) {
            UIView.animate(withDuration: 0.35, animations: {
                cell.transform = CGAffineTransform(translationX: 0, y: 160).scaledBy(x: 0.9, y: 0.9)
                cell.alpha = 0.2
            }, completion: { _ in
                cell.transform = .identity; cell.alpha = 1
                self.launch(g, lib)
            })
        } else { launch(g, lib) }
    }

    func launch(_ g: PVGame, _ lib: PVGameLibraryViewController) {
        dismiss(animated: false) { lib.load(g, sender: lib.view, core: nil, saveState: nil) }
    }

    func collectionView(_ c: UICollectionView, numberOfItemsInSection s: Int) -> Int { return games.count }
    func collectionView(_ c: UICollectionView, cellForItemAt ip: IndexPath) -> UICollectionViewCell {
        let cell = c.dequeueReusableCell(withReuseIdentifier: "c", for: ip) as! ArcadeCoverCell
        let g = games[ip.item]
        cell.label.text = title(of: g)
        cell.imageView.image = store.image("cover", for: g)
        if cell.imageView.image == nil {
            let id = g.id
            loadArtwork(g) { img in if self.games.indices.contains(ip.item), self.games[ip.item].id == id { cell.imageView.image = img } }
        }
        cell.label.isHidden = cell.imageView.image != nil
        return cell
    }
    func collectionView(_ c: UICollectionView, layout l: UICollectionViewLayout, sizeForItemAt ip: IndexPath) -> CGSize {
        return CGSize(width: 180, height: 250)
    }
    func collectionView(_ c: UICollectionView, didSelectItemAt ip: IndexPath) {
        if ip.item == gameIndex { play(); return }
        gameIndex = ip.item
        c.scrollToItem(at: ip, at: .centeredHorizontally, animated: true)
        showDetail()
    }
}

extension PVGameLibraryViewController {
    // 라이브러리 화면이 보일 때마다(앱 시작·게임 끝) 오락실을 다시 띄운다. 「원래 화면」을 누른 뒤엔 띄우지 않는다.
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
