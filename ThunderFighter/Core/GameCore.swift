import Foundation

// MARK: - 基础类型

public struct Point {
    public var x: Double
    public var y: Double
    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public struct Rect {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
    public var minX: Double { x }
    public var maxX: Double { x + width }
    public var minY: Double { y }
    public var maxY: Double { y + height }
    public var centerX: Double { x + width / 2 }
    public var centerY: Double { y + height / 2 }
    public func contains(x px: Double, y py: Double) -> Bool {
        px >= minX && px <= maxX && py >= minY && py <= maxY
    }
}

public struct RGB {
    public var r: Double
    public var g: Double
    public var b: Double
    public init(r: Double, g: Double, b: Double) {
        self.r = r
        self.g = g
        self.b = b
    }
}

public enum Tint: UInt8, CaseIterable {
    case white
    case creamGold
    case paleGold
    case softRed
    case red
    case green
    case mint
    case paleSky
    case iceBlue
    case gold
    case amber
    case amberLight
    case deepOrange
    case fire
    case orange
    case coral
    case pink
    case rose
    case crimson
    case violet
    case blue
    case teal

    public var rgb: RGB {
        switch self {
        case .white: return RGB(r: 255, g: 255, b: 255)
        case .creamGold: return RGB(r: 255, g: 224, b: 138)
        case .paleGold: return RGB(r: 255, g: 217, b: 160)
        case .softRed: return RGB(r: 255, g: 93, b: 93)
        case .red: return RGB(r: 255, g: 93, b: 93)
        case .green: return RGB(r: 157, g: 255, b: 176)
        case .mint: return RGB(r: 93, g: 255, b: 176)
        case .paleSky: return RGB(r: 127, g: 184, b: 255)
        case .iceBlue: return RGB(r: 191, g: 243, b: 255)
        case .gold: return RGB(r: 255, g: 209, b: 102)
        case .amber: return RGB(r: 255, g: 179, b: 71)
        case .amberLight: return RGB(r: 255, g: 243, b: 176)
        case .deepOrange: return RGB(r: 255, g: 123, b: 0)
        case .fire: return RGB(r: 255, g: 59, b: 59)
        case .orange: return RGB(r: 255, g: 159, b: 28)
        case .coral: return RGB(r: 255, g: 107, b: 107)
        case .pink: return RGB(r: 255, g: 122, b: 217)
        case .rose: return RGB(r: 255, g: 143, b: 163)
        case .crimson: return RGB(r: 239, g: 71, b: 111)
        case .violet: return RGB(r: 199, g: 125, b: 255)
        case .blue: return RGB(r: 58, g: 134, b: 255)
        case .teal: return RGB(r: 6, g: 214, b: 160)
        }
    }
}

public final class RandomSource {
    private var state: UInt64
    public init(seed: UInt64) {
        state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }
    private func next() -> UInt64 {
        state ^= state >> 12
        state ^= state << 25
        state ^= state >> 27
        return state &* 2685821657736338717
    }
    public func nextDouble() -> Double {
        Double(next() >> 11) / 9007199254740992.0
    }
    public func range(_ a: Double, _ b: Double) -> Double {
        a + (b - a) * nextDouble()
    }
    public func chance(_ p: Double) -> Bool {
        nextDouble() < p
    }
    public func index(_ n: Int) -> Int {
        guard n > 1 else { return 0 }
        return Int(nextDouble() * Double(n)) % n
    }
}

public enum SoundEvent: UInt8, CaseIterable {
    case shoot
    case coin
    case boomSmall
    case boomMedium
    case boomLarge
    case power
    case hurt
    case shield
    case bomb
    case warn
    case over
    case start
}

// MARK: - 状态与布局

public enum GameState: String {
    case menu, playing, paused, gameover
}

public enum ButtonAction {
    case start, pause, resume, toggleMute, useBomb, restart
}

public struct UIButton {
    public let id: String
    public let rect: Rect
    public let title: String
    public let action: ButtonAction
    public init(id: String, rect: Rect, title: String, action: ButtonAction) {
        self.id = id
        self.rect = rect
        self.title = title
        self.action = action
    }
}

public struct Layout {
    public var width: Double = 480
    public var height: Double = 800
    public var safeTop: Double = 0
    public var safeBottom: Double = 0

    public init(width: Double = 480, height: Double = 800, safeTop: Double = 0, safeBottom: Double = 0) {
        self.width = width
        self.height = height
        self.safeTop = safeTop
        self.safeBottom = safeBottom
    }

    /// 面板在安全区内垂直居中（面板按 800 逻辑高度设计）
    public var panelCenterY: Double { safeTop + (height - safeTop - safeBottom) / 2 }
    /// 800 设计稿的垂直偏移量
    public var designOffsetY: Double { panelCenterY - 400 }
}

// MARK: - 敌机

public enum EnemyKind: UInt8, CaseIterable {
    case scout, zigzag, kamikaze, shooter, heavy, elite, boss

    public struct Def {
        public let hp: Double
        public let r: Double
        public let score: Int
        public let coins: Int
        public let drop: Double
    }

    public var def: Def {
        switch self {
        case .scout: return Def(hp: 2, r: 15, score: 100, coins: 1, drop: 0.05)
        case .zigzag: return Def(hp: 3, r: 15, score: 150, coins: 1, drop: 0.06)
        case .kamikaze: return Def(hp: 2, r: 13, score: 120, coins: 1, drop: 0.04)
        case .shooter: return Def(hp: 16, r: 24, score: 400, coins: 3, drop: 0.3)
        case .heavy: return Def(hp: 50, r: 34, score: 1000, coins: 6, drop: 1)
        case .elite: return Def(hp: 120, r: 40, score: 2500, coins: 10, drop: 1)
        case .boss: return Def(hp: 900, r: 60, score: 10000, coins: 14, drop: 1)
        }
    }

    /// 是否为带远程攻击的机型（自爆机 kamikaze 只有冲撞）
    public var canShoot: Bool { self != .kamikaze }
}

public enum EnemyPath {
    case straight, sine, dive, hover, sway, boss
}

public final class Enemy {
    public var kind: EnemyKind
    public var name: String = ""
    public var x: Double = 0
    public var y: Double = -30
    public var vx: Double = 0
    public var vy: Double = 120
    public var path: EnemyPath = .straight
    public var t: Double = 0
    public var hp: Double = 1
    public var maxHp: Double = 1
    public var r: Double = 10
    public var score: Int = 0
    public var fireT: Double = 0.6
    public var flash: Double = 0
    public var flashCd: Double = 0
    public var pat: Int = 0
    public var locked: Bool = false
    public var baseX: Double = 0
    public var amp: Double = 0
    public var freq: Double = 0
    public var phase: Double = 0
    public var hoverY: Double = 0
    public var stay: Double = 0
    public var rx: Double = 0
    public var ry: Double = 0
    public var patT: Double = 0
    public var shotT: Double = 0
    public var shotN: Int = 0
    public var angle: Double = 0
    public var dying: Double = -1
    public var boomT: Double = 0

    public init(kind: EnemyKind) {
        self.kind = kind
    }
}

// MARK: - 道具

public enum ItemType: String, CaseIterable {
    case power, shield, bomb, life

    public var label: String {
        switch self {
        case .power: return "火"
        case .shield: return "盾"
        case .bomb: return "雷"
        case .life: return "命"
        }
    }

