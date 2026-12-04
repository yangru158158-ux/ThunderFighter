// 雷霆战机（ThunderFighter）核心逻辑回归测试。
// 只用 GameCore / SoundSynth 的公开接口跑断言；失败打印 [FAIL] 并以非零码退出。
// 编译运行：scripts\local_logic_tests.cmd
import Foundation

@main
enum GameLogicTest {

    private static var passed = 0
    private static var failures: [String] = []

    private static func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
        if condition() {
            passed += 1
            print("[PASS] \(message)")
        } else {
            failures.append(message)
            print("[FAIL] \(message)")
        }
    }

    private static func info(_ message: String) {
        print("[INFO] \(message)")
    }

    /// 已经进入游戏状态的核心（480x800，无刘海/底部横条）。
    private static func makeCore(seed: UInt64) -> GameCore {
        let core = GameCore(seed: seed)
        core.layout(width: 480, height: 800, safeTop: 0, safeBottom: 0)
        core.startGame()
        return core
    }

    static func main() {
        testAutoFire()
        testPowerItem()
        testShield()
        testBombItem()
        testLifeItem()
        testEnemyKinds()
        testBossClear()
        testGameOverAndRestart()
        testSeedDeterminism()
        testButtons()
        testBombClearsBullets()
        testDragBounds()
        testSoundSynth()

        print("----")
        if failures.isEmpty {
            print("[OK] 全部通过：\(passed) 项断言")
            exit(0)
        } else {
            print("[FAIL] \(failures.count) 项失败（通过 \(passed) 项）")
            for f in failures { print("   - \(f)") }
            exit(1)
        }
    }

    // MARK: - (a) 开始后不按键推进 2 秒，玩家子弹数不少于 10

    private static func testAutoFire() {
        let core = makeCore(seed: 0xA11CE)
        var maxLive = 0
        var created = 0
        var previous = 0
        for _ in 0..<80 {
            core.step(dt: 0.025)
            let live = core.playerBullets.count
            if live > previous { created += live - previous }
            previous = live
            if live > maxLive { maxLive = live }
        }
        expect(core.shotsFired >= 10,
               "2 秒无操作自动开火 \(core.shotsFired) 次（≥10，网页同频 0.13s/发）")
        expect(core.shotsFired >= 14,
               "自动开火频率与网页实测一致（网页 2 秒 14 发，本核心 \(core.shotsFired) 发）")
        expect(created >= 10,
               "2 秒内累计生成玩家子弹 \(created) 发（≥10）")
        expect(maxLive >= 5,
               "屏幕上同时存活的玩家子弹峰值 \(maxLive) 发（≥5，子弹不再被立刻回收）")
    }

    // MARK: - (b) 火力道具能升到 5 级；满级后再吃加 500 分

    private static func testPowerItem() {
        let core = makeCore(seed: 0xB0B)
        for level in 2...5 {
            core.applyItem(.power)
            expect(core.player.weapon == level, "火力道具升到 Lv.\(level)")
        }
        let scoreBefore = core.score
        core.applyItem(.power)
        expect(core.player.weapon == 5, "火力满级后不再提升")
        expect(core.score == scoreBefore + 500,
               "火力满级后再吃加 500 分（+\(core.score - scoreBefore)）")
    }

    // MARK: - (c) 护盾能抵消一次中弹（不掉命）

    private static func testShield() {
        let core = makeCore(seed: 0xC0DE)
        let livesBefore = core.player.lives
        core.applyItem(.shield)
        expect(core.player.shield > 0, "护盾道具生效（shield=\(core.player.shield)）")
        core.player.inv = 0
        core.hitPlayer()
        expect(core.player.lives == livesBefore,
               "护盾抵消中弹后生命不变（\(livesBefore) → \(core.player.lives)）")
        expect(core.player.shield == 0, "护盾抵消后归零")
        core.player.inv = 0
        core.hitPlayer()
        expect(core.player.lives == livesBefore - 1,
               "没有护盾时中弹掉 1 命（\(core.player.lives)）")
    }

    // MARK: - (d) 必杀道具加 1，上限 5

    private static func testBombItem() {
        let core = makeCore(seed: 0xD00D)
        let start = core.player.bombs
        core.applyItem(.bomb)
        expect(core.player.bombs == start + 1,
               "必杀道具 +1（\(start) → \(core.player.bombs)）")
        while core.player.bombs < core.player.maxBombs {
            core.applyItem(.bomb)
        }
        expect(core.player.bombs == 5, "必杀道具能升到上限 5")
        core.applyItem(.bomb)
        expect(core.player.bombs == 5, "必杀道具不超过上限 5")
    }

    // MARK: - (e) 生命道具加 1，上限 5

    private static func testLifeItem() {
        let core = makeCore(seed: 0xE0E0)
        let start = core.player.lives
        core.applyItem(.life)
        expect(core.player.lives == start + 1,
               "生命道具 +1（\(start) → \(core.player.lives)）")
        while core.player.lives < core.player.maxLives {
            core.applyItem(.life)
        }
        expect(core.player.lives == 5, "生命道具能升到上限 5")
        core.applyItem(.life)
        expect(core.player.lives == 5, "生命道具不超过上限 5")
    }

    // MARK: - (f) 6 种敌机都会出现并且都会开火

    private static func testEnemyKinds() {
        let core = makeCore(seed: 0xF1F1)
        core.player.inv = 120
        let kinds = EnemyKind.allCases.filter { $0 != .boss }
        for (i, kind) in kinds.enumerated() {
            core.spawnEnemy(kind,
                            options: EnemyOptions(x: 30 + Double(i) * 80, y: 200, vy: 0, path: .straight))
        }
        for _ in 0..<600 {
            core.step(dt: 0.025)
        }
        let missing = kinds.filter { !core.spawnedKinds.contains($0) }
        expect(missing.isEmpty,
               "6 种敌机全部出现过（缺：\(missing.map { "\($0)" }.joined(separator: ","))）")
        let shooters = kinds.filter { $0.canShoot }
        let silent = shooters.filter { !core.firedKinds.contains($0) }
        expect(silent.isEmpty,
               "可远程开火的机型全部开过火（缺：\(silent.map { "\($0)" }.joined(separator: ","))）")
        expect(!core.firedKinds.contains(.kamikaze),
               "自爆机只冲撞不开火（核心设计如此：canShoot == false）")
    }

    // MARK: - (g) Boss 被击破后进入下一关，Boss 清空，掉落金币和一个火力道具

    private static func testBossClear() {
        let core = makeCore(seed: 0xB055)
        core.player.inv = 120
        let stageBefore = core.stage
        core.director.phase = .boss
        core.spawnBoss()
        expect(core.boss != nil, "Boss 出场")
        core.damageAllEnemies(99999)
        var t = 0.0
        while core.boss != nil && t < 8 {
            core.step(dt: 0.025)
            t += 0.025
        }
        expect(core.boss == nil, "Boss 被击破后清空")
        expect(!core.enemies.contains { $0.kind == .boss }, "场上不再有 Boss")
        core.step(dt: 0.025)
        expect(core.stage == stageBefore + 1,
               "击破 Boss 后进入下一关（第 \(stageBefore) 关 → 第 \(core.stage) 关）")
        expect(!core.coinList.isEmpty, "Boss 掉落金币（场上待拾取 \(core.coinList.count) 枚）")
        expect(core.items.contains { $0.type == .power }, "Boss 掉落一个火力道具")
    }

    // MARK: - (h) 玩家坠毁后进入结算；重新开始后状态全新

    private static func testGameOverAndRestart() {
        let core = makeCore(seed: 0x0A0)
        core.player.inv = 0
        core.player.lives = 1
        core.hitPlayer()
        expect(core.state == .gameover, "玩家坠毁后进入结算")
        expect(core.player.dead, "玩家标记为阵亡")
        core.startGame()
        expect(core.state == .playing, "重新开始后回到游戏状态")
        expect(core.score == 0 && core.coins == 0 && core.kills == 0
               && core.stage == 1 && core.wave == 0,
               "重新开始后分数/金币/击杀/关卡全部归零")
        expect(core.player.lives == 3 && core.player.weapon == 1 && core.player.bombs == 2
               && !core.player.dead,
               "重新开始后玩家属性复位（3 命 / 火 1 / 必杀 2）")
        expect(core.enemies.isEmpty && core.playerBullets.isEmpty && core.enemyBullets.isEmpty
               && core.items.isEmpty && core.coinList.isEmpty,
               "重新开始后战场清空")
    }

    // MARK: - (i) 同一种子两次运行结果一致

    private static func testSeedDeterminism() {
        let first = runSignature(seed: 0x5EED_1234)
        let second = runSignature(seed: 0x5EED_1234)
        expect(first == second, "同一种子两次运行结果一致")
        let other = runSignature(seed: 0x5EED_9999)
        expect(first != other, "不同种子结果不同（随机源确实生效）")
    }

    private static func runSignature(seed: UInt64) -> String {
        let core = GameCore(seed: seed)
        core.layout(width: 480, height: 800, safeTop: 0, safeBottom: 0)
        core.startGame()
        var parts: [String] = []
        for i in 0..<400 {
            core.step(dt: 0.025)
            if i % 40 == 0 {
                parts.append("\(core.score),\(core.kills),\(core.coins),\(core.stage),"
                             + "\(core.enemies.count),\(core.enemyBullets.count),"
                             + "\(core.playerBullets.count),\(core.spawnedKinds.count),"
                             + "\(core.firedKinds.count)")
            }
        }
        parts.append("final:\(core.score),\(core.kills),\(core.coins),\(core.state.rawValue)")
        return parts.joined(separator: "|")
    }

    // MARK: - (j) 按钮命中测试

    private static func testButtons() {
        let core = GameCore(seed: 0xB0110)
        core.layout(width: 480, height: 800, safeTop: 0, safeBottom: 0)
        expect(core.state == .menu, "初始为菜单状态")
        guard let menuMute = core.buttons().first(where: { $0.id == "mute" }) else {
            expect(false, "菜单显示静音按钮")
            return
        }
        expect(true, "菜单显示静音按钮")
        let menuMutedBefore = core.muted
        core.tap(x: menuMute.rect.centerX, y: menuMute.rect.centerY)
        expect(core.muted != menuMutedBefore, "菜单点静音按钮切换静音状态")
        core.tap(x: menuMute.rect.centerX, y: menuMute.rect.centerY)
        expect(core.muted == menuMutedBefore, "菜单再点一次静音按钮切回原状态")
        guard let startBtn = core.buttons().first(where: { $0.id == "start" }) else {
            expect(false, "菜单有「开始游戏」按钮")
            return
        }
        expect(true, "菜单有「开始游戏」按钮")
        let hitStart = core.tap(x: startBtn.rect.centerX, y: startBtn.rect.centerY)
        expect(hitStart && core.state == .playing, "菜单点开始进入游戏")

        guard let pauseBtn = core.buttons().first(where: { $0.id == "pause" }) else {
            expect(false, "游戏中显示暂停按钮")
            return
        }
        expect(true, "游戏中显示暂停按钮")
        core.tap(x: pauseBtn.rect.centerX, y: pauseBtn.rect.centerY)
        expect(core.state == .paused, "游戏中点暂停按钮能暂停")

        guard let muteBtn = core.buttons().first(where: { $0.id == "mute" }) else {
            expect(false, "暂停界面显示静音按钮")
            return
        }
        expect(true, "暂停界面显示静音按钮")
        let mutedBefore = core.muted
        core.tap(x: muteBtn.rect.centerX, y: muteBtn.rect.centerY)
        expect(core.muted != mutedBefore, "点静音按钮切换静音状态")
        if let again = core.buttons().first(where: { $0.id == "mute" }) {
            core.tap(x: again.rect.centerX, y: again.rect.centerY)
        }
        expect(core.muted == mutedBefore, "再点一次静音按钮切回原状态")

        guard let resumeBtn = core.buttons().first(where: { $0.id == "resume" }) else {
            expect(false, "暂停界面显示继续按钮")
            return
        }
        expect(true, "暂停界面显示继续按钮")
        core.tap(x: resumeBtn.rect.centerX, y: resumeBtn.rect.centerY)
        expect(core.state == .playing, "点继续按钮恢复游戏")
    }

    // MARK: - (k) 必杀能清空敌弹

    private static func testBombClearsBullets() {
        let core = makeCore(seed: 0xB0B0)
        core.player.inv = 120
        for i in 0..<3 {
            core.spawnEnemy(.shooter,
                            options: EnemyOptions(x: 80 + Double(i) * 140, y: 200, vy: 0, path: .straight))
        }
        var t = 0.0
        while core.enemyBullets.isEmpty && t < 15 {
            core.step(dt: 0.025)
            t += 0.025
        }
        expect(!core.enemyBullets.isEmpty,
               "敌机开火产生敌弹（\(core.enemyBullets.count) 发）")
        let bombsBefore = core.player.bombs
        core.useBomb()
        expect(core.enemyBullets.isEmpty, "必杀清空敌弹")
        expect(core.player.bombs == bombsBefore - 1,
               "必杀消耗 1 枚（\(bombsBefore) → \(core.player.bombs)）")
    }

    // MARK: - (l) 拖动输入能移动玩家且不会出界

    private static func testDragBounds() {
        let core = makeCore(seed: 0xD4A6)
        let bounds = core.playerBounds
        let x0 = core.player.x
        core.dragBegan(x: core.player.x, y: core.player.y)
        core.dragMoved(dx: 300, dy: 0)
        expect(core.player.x > x0, "拖动输入能移动玩家（\(x0) → \(core.player.x)）")
        expect(core.player.x <= bounds.maxX + 0.001,
               "向右拖动不出右边界（x=\(core.player.x) ≤ \(bounds.maxX)）")
        core.dragMoved(dx: -2000, dy: -2000)
        expect(core.player.x >= bounds.minX - 0.001,
               "向左拖动不出左边界（x=\(core.player.x) ≥ \(bounds.minX)）")
        expect(core.player.y >= bounds.minY - 0.001,
               "向上拖动不出上边界（y=\(core.player.y) ≥ \(bounds.minY)）")
        core.dragMoved(dx: 0, dy: 5000)
        expect(core.player.y <= bounds.maxY + 0.001,
               "向下拖动不出下边界（y=\(core.player.y) ≤ \(bounds.maxY)）")
        core.dragEnded()
        core.dragMoved(dx: 100, dy: 0)
        expect(core.player.x <= bounds.maxX + 0.001 && core.player.y <= bounds.maxY + 0.001,
               "拖动结束后玩家仍在边界内")
    }

    // MARK: - (m) 每种 SoundEvent 都能合成非空 PCM，长度不超过 2 秒

    private static func testSoundSynth() {
        let events = SoundSynth.allEvents()
        expect(events.count == SoundEvent.allCases.count,
               "音效事件清单完整（\(events.count) 种）")
        for event in events {
            let pcm = SoundSynth.samples(for: event, sampleRate: 44100)
            expect(!pcm.isEmpty, "\(event) 合成非空 PCM（\(pcm.count) 采样）")
            expect(pcm.count <= 44100 * 2,
                   "\(event) 长度不超过 2 秒（\(Double(pcm.count) / 44100.0) 秒）")
            let peak = pcm.map { abs(Int($0)) }.max() ?? 0
            expect(peak > 100, "\(event) PCM 有有效波形（峰值 \(peak)）")
        }
        let half = SoundSynth.samples(for: .shoot, sampleRate: 22050)
        let full = SoundSynth.samples(for: .shoot, sampleRate: 44100)
        expect(half.count < full.count, "采样率越低合成长度越短")
        let core = makeCore(seed: 0x5017)
        let emitted = core.takeSoundEvents()
        expect(emitted.contains(.start), "开局发出 start 音效事件")
    }
}