    public var tint: Tint {
        switch self {
        case .power: return .orange
        case .shield: return .blue
        case .bomb: return .crimson
        case .life: return .teal
        }
    }

    public var name: String {
        switch self {
        case .power: return "火力提升"
        case .shield: return "护盾"
        case .bomb: return "必杀 +1"
        case .life: return "生命 +1"
        }
    }
}

// MARK: - 玩家

public final class Player {
    public var x: Double = 240
    public var y: Double = 680
    public var px: Double = 240
    public var r: Double = 5
    public var lives: Int = 3
    public var maxLives: Int = 5
    public var weapon: Int = 1
    public var bombs: Int = 2
    public var maxBombs: Int = 5
    public var inv: Double = 2.5
    public var shield: Double = 0
    public var fireT: Double = 0
    public var wingT: Double = 0
    public var missileT: Double = 0.6
    public var dead: Bool = false
    public var vol: Double = 0
    public var wings: [Point] = [Point(x: 204, y: 688), Point(x: 276, y: 688)]
}

// MARK: - 子弹与掉落

public final class PlayerBullet {
    public var x: Double
    public var y: Double
    public var px: Double
    public var py: Double
    public var vx: Double
    public var vy: Double
    public var dmg: Double
    public var r: Double
    public var kind: Int
    public var target: Enemy?
    public var life: Double = -1

    public init(x: Double, y: Double, vx: Double, vy: Double, dmg: Double, r: Double, kind: Int) {
        self.x = x
        self.y = y
        self.px = x
        self.py = y
        self.vx = vx
        self.vy = vy
        self.dmg = dmg
        self.r = r
        self.kind = kind
    }
}

public final class EnemyBullet {
    public var x: Double
    public var y: Double
    public var vx: Double
    public var vy: Double
    public var r: Double
    public var tint: Tint

    public init(x: Double, y: Double, vx: Double, vy: Double, r: Double, tint: Tint) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.r = r
        self.tint = tint
    }
}

public final class Coin {
    public var x: Double
    public var y: Double
    public var vx: Double
    public var vy: Double
    public var r: Double = 6
    public var pull: Bool = false

    public init(x: Double, y: Double, vx: Double, vy: Double) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
    }
}

public final class ItemDrop {
    public var x: Double
    public var y: Double
    public var type: ItemType
    public var t: Double = 0
    public var r: Double = 16

    public init(x: Double, y: Double, type: ItemType) {
        self.x = x
        self.y = y
        self.type = type
    }
}

// MARK: - 特效

public final class Particle {
    public var x: Double
    public var y: Double
    public var vx: Double
    public var vy: Double
    public var life: Double
    public var max: Double
    public var size: Double
    public var tint: Tint
    public var drag: Double = 0.94

    public init(x: Double, y: Double, vx: Double, vy: Double, life: Double, size: Double, tint: Tint) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.life = life
        self.max = life
        self.size = size
        self.tint = tint
    }
}

public final class Ring {
    public var x: Double
    public var y: Double
    public var r: Double
    public var maxR: Double
    public var life: Double
    public var max: Double
    public var w: Double
    public var tint: Tint

    public init(x: Double, y: Double, r: Double, maxR: Double, life: Double, w: Double, tint: Tint) {
        self.x = x
        self.y = y
        self.r = r
        self.maxR = maxR
        self.life = life
        self.max = life
        self.w = w
        self.tint = tint
    }
}

public final class Popup {
    public var x: Double
    public var y: Double
    public var text: String
    public var tint: Tint
    public var size: Double
    public var life: Double
    public var max: Double

    public init(x: Double, y: Double, text: String, tint: Tint, size: Double, life: Double = 0.9) {
        self.x = x
        self.y = y
        self.text = text
        self.tint = tint
        self.size = size
        self.life = life
        self.max = life
    }
}

public struct Star {
    public var x: Double
    public var y: Double
    public var sp: Double
    public var size: Double
    public var alpha: Double
    public var tw: Double
}

public struct Nebula {
    public var x: Double
    public var y: Double
    public var r: Double
    public var sp: Double
}

public struct Banner {
    public var text: String
    public var sub: String
    public var life: Double
    public var max: Double
    public var tint: Tint
}

public struct Theme {
    public var top = RGB(r: 5, g: 9, b: 28)
    public var bot = RGB(r: 14, g: 34, b: 78)
    public var neb = RGB(r: 70, g: 130, b: 255)
}

public struct EnemyOptions {
    public var x: Double = 0
    public var y: Double = -30
    public var vx: Double = 0
    public var vy: Double = 120
    public var path: EnemyPath = .straight
    public var baseX: Double = 0
    public var amp: Double = 0
    public var freq: Double = 0
    public var phase: Double = 0
    public var hoverY: Double = 0
    public var stay: Double = 0

    public init(x: Double = 0, y: Double = -30, vx: Double = 0, vy: Double = 120,
                path: EnemyPath = .straight, baseX: Double = 0, amp: Double = 0,
                freq: Double = 0, phase: Double = 0, hoverY: Double = 0, stay: Double = 0) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.path = path
        self.baseX = baseX
        self.amp = amp
        self.freq = freq
        self.phase = phase
        self.hoverY = hoverY
        self.stay = stay
    }
}

public struct WaveEvent {
    public var t: Double
    public var kind: EnemyKind
    public var options: EnemyOptions

    public init(t: Double, kind: EnemyKind, options: EnemyOptions) {
        self.t = t
        self.kind = kind
        self.options = options
    }
}

public struct Director {
    public enum Phase {
        case idle, spawning, fighting, bossWarn, boss
    }
    public var phase: Phase = .idle
    public var timer: Double = 1.4
    public var events: [WaveEvent] = []
    public var ei: Int = 0
    public var t: Double = 0

    public init() {}
}

// MARK: - 游戏核心

public final class GameCore {

    // 状态
    public private(set) var state: GameState = .menu
    public var best: Int = 0
    public var muted: Bool = false
    public private(set) var layout = Layout()
    public var director = Director()

    // 玩家与战场
    public private(set) var player = Player()
    public private(set) var enemies: [Enemy] = []
    public private(set) var playerBullets: [PlayerBullet] = []
    public private(set) var enemyBullets: [EnemyBullet] = []
    public private(set) var coinList: [Coin] = []
    public private(set) var items: [ItemDrop] = []
    public private(set) var particles: [Particle] = []
    public private(set) var rings: [Ring] = []
    public private(set) var popups: [Popup] = []
    public private(set) var stars: [Star] = []
    public private(set) var nebulas: [Nebula] = []
    public private(set) var theme = Theme()
    public private(set) var banner: Banner? = nil
    public private(set) var boss: Enemy? = nil

    // 数值
    public private(set) var score: Int = 0
    public private(set) var coins: Int = 0
    public private(set) var kills: Int = 0
    public private(set) var stage: Int = 1
    public private(set) var wave: Int = 0
    public private(set) var combo: Int = 0
    public private(set) var comboTimer: Double = 0
    public private(set) var dropPity: Int = 0
    public private(set) var shotsFired: Int = 0
    public private(set) var newBest: Bool = false
    public private(set) var shake: Double = 0
    public private(set) var flash: Double = 0
    public private(set) var flashTint: Tint = .white
    public private(set) var overTime: Double = 0
    public private(set) var gameTime: Double = 0
    public var time: Double = 0

    // 统计（供测试与调试）
    public private(set) var spawnedKinds: Set<EnemyKind> = []
    public private(set) var firedKinds: Set<EnemyKind> = []

    private var rng: RandomSource
    private var soundEvents: [SoundEvent] = []
    private var themeTarget = Theme()
    private var lastCoinSound: Double = -10
    private var dragBlocked: Bool = false

    public init(seed: UInt64 = 0x5EED_1234_ABCD, best: Int = 0, muted: Bool = false) {
        self.rng = RandomSource(seed: seed)
        self.best = best
        self.muted = muted
        makeBackground()
    }

    // MARK: 布局

    /// 逻辑宽固定 480；逻辑高可变（800...1120）；HUD 避开刘海与底部横条。
    public func layout(width: Double, height: Double, safeTop: Double, safeBottom: Double) {
        let h = min(max(height, 800), 1120)
        layout = Layout(width: 480, height: h, safeTop: max(0, safeTop), safeBottom: max(0, safeBottom))
        clampPlayer()
    }

    public var playerBounds: (minX: Double, maxX: Double, minY: Double, maxY: Double) {
        (22, layout.width - 22, layout.safeTop + 40, layout.height - layout.safeBottom - 30)
    }

    private func clampPlayer() {
        let b = playerBounds
        player.x = min(max(player.x, b.minX), b.maxX)
        player.y = min(max(player.y, b.minY), b.maxY)
    }

    // MARK: 背景

    private func makeBackground() {
        stars.removeAll()
        nebulas.removeAll()
        let sp = [18.0, 46.0, 95.0]
        let sz = [1.0, 1.4, 2.0]
        let al = [0.35, 0.6, 0.95]
        for i in 0..<110 {
            let layer = i % 3
            stars.append(Star(x: rng.nextDouble() * layout.width,
                              y: rng.nextDouble() * layout.height,
                              sp: sp[layer] * (0.8 + rng.nextDouble() * 0.4),
                              size: sz[layer],
                              alpha: al[layer],
                              tw: rng.nextDouble() * Double.pi * 2))
        }
        for _ in 0..<3 {
            nebulas.append(Nebula(x: rng.nextDouble() * layout.width,
                                  y: rng.nextDouble() * layout.height,
                                  r: 160 + rng.nextDouble() * 120,
                                  sp: 12 + rng.nextDouble() * 10))
        }
    }

    private static let themes: [Theme] = [
        Theme(top: RGB(r: 5, g: 9, b: 28), bot: RGB(r: 14, g: 34, b: 78), neb: RGB(r: 70, g: 130, b: 255)),
        Theme(top: RGB(r: 18, g: 6, b: 30), bot: RGB(r: 60, g: 18, b: 70), neb: RGB(r: 190, g: 90, b: 255)),
        Theme(top: RGB(r: 24, g: 6, b: 6), bot: RGB(r: 80, g: 24, b: 10), neb: RGB(r: 255, g: 110, b: 50)),
        Theme(top: RGB(r: 3, g: 18, b: 16), bot: RGB(r: 10, g: 60, b: 48), neb: RGB(r: 70, g: 240, b: 170))
    ]

    private func setTheme(_ stageIndex: Int, instant: Bool) {
        let t = GameCore.themes[(max(1, stageIndex) - 1) % GameCore.themes.count]
        themeTarget = t
        if instant { theme = t }
    }

    private func updateBackground(_ dt: Double) {
        let k1 = min(1, dt * 1.5)
        theme.top.r += (themeTarget.top.r - theme.top.r) * k1
        theme.top.g += (themeTarget.top.g - theme.top.g) * k1
        theme.top.b += (themeTarget.top.b - theme.top.b) * k1
        theme.bot.r += (themeTarget.bot.r - theme.bot.r) * k1
        theme.bot.g += (themeTarget.bot.g - theme.bot.g) * k1
        theme.bot.b += (themeTarget.bot.b - theme.bot.b) * k1
        theme.neb.r += (themeTarget.neb.r - theme.neb.r) * k1
        theme.neb.g += (themeTarget.neb.g - theme.neb.g) * k1
        theme.neb.b += (themeTarget.neb.b - theme.neb.b) * k1
        for i in stars.indices {
            stars[i].y += stars[i].sp * dt
            if stars[i].y > layout.height + 4 {
                stars[i].y = -4
                stars[i].x = rng.nextDouble() * layout.width
            }
        }
        for i in nebulas.indices {
            nebulas[i].y += nebulas[i].sp * dt
            if nebulas[i].y > layout.height + nebulas[i].r {
                nebulas[i].y = -nebulas[i].r
                nebulas[i].x = rng.nextDouble() * layout.width
            }
        }
    }

    // MARK: 开局 / 状态机

    public func newGame() {
        score = 0
        coins = 0
        kills = 0
        stage = 1
        wave = 0
        gameTime = 0
        combo = 0
        comboTimer = 0
        dropPity = 0
        shotsFired = 0
        newBest = false
        overTime = 0
        shake = 0
        flash = 0
        banner = nil
        boss = nil
        director = Director()
        enemies.removeAll()
        playerBullets.removeAll()
        enemyBullets.removeAll()
        coinList.removeAll()
        items.removeAll()
        particles.removeAll()
        rings.removeAll()
        popups.removeAll()

        let p = Player()
        p.x = layout.width / 2
        p.y = layout.height - 120
        p.px = p.x
        p.wings = [Point(x: p.x - 36, y: p.y + 8), Point(x: p.x + 36, y: p.y + 8)]
        player = p
        clampPlayer()
    }

    public func startGame() {
        newGame()
        setTheme(1, instant: true)
        state = .playing
        dragBlocked = false
        emit(.start)
    }

    public func togglePause() {
        if state == .playing {
            state = .paused
            dragBlocked = false
        } else if state == .paused {
            state = .playing
        }
    }

    public func pauseGame() {
        if state == .playing { state = .paused }
    }

    public func resumeGame() {
        if state == .paused { state = .playing }
    }

    public func toggleMute() {
        muted.toggle()
    }

    // MARK: 主循环

    public func step(dt: Double) {
        let d = min(max(dt, 0), 0.05)
        time += d
        if state == .paused { return }
        updateBackground(d)
        if state == .menu { return }
        if state == .gameover {
            overTime += d
            updateEnemies(d, active: false)
            updateEnemyBullets(d)
            updatePickups(d)
            updateEffects(d)
            return
        }
        gameTime += d
        updateDirector(d)
        updatePlayer(d)
        updatePlayerBullets(d)
        updateEnemies(d, active: true)
        updateEnemyBullets(d)
        updatePickups(d)
        updateEffects(d)
        collide()
    }

    // MARK: 关卡导演

    private func updateDirector(_ dt: Double) {
        if var b = banner {
            b.life -= dt
            if b.life <= 0 { banner = nil } else { banner = b }
        }
        director.timer -= dt
        switch director.phase {
        case .idle:
            if director.timer <= 0 { beginWave() }
        case .spawning:
            director.t += dt
            while director.ei < director.events.count && director.events[director.ei].t <= director.t {
                let ev = director.events[director.ei]
                director.ei += 1
                spawnEnemy(ev.kind, options: ev.options)
            }
            if director.ei >= director.events.count { director.phase = .fighting }
        case .fighting:
            if enemies.isEmpty {
                let bonus = 100 * wave
                score += bonus
                popup(layout.width / 2, layout.height * 0.4, "波次清除 +\(bonus)", .green, 18)
                director.phase = .idle
                director.timer = 1.6
            }
        case .bossWarn:
            if director.timer <= 0 {
                spawnBoss()
                director.phase = .boss
            }
        case .boss:
            if boss == nil {
                let cleared = stage
                let sb = 1000 * cleared
                score += sb
                stage += 1
                setTheme(stage, instant: false)
                banner = Banner(text: "第 \(cleared) 关 通关", sub: "奖励 +\(sb)", life: 2.8, max: 2.8, tint: .green)
                director.phase = .idle
                director.timer = 3.2
            }
        }
    }

    private func beginWave() {
        wave += 1
        if wave % 5 == 0 {
            director.phase = .bossWarn
            director.timer = 2.6
            banner = Banner(text: "WARNING", sub: "敌方主力舰接近", life: 2.6, max: 2.6, tint: .red)
            emit(.warn)
        } else {
            director.events = buildWave(wave)
            director.ei = 0
            director.t = 0
            director.phase = .spawning
            banner = Banner(text: "第 \(wave) 波", sub: "第 \(stage) 关", life: 1.8, max: 1.8, tint: .white)
        }
    }

    private func buildWave(_ n: Int) -> [WaveEvent] {
        var events: [WaveEvent] = []
        var pool = ["line", "vee", "sine", "kamikaze", "shooter"]
        if n >= 3 { pool.append("heavy") }
        if n >= 6 { pool.append("elite") }
        let groups = min(4 + n / 2, 9)
        var t: Double = 0.3
        var last = ""
        let w = layout.width

        for _ in 0..<groups {
            var g = ""
            repeat {
                g = pool[rng.index(pool.count)]
            } while g == last
            last = g
            switch g {
            case "line":
                let dir: Double = rng.chance(0.5) ? 1 : -1
                let x0 = dir > 0 ? 60 : w - 60
                for k in 0..<5 {
                    events.append(WaveEvent(t: t + Double(k) * 0.2, kind: .scout,
                        options: EnemyOptions(x: x0 + dir * Double(k) * 34, y: -30 - Double(k) * 24,
                                              vx: -dir * 34, vy: 150, path: .straight)))
                }
            case "vee":
                let x0 = rng.range(130, w - 130)
                for k in -2...2 {
                    events.append(WaveEvent(t: t, kind: .scout,
                        options: EnemyOptions(x: x0 + Double(k) * 44, y: -30 - Double(abs(k)) * 30,
                                              vy: 140, path: .straight)))
                }
            case "sine":
                for k in 0..<6 {
                    events.append(WaveEvent(t: t, kind: .zigzag,
                        options: EnemyOptions(x: w / 2, y: -30 - Double(k) * 50, vy: 110, path: .sine,
                                              baseX: w / 2, amp: 150, freq: 1.9, phase: Double(k) * 0.7)))
                }
            case "kamikaze":
                let kn = 2 + min(stage, 3)
                for k in 0..<kn {
                    events.append(WaveEvent(t: t + Double(k) * 0.4, kind: .kamikaze,
                        options: EnemyOptions(x: rng.range(40, w - 40), y: -30, path: .dive)))
                }
            case "shooter":
                let sn = n >= 7 ? 2 : 1
                for k in 0..<sn {
                    let x0 = rng.range(80, w - 80)
                    events.append(WaveEvent(t: t + Double(k) * 0.8, kind: .shooter,
                        options: EnemyOptions(x: x0, y: -40, vy: 90, path: .hover, baseX: x0,
                                              amp: 30, hoverY: rng.range(100, 200), stay: 7)))
                }
            case "heavy":
                let x0 = rng.range(120, w - 120)
                events.append(WaveEvent(t: t, kind: .heavy,
                    options: EnemyOptions(x: x0, y: -50, vy: 70, path: .hover, baseX: x0,
                                          amp: 60, hoverY: 150, stay: 9)))
            default:
                events.append(WaveEvent(t: t, kind: .elite,
                    options: EnemyOptions(x: w / 2, y: -60, vx: 90, path: .sway, hoverY: 150)))
            }
            t += rng.range(2.4, 3.6)
        }
        events.sort { $0.t < $1.t }
        return events
    }

    // MARK: 敌机生成

    @discardableResult
    public func spawnEnemy(_ kind: EnemyKind, options: EnemyOptions = EnemyOptions()) -> Enemy {
        let d = kind.def
        let hp = (d.hp * (1 + 0.2 * Double(stage - 1))).rounded()
        let e = Enemy(kind: kind)
        e.x = options.x
        e.y = options.y
        e.vx = options.vx
        e.vy = options.vy
        e.path = options.path
        e.baseX = options.baseX
        e.amp = options.amp
        e.freq = options.freq
        e.phase = options.phase
        e.hoverY = options.hoverY
        e.stay = options.stay
        e.hp = hp
        e.maxHp = hp
        e.r = d.r
        e.score = d.score
        e.fireT = rng.range(0.5, 1.6)
        enemies.append(e)
        spawnedKinds.insert(kind)
        return e
    }

    public func spawnBoss() {
        let st = stage
        let hp = 900 + 600 * Double(st - 1)
        let names = ["铁幕号", "熔核战舰", "虚空主宰"]
        let mk = (st - 1) / names.count
        let e = Enemy(kind: .boss)
        e.name = names[(st - 1) % names.count] + (mk > 0 ? " · 改\(mk)" : "")
        e.x = layout.width / 2
        e.y = -90
        e.vx = 0
        e.vy = 0
        e.path = .boss
        e.hp = hp
        e.maxHp = hp
        e.r = 60
        e.rx = 112
        e.ry = 56
        e.score = 10000 * st
        e.pat = -1
        e.patT = 1.6
        e.shotT = 0
        e.shotN = 0
        e.angle = 0
        e.hoverY = 150
        e.dying = -1
        e.boomT = 0
        enemies.append(e)
        boss = e
        spawnedKinds.insert(.boss)
    }

    // MARK: 敌机开火

    private func enemyBullet(_ x: Double, _ y: Double, _ vx: Double, _ vy: Double, _ r: Double, _ tint: Tint) {
        enemyBullets.append(EnemyBullet(x: x, y: y, vx: vx, vy: vy, r: r, tint: tint))
    }

    private func aimed(_ x: Double, _ y: Double, _ sp: Double, _ tint: Tint, _ r: Double) {
        let a = atan2(player.y - y, player.x - x)
        enemyBullet(x, y, cos(a) * sp, sin(a) * sp, r, tint)
    }

    private func fan(_ x: Double, _ y: Double, _ n: Int, _ spread: Double, _ sp: Double, _ tint: Tint, _ r: Double) {
        let base = atan2(player.y - y, player.x - x)
        for i in 0..<n {
            let a = base + Double(i - (n - 1) / 2) * spread
            enemyBullet(x, y, cos(a) * sp, sin(a) * sp, r, tint)
        }
    }

    private func ring(_ x: Double, _ y: Double, _ n: Int, _ sp: Double, _ tint: Tint, _ off: Double) {
        for i in 0..<n {
            let a = Double(i) / Double(n) * Double.pi * 2 + off
            enemyBullet(x, y, cos(a) * sp, sin(a) * sp, 5, tint)
        }
    }

    private func enemyFire(_ e: Enemy, _ dt: Double, _ bs: Double, _ cdMul: Double) {
        e.fireT -= dt
        if e.fireT > 0 { return }
        let h = layout.height
        let w = layout.width
        if e.y < 24 || e.y > h * 0.6 || e.x < 10 || e.x > w - 10 {
            e.fireT = 0.2
            return
        }
        let st = stage
        var fired = false
        switch e.kind {
        case .scout:
            e.fireT = rng.range(2.0, 3.2) * cdMul
            if rng.chance(0.65) {
                aimed(e.x, e.y + 12, bs, .softRed, 4)
                fired = true
            }
        case .zigzag:
            e.fireT = rng.range(1.6, 2.6) * cdMul
            enemyBullet(e.x, e.y + 14, 0, bs, 4, .pink)
            fired = true
        case .shooter:
            e.fireT = rng.range(1.6, 2.3) * cdMul
            fan(e.x, e.y + 18, st >= 3 ? 5 : 3, 0.3, bs, .amber, 5)
            fired = true
        case .heavy:
            e.fireT = rng.range(2.2, 2.9) * cdMul
            ring(e.x, e.y + 6, 14 + st * 2, bs * 0.8, .coral, e.t * 0.7)
            fired = true
        case .elite:
            e.fireT = rng.range(1.3, 1.8) * cdMul
            e.pat = (e.pat + 1) % 3
            if e.pat == 0 {
                fan(e.x, e.y + 30, 5, 0.2, bs * 1.05, .gold, 5)
                fired = true
            } else if e.pat == 1 {
                ring(e.x, e.y + 10, 18, bs * 0.8, .violet, e.t)
                fired = true
            } else {
                fan(e.x, e.y + 30, 7, 0.16, bs, .softRed, 4)
                fired = true
            }
        default:
            break
        }
        if fired { firedKinds.insert(e.kind) }
    }

    private func bossFire(_ e: Enemy, _ dt: Double) {
        let st = stage
        let rage = e.hp < e.maxHp * 0.4
        let bs = min(140 + 12 * Double(st), 240)
        e.patT -= dt
        e.shotT -= dt
        if e.patT <= 0 {
            e.pat = (e.pat + 1) % 4
            e.patT = 5.2
            e.shotN = 0
            e.shotT = 0.4
        }
        if e.shotT > 0 { return }
        switch e.pat {
        case 0:
            fan(e.x, e.y + 40, 7 + min(st, 4), 0.2, bs, .softRed, 5)
            e.shotT = 0.55
            e.shotN += 1
            if e.shotN >= 4 { e.patT = min(e.patT, 0.8) }
        case 1:
            ring(e.x, e.y + 20, 20 + st * 2, bs * 0.75, .amber, Double(e.shotN) * 0.16)
            e.shotT = 0.7
            e.shotN += 1
            if e.shotN >= 3 { e.patT = min(e.patT, 0.8) }
        case 2:
            for k in 0..<3 {
                let a = e.angle + Double(k) * Double.pi * 2 / 3
                enemyBullet(e.x + cos(a) * 30, e.y + 30 + sin(a) * 30,
                            cos(a) * bs * 0.8, sin(a) * bs * 0.8, 4, .violet)
            }
            e.angle += 0.32
            e.shotT = 0.07
            e.shotN += 1
            if e.shotN >= 34 { e.patT = min(e.patT, 0.9) }
        default:
            aimed(e.x + (e.shotN % 2 == 1 ? 70 : -70), e.y + 30, bs * 1.15, .pink, 4)
            e.shotT = 0.09
            e.shotN += 1
            if e.shotN >= 24 { e.patT = min(e.patT, 0.9) }
        }
        if rage { e.shotT *= 0.8 }
        firedKinds.insert(.boss)
    }

    // MARK: 敌机更新

    private func updateEnemies(_ dt: Double, active: Bool) {
        let st = stage
        let cdMul = 1 / (1 + 0.1 * Double(st - 1))
        let bs = min(150 + 14 * Double(st), 270)
        var i = enemies.count - 1
        while i >= 0 {
            let e = enemies[i]
            e.t += dt
            if e.flash > 0 { e.flash -= dt }
            if e.flashCd > 0 { e.flashCd -= dt }

            if e.kind == .boss && e.dying >= 0 {
                e.dying -= dt
                e.boomT -= dt
                e.y += 14 * dt
                if e.boomT <= 0 {
                    e.boomT = 0.13
                    explosion(e.x + rng.range(-100, 100), e.y + rng.range(-40, 40), rng.range(14, 30), big: false)
                    shake = max(shake, 8)
                    emit(.boomMedium)
                }
                if e.dying <= 0 {
                    explosion(e.x, e.y, 90, big: true)
                    shake = 26
                    flash = 0.6
                    flashTint = .paleGold
                    dropCoins(e.x, e.y, 14)
                    dropItem(e.x, e.y, .power)
                    removeEnemy(at: i)
                    boss = nil
                }
                i -= 1
                continue
            }

            switch e.path {
            case .straight:
                e.x += e.vx * dt
                e.y += e.vy * dt
            case .sine:
                e.y += e.vy * dt
                e.x = e.baseX + sin(e.t * e.freq + e.phase) * e.amp
            case .dive:
                if e.t < 0.7 {
                    e.y += 120 * dt
                } else if !e.locked {
                    e.locked = true
                    let dx = player.x - e.x
                    let dy = player.y - e.y
                    let d = sqrt(dx * dx + dy * dy) == 0 ? 1 : sqrt(dx * dx + dy * dy)
                    e.vx = dx / d * 400
                    e.vy = dy / d * 400
                    if e.vy < 140 { e.vy = 140 }
                } else {
                    e.x += e.vx * dt
                    e.y += e.vy * dt
                }
            case .hover:
                if e.y < e.hoverY {
                    e.y += min(e.vy * dt, e.hoverY - e.y)
                } else if e.t < e.stay {
                    e.x = e.baseX + sin(e.t * 1.3) * e.amp
                } else {
                    e.y += e.vy * 1.3 * dt
                }
            case .sway:
                if e.y < e.hoverY {
                    e.y += 90 * dt
                } else {
                    e.x += e.vx * dt
                    if e.x < 70 || e.x > layout.width - 70 { e.vx = -e.vx }
                    e.y = e.hoverY + sin(e.t * 1.1) * 18
                }
            case .boss:
                if e.y < e.hoverY {
                    e.y += 60 * dt
                } else {
                    e.x = layout.width / 2 + sin(e.t * 0.5) * (layout.width / 2 - 130)
                }
            }

            if active {
                if e.kind == .boss {
                    if e.y >= e.hoverY { bossFire(e, dt) }
                } else {
                    enemyFire(e, dt, bs, cdMul)
                }
            }

            if e.y > layout.height + 70 || e.x < -90 || e.x > layout.width + 90 {
                if e === boss { boss = nil }
                removeEnemy(at: i)
            }
            i -= 1
        }
    }

    private func removeEnemy(at index: Int) {
        guard index >= 0 && index < enemies.count else { return }
        enemies.swapAt(index, enemies.count - 1)
        enemies.removeLast()
    }

    // MARK: 伤害

    public func damageEnemy(_ e: Enemy, _ dmg: Double, x: Double, y: Double) {
        if e.hp <= 0 { return }
        e.hp -= dmg
        if e.flashCd <= 0 {
            e.flash = 0.05
            e.flashCd = e.kind == .boss ? 0.3 : 0
        }
        spark(x, y, 2, [.iceBlue, .white], 90, 0.25, 2.5)
        if e.hp <= 0 { killEnemy(e) }
    }

    private func killEnemy(_ e: Enemy) {
        e.hp = 0
        kills += 1
        combo += 1
        comboTimer = 3
        let pts = Int((Double(e.score) * (1 + Double(min(combo, 100)) * 0.01)).rounded())
        score += pts
        if e.kind == .boss {
            e.dying = 1.8
            e.boomT = 0
            clearEnemyBullets(withScore: true)
            popup(layout.width / 2, layout.height * 0.36, "击破 \(e.name)  +\(pts)", .gold, 22)
            shake = 18
            return
        }
        let d = e.kind.def
        popup(e.x, e.y - 10, "+\(pts)", .white, 13)
        explosion(e.x, e.y, e.r, big: false)
        dropCoins(e.x, e.y, d.coins)
        dropPity += 1
        if rng.chance(d.drop) || dropPity >= 18 {
            dropPity = 0
            dropItem(e.x, e.y, nil)
        }
        emit(boomSound(forRadius: e.r))
        if let idx = enemies.firstIndex(where: { $0 === e }) { removeEnemy(at: idx) }
    }

    public func damageAllEnemies(_ amount: Double) {
        for e in enemies where e.hp > 0 {
            damageEnemy(e, amount, x: e.x, y: e.y)
        }
    }

    private func clearEnemyBullets(withScore: Bool) {
        for b in enemyBullets {
            spark(b.x, b.y, 1, [.creamGold, .white], 50, 0.4, 3)
            if withScore { score += 5 }
        }
        enemyBullets.removeAll()
    }

    // MARK: 玩家

    private func fireWeapon() {
        let pr = player
        let x = pr.x
        let y = pr.y - 24
        var shots: [(Double, Double, Double, Double)] = []
        switch pr.weapon {
        case 1:
            shots = [(-6, 0, 0, 1), (6, 0, 0, 1)]
        case 2:
            shots = [(0, -4, 0, 1.4), (-12, 6, -0.16, 1), (12, 6, 0.16, 1)]
        case 3, 4:
            shots = [(0, -6, 0, 1.6), (-9, 0, -0.07, 1), (9, 0, 0.07, 1), (-18, 8, -0.24, 1), (18, 8, 0.24, 1)]
        default:
            shots = [(0, -6, 0, 2), (-8, 0, -0.05, 1.5), (8, 0, 0.05, 1.5),
                     (-16, 4, -0.16, 1), (16, 4, 0.16, 1), (-22, 10, -0.3, 1), (22, 10, 0.3, 1)]
        }
        for s in shots {
            playerBullets.append(PlayerBullet(x: x + s.0, y: y + s.1,
                                              vx: sin(s.2) * 760, vy: -cos(s.2) * 760,
                                              dmg: s.3, r: 5, kind: 0))
        }
        shotsFired += 1
    }

    private func spawnMissile(_ x: Double, _ y: Double) {
        var target: Enemy? = nil
        var bd = Double.greatestFiniteMagnitude
        for e in enemies {
            if e.hp <= 0 { continue }
            let dx = x - e.x
            let dy = y - e.y
            let d = dx * dx + dy * dy
            if d < bd { bd = d; target = e }
        }
        let b = PlayerBullet(x: x, y: y, vx: (rng.chance(0.5) ? -1 : 1) * 140, vy: -240,
                             dmg: 5, r: 7, kind: 1)
        b.target = target
        b.life = 3
        playerBullets.append(b)
    }

    private func updatePlayer(_ dt: Double) {
        let pr = player
        if pr.inv > 0 { pr.inv -= dt }
        if pr.shield > 0 { pr.shield -= dt }
        let ox = pr.px
        clampPlayer()
        pr.px = pr.x
        let target = min(max((pr.x - ox) / max(dt, 0.001) * 0.0007, -0.3), 0.3)
        pr.vol += (target - pr.vol) * min(1, dt * 12)

        // 自动开火：全程无需任何按键
        pr.fireT -= dt
        if pr.fireT <= 0 {
            pr.fireT += 0.13
            if pr.fireT < 0 { pr.fireT = 0 }
            fireWeapon()
            if Int(gameTime / 0.13) % 2 == 0 { emit(.shoot) }
        }

        // 僚机
        let nW = pr.weapon >= 5 ? 2 : (pr.weapon >= 3 ? 1 : 0)
        let k = min(1, dt * 10)
        for i in 0..<2 {
            let tx = pr.x + (i == 0 ? -36 : 36)
            let ty = pr.y + 8
            pr.wings[i].x += (tx - pr.wings[i].x) * k
            pr.wings[i].y += (ty - pr.wings[i].y) * k
        }
        pr.wingT -= dt
        if nW > 0 && pr.wingT <= 0 {
            pr.wingT = 0.22
            for j in 0..<nW {
                playerBullets.append(PlayerBullet(x: pr.wings[j].x, y: pr.wings[j].y - 12,
                                                  vx: 0, vy: -760, dmg: 1, r: 4, kind: 0))
            }
        }

        // 追踪导弹
        if pr.weapon >= 4 {
            pr.missileT -= dt
            if pr.missileT <= 0 {
                pr.missileT = 0.9
                spawnMissile(pr.x - 18, pr.y)
                spawnMissile(pr.x + 18, pr.y)
            }
        }
    }

    public func hitPlayer() {
        let pr = player
        if pr.inv > 0 || pr.dead { return }
        if pr.shield > 0 {
            pr.shield = 0
            pr.inv = 1.0
            popup(pr.x, pr.y - 40, "护盾抵消", .paleSky, 16)
            rings.append(Ring(x: pr.x, y: pr.y, r: 20, maxR: 130, life: 0.35, w: 4, tint: .paleSky))
            var i = enemyBullets.count - 1
            while i >= 0 {
                let b = enemyBullets[i]
                if dist2(b.x, b.y, pr.x, pr.y) < 140 * 140 {
                    spark(b.x, b.y, 1, [.paleSky], 50, 0.3, 3)
                    enemyBullets.remove(at: i)
                }
                i -= 1
            }
            emit(.shield)
            return
        }
        pr.lives -= 1
        pr.inv = 2.5
        combo = 0
        shake = 16
        flash = 0.45
        flashTint = .softRed
        clearEnemyBullets(withScore: false)
        explosion(pr.x, pr.y, 26, big: false)
        emit(.hurt)
        if pr.weapon > 1 {
            pr.weapon -= 1
            popup(pr.x, pr.y - 40, "火力下降", .rose, 15)
        }
        if pr.lives <= 0 { gameOver() }
    }

    public func useBomb() {
        guard state == .playing else { return }
        let pr = player
        if pr.bombs <= 0 || pr.dead { return }
        pr.bombs -= 1
        flash = 0.7
        flashTint = .creamGold
        shake = 20
        rings.append(Ring(x: pr.x, y: pr.y, r: 10, maxR: 900, life: 0.7, w: 14, tint: .creamGold))
        clearEnemyBullets(withScore: true)
        var i = enemies.count - 1
        while i >= 0 {
            let e = enemies[i]
            if e.hp > 0 {
                damageEnemy(e, e.kind == .boss ? 90 : 60, x: e.x, y: e.y)
            }
            i -= 1
        }
        pr.inv = max(pr.inv, 1.5)
        popup(layout.width / 2, layout.height * 0.5, "雷霆必杀", .creamGold, 26)
        emit(.bomb)
    }

    private func gameOver() {
        let pr = player
        pr.dead = true
        state = .gameover
        overTime = 0
        explosion(pr.x, pr.y, 60, big: true)
        shake = 22
        clearEnemyBullets(withScore: false)
        newBest = score > best
        if newBest { best = score }
        emit(.over)
    }

    // MARK: 子弹与掉落更新

    private func updatePlayerBullets(_ dt: Double) {
        var i = playerBullets.count - 1
        while i >= 0 {
            let b = playerBullets[i]
            b.px = b.x
            b.py = b.y
            if b.kind == 1 {
                b.life -= dt
                if let tg = b.target, tg.hp > 0 {
                    let a = atan2(tg.y - b.y, tg.x - b.x)
                    let sp = 520.0
                    let k = min(1, dt * 6)
                    b.vx += (cos(a) * sp - b.vx) * k
                    b.vy += (sin(a) * sp - b.vy) * k
                } else {
                    b.vy -= 500 * dt
                }
                if rng.chance(0.6) { spark(b.x, b.y, 1, [.amber, .deepOrange], 20, 0.25, 2.5) }
            }
            b.x += b.vx * dt
            b.y += b.vy * dt
            if b.y < -24 || b.y > layout.height + 24 || b.x < -24 || b.x > layout.width + 24 || (b.kind == 1 && b.life < 0) {
                playerBullets.swapAt(i, playerBullets.count - 1)
                playerBullets.removeLast()
            }
            i -= 1
        }
    }

    private func updateEnemyBullets(_ dt: Double) {
        var i = enemyBullets.count - 1
        while i >= 0 {
            let b = enemyBullets[i]
            b.x += b.vx * dt
            b.y += b.vy * dt
            if b.y < -30 || b.y > layout.height + 30 || b.x < -30 || b.x > layout.width + 30 {
                enemyBullets.swapAt(i, enemyBullets.count - 1)
                enemyBullets.removeLast()
            }
            i -= 1
        }
    }

    private func updatePickups(_ dt: Double) {
        let pr = player
        var i = coinList.count - 1
        while i >= 0 {
            let c = coinList[i]
            let dx = pr.x - c.x
            let dy = pr.y - c.y
            let d2 = dx * dx + dy * dy
            if !pr.dead && (c.pull || d2 < 170 * 170) {
                c.pull = true
                let d = sqrt(d2) == 0 ? 1 : sqrt(d2)
                let k = min(1, dt * 9)
                c.vx += (dx / d * 460 - c.vx) * k
                c.vy += (dy / d * 460 - c.vy) * k
            } else {
                c.vy += (110 - c.vy) * min(1, dt * 3)
                c.vx *= pow(0.96, dt * 60)
            }
            c.x += c.vx * dt
            c.y += c.vy * dt
            if !pr.dead && d2 < 24 * 24 {
                coins += 1
                score += 10
                if gameTime - lastCoinSound >= 0.06 {
                    emit(.coin)
                    lastCoinSound = gameTime
                }
                coinList.remove(at: i)
                i -= 1
                continue
            }
            if c.y > layout.height + 20 {
                coinList.remove(at: i)
            }
            i -= 1
        }

        var j = items.count - 1
        while j >= 0 {
            let it = items[j]
            it.t += dt
            it.y += 80 * dt
            if !pr.dead && dist2(it.x, it.y, pr.x, pr.y) < 32 * 32 {
                applyItem(it.type)
                items.remove(at: j)
                j -= 1
                continue
            }
            if it.y > layout.height + 30 {
                items.remove(at: j)
            }
            j -= 1
        }
    }

    private func updateEffects(_ dt: Double) {
        var i = particles.count - 1
        while i >= 0 {
            let p = particles[i]
            p.life -= dt
            if p.life <= 0 {
                particles.swapAt(i, particles.count - 1)
                particles.removeLast()
                i -= 1
                continue
            }
            let k = pow(p.drag, dt * 60)
            p.vx *= k
            p.vy *= k
            p.x += p.vx * dt
            p.y += p.vy * dt
            i -= 1
        }
        i = rings.count - 1
        while i >= 0 {
            let r = rings[i]
            r.life -= dt
            if r.life <= 0 {
                rings.remove(at: i)
                i -= 1
                continue
            }
            r.r += (r.maxR - r.r) * min(1, dt * 10)
            i -= 1
        }
        i = popups.count - 1
        while i >= 0 {
            let p = popups[i]
            p.life -= dt
            if p.life <= 0 {
                popups.remove(at: i)
                i -= 1
                continue
            }
            p.y -= 36 * dt
            i -= 1
        }
        if shake > 0.05 { shake *= pow(0.02, dt) } else { shake = 0 }
        if flash > 0 { flash = max(0, flash - dt * 1.6) }
        if comboTimer > 0 {
            comboTimer -= dt
            if comboTimer <= 0 { combo = 0 }
        }
    }

    // MARK: 特效生成

    private func dist2(_ ax: Double, _ ay: Double, _ bx: Double, _ by: Double) -> Double {
        let dx = ax - bx
        let dy = ay - by
        return dx * dx + dy * dy
    }

    private func spark(_ x: Double, _ y: Double, _ n: Int, _ colors: [Tint], _ speed: Double, _ life: Double, _ size: Double) {
        if particles.count > 600 { return }
        for _ in 0..<n {
            let a = rng.nextDouble() * Double.pi * 2
            let s = speed * (0.3 + rng.nextDouble() * 0.7)
            particles.append(Particle(x: x, y: y, vx: cos(a) * s, vy: sin(a) * s,
                                      life: life * (0.5 + rng.nextDouble() * 0.5),
                                      size: size * (0.5 + rng.nextDouble()),
                                      tint: colors[rng.index(colors.count)]))
        }
    }

    private func explosion(_ x: Double, _ y: Double, _ size: Double, big: Bool) {
        let n = min(70, Int((size * 0.9).rounded()))
        spark(x, y, n, [.amberLight, .amber, .deepOrange, .fire], 90 + size * 5, 0.35 + size * 0.012, 2 + size * 0.08)
        rings.append(Ring(x: x, y: y, r: size * 0.3, maxR: size * 2.2 + 10, life: 0.3, w: 3, tint: .paleGold))
        if big {
            rings.append(Ring(x: x, y: y, r: 5, maxR: size * 4, life: 0.6, w: 5, tint: .white))
        }
    }

    private func popup(_ x: Double, _ y: Double, _ text: String, _ tint: Tint, _ size: Double) {
        popups.append(Popup(x: min(max(x, 50), layout.width - 50), y: y, text: text, tint: tint, size: size))
    }

    private func dropCoins(_ x: Double, _ y: Double, _ n: Int) {
        for _ in 0..<n {
            coinList.append(Coin(x: x, y: y, vx: rng.range(-90, 90), vy: rng.range(-140, 10)))
        }
    }

    private func rollItem() -> ItemType {
        var opts: [(ItemType, Double)] = [
            (.power, player.weapon < 5 ? 55 : 15),
            (.shield, 20),
            (.bomb, player.bombs < player.maxBombs ? 18 : 5)
        ]
        if player.lives < player.maxLives { opts.append((.life, 14)) }
        var sum = 0.0
        for o in opts { sum += o.1 }
        var r = rng.nextDouble() * sum
        for o in opts {
            r -= o.1
            if r <= 0 { return o.0 }
        }
        return opts[0].0
    }

    private func dropItem(_ x: Double, _ y: Double, _ type: ItemType?) {
        items.append(ItemDrop(x: min(max(x, 24), layout.width - 24), y: y, type: type ?? rollItem()))
    }

    public func applyItem(_ type: ItemType) {
        let pr = player
        switch type {
        case .power:
            if pr.weapon < 5 {
                pr.weapon += 1
                popup(pr.x, pr.y - 40, "火力 Lv.\(pr.weapon)", .amber, 17)
            } else {
                score += 500
                popup(pr.x, pr.y - 40, "满级 +500", .amber, 17)
            }
        case .shield:
            pr.shield = 10
            popup(pr.x, pr.y - 40, "护盾", .paleSky, 17)
        case .bomb:
            pr.bombs = min(pr.maxBombs, pr.bombs + 1)
            popup(pr.x, pr.y - 40, "必杀 +1", .rose, 17)
        case .life:
            pr.lives = min(pr.maxLives, pr.lives + 1)
            popup(pr.x, pr.y - 40, "生命 +1", .mint, 17)
        }
        emit(.power)
    }

    // MARK: 碰撞

    private func collide() {
        let pr = player
        var i = playerBullets.count - 1
        while i >= 0 {
            let b = playerBullets[i]
            let mx = (b.x + b.px) / 2
            let my = (b.y + b.py) / 2
            var hitIdx = -1
            for j in 0..<enemies.count {
                let e = enemies[j]
                if e.hp <= 0 { continue }
                var hit = false
                if e.kind == .boss {
                    let ex = (b.x - e.x) / e.rx
                    let ey = (b.y - e.y) / e.ry
                    let ex2 = (mx - e.x) / e.rx
                    let ey2 = (my - e.y) / e.ry
                    hit = ex * ex + ey * ey < 1 || ex2 * ex2 + ey2 * ey2 < 1
                } else {
                    let rr = (e.r + b.r) * (e.r + b.r)
                    hit = dist2(b.x, b.y, e.x, e.y) < rr || dist2(mx, my, e.x, e.y) < rr
                }
                if hit { hitIdx = j; break }
            }
            if hitIdx >= 0 {
                let e = enemies[hitIdx]
                damageEnemy(e, b.dmg, x: b.x, y: b.y)
                playerBullets.swapAt(i, playerBullets.count - 1)
                playerBullets.removeLast()
            }
            i -= 1
        }
        if pr.dead { return }

        var k = enemyBullets.count - 1
        while k >= 0 {
            let b = enemyBullets[k]
            let hr = b.r * 0.8 + 4
            if dist2(b.x, b.y, pr.x, pr.y) < hr * hr {
                enemyBullets.remove(at: k)
                hitPlayer()
                break
            }
            k -= 1
        }
        if pr.dead || pr.inv > 0 { return }

        var j = enemies.count - 1
        while j >= 0 {
            let e = enemies[j]
            if e.hp <= 0 { j -= 1; continue }
            var touch = false
            if e.kind == .boss {
                let qx = (pr.x - e.x) / (e.rx + 8)
                let qy = (pr.y - e.y) / (e.ry + 8)
                touch = qx * qx + qy * qy < 1
            } else {
                let tr = e.r * 0.8 + pr.r
                touch = dist2(pr.x, pr.y, e.x, e.y) < tr * tr
            }
            if touch {
                hitPlayer()
                if !pr.dead && e.kind != .boss && e.hp > 0 { killEnemy(e) }
                break
            }
            j -= 1
        }
    }

    // MARK: HUD 几何（界面层与命中测试共用同一份）

    public var hudScoreY: Double { layout.safeTop + 12 }
    public var hudBestY: Double { layout.safeTop + 38 }
    public var hudStageY: Double { layout.safeTop + 14 }
    public var hudComboY: Double { layout.safeTop + 34 }
    public var hudHeartsY: Double { layout.safeTop + 22 }
    public var hudCoinsY: Double { layout.safeTop + 40 }
    public var hudBossBarY: Double { layout.safeTop + 62 }
    public var hudWeaponY: Double { layout.height - layout.safeBottom - 24 }
    public var pauseButtonRect: Rect { Rect(x: 8, y: layout.safeTop + 52, width: 36, height: 36) }
    public var bombButtonRect: Rect {
        Rect(x: layout.width - 86, y: layout.height - layout.safeBottom - 96, width: 68, height: 68)
    }
    public var bombButtonCenter: Point {
        Point(x: bombButtonRect.centerX, y: bombButtonRect.centerY)
    }

    // MARK: 按钮

    public func buttons() -> [UIButton] {
        var list: [UIButton] = []
        let off = layout.designOffsetY
        switch state {
        case .menu:
            list.append(UIButton(id: "start",
                                rect: Rect(x: layout.width / 2 - 110, y: 262 + off, width: 220, height: 58),
                                title: "开 始 游 戏", action: .start))
            list.append(UIButton(id: "mute",
                                rect: Rect(x: layout.width - 104, y: layout.safeTop + 6, width: 90, height: 30),
                                title: muted ? "音效：关" : "音效：开", action: .toggleMute))
        case .playing:
            list.append(UIButton(id: "pause", rect: pauseButtonRect, title: "暂停", action: .pause))
            list.append(UIButton(id: "bomb", rect: bombButtonRect,
                                title: "必杀 ×\(player.bombs)", action: .useBomb))
        case .paused:
            list.append(UIButton(id: "resume",
                                rect: Rect(x: layout.width / 2 - 100, y: 372 + off, width: 200, height: 56),
                                title: "继 续 游 戏", action: .resume))
            list.append(UIButton(id: "mute",
                                rect: Rect(x: layout.width / 2 - 45, y: 484 + off, width: 90, height: 30),
                                title: muted ? "音效：关" : "音效：开", action: .toggleMute))
        case .gameover:
            if overTime > 0.8 {
                list.append(UIButton(id: "restart",
                                    rect: Rect(x: layout.width / 2 - 100, y: 458 + off, width: 200, height: 54),
                                    title: "再 来 一 局", action: .restart))
            }
        }
        return list
    }

    @discardableResult
    public func tap(x: Double, y: Double) -> Bool {
        for b in buttons() where b.rect.contains(x: x, y: y) {
            perform(b.action)
            return true
        }
        return false
    }

    private func perform(_ action: ButtonAction) {
        switch action {
        case .start, .restart:
            startGame()
        case .pause:
            pauseGame()
        case .resume:
            resumeGame()
        case .toggleMute:
            toggleMute()
        case .useBomb:
            useBomb()
        }
    }

    // MARK: 相对拖动输入

    public func dragBegan(x: Double, y: Double) {
        dragBlocked = false
        for b in buttons() where b.rect.contains(x: x, y: y) {
            dragBlocked = true
            break
        }
    }

    public func dragMoved(dx: Double, dy: Double) {
        guard state == .playing, !dragBlocked else { return }
        player.x += dx
        player.y += dy
        clampPlayer()
    }

    public func dragEnded() {
        dragBlocked = false
    }

    // MARK: 音效队列

    private func emit(_ event: SoundEvent) {
        soundEvents.append(event)
    }

    private func boomSound(forRadius r: Double) -> SoundEvent {
        if r < 20 { return .boomSmall }
        if r < 35 { return .boomMedium }
        return .boomLarge
    }

    public func takeSoundEvents() -> [SoundEvent] {
        let out = soundEvents
        soundEvents.removeAll()
        return out
    }
}
