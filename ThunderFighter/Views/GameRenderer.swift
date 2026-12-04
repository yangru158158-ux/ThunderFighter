import Foundation
import SwiftUI

// MARK: - 颜色工具

extension Color {
    init(rgb: RGB, alpha: Double = 1) {
        self.init(red: rgb.r / 255.0, green: rgb.g / 255.0, blue: rgb.b / 255.0, opacity: alpha)
    }

    init(tint: Tint, alpha: Double = 1) {
        self.init(rgb: tint.rgb, alpha: alpha)
    }
}

// MARK: - 渲染器

/// 把核心状态画到 SwiftUI Canvas 上，绘制顺序与参考实现一致。
enum GameRenderer {
    // MARK: 基础工具

    static func pt(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: CGFloat(x), y: CGFloat(y))
    }

    static func rc(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> CGRect {
        CGRect(x: CGFloat(x), y: CGFloat(y), width: CGFloat(width), height: CGFloat(height))
    }

    /// 与参考实现一致的十六进制颜色
    static func hex(_ value: UInt32, alpha: Double = 1) -> Color {
        let red = Double((value >> 16) & 0xFF) / 255.0
        let green = Double((value >> 8) & 0xFF) / 255.0
        let blue = Double(value & 0xFF) / 255.0
        return Color(red: red, green: green, blue: blue, opacity: alpha)
    }

    static func label(_ ctx: inout GraphicsContext, _ string: String,
                      size: Double, weight: Font.Weight = .bold,
                      color: Color, x: Double, y: Double,
                      anchor: UnitPoint = .center) {
        let text = Text(string)
            .font(.system(size: CGFloat(size), weight: weight))
            .foregroundColor(color)
        ctx.draw(text, at: pt(x, y), anchor: anchor)
    }

    // MARK: 总入口

    static func render(_ ctx: inout GraphicsContext, core: GameCore, board: BoardGeometry) {
        drawBackground(&ctx, core: core, board: board)

        switch core.state {
        case .menu:
            drawMenu(&ctx, core: core, board: board)
            drawButtons(&ctx, core: core)
            return
        case .playing, .paused, .gameover:
            break
        }

        // 震屏
        let shake = core.shake
        if shake > 0.3 {
            ctx.translateBy(x: CGFloat(Double.random(in: -shake...shake) * 0.5),
                            y: CGFloat(Double.random(in: -shake...shake) * 0.5))
        }

        drawPickups(&ctx, core: core)
        drawPlayerBullets(&ctx, core: core)
        drawEnemies(&ctx, core: core)
        drawPlayer(&ctx, core: core)
        drawEnemyBullets(&ctx, core: core)
        drawEffects(&ctx, core: core)

        // 爆炸闪光
        if core.flash > 0 {
            var flashShape = Path()
            flashShape.addRect(rc(0, 0, BoardGeometry.logicalWidth, board.logicalHeight))
            let alpha = min(0.8, core.flash)
            ctx.fill(flashShape, with: .color(Color(tint: core.flashTint, alpha: alpha)))
        }

        drawHUD(&ctx, core: core)

        if let banner = core.banner {
            drawBanner(&ctx, banner: banner, core: core, board: board)
        }

        switch core.state {
        case .paused:
            drawPause(&ctx, core: core, board: board)
        case .gameover:
            drawGameOver(&ctx, core: core, board: board)
        case .menu, .playing:
            break
        }

        // 按钮画在最上层，避免被暂停 / 结算面板盖住
        drawButtons(&ctx, core: core)
    }

    // MARK: 背景

    private static func drawBackground(_ ctx: inout GraphicsContext, core: GameCore, board: BoardGeometry) {
        let theme = core.theme
        var backdrop = Path()
        backdrop.addRect(rc(0, 0, BoardGeometry.logicalWidth, board.logicalHeight))
        ctx.fill(backdrop, with: .linearGradient(
            Gradient(colors: [Color(rgb: theme.top), Color(rgb: theme.bot)]),
            startPoint: pt(0, 0),
            endPoint: pt(0, board.logicalHeight)))

        // 星云
        for nebula in core.nebulas {
            var cloud = Path()
            cloud.addEllipse(in: rc(nebula.x - nebula.r, nebula.y - nebula.r,
                                     nebula.r * 2, nebula.r * 2))
            ctx.fill(cloud, with: .radialGradient(
                Gradient(colors: [Color(rgb: theme.neb, alpha: 0.22), Color(rgb: theme.neb, alpha: 0)]),
                center: pt(nebula.x, nebula.y),
                startRadius: 0,
                endRadius: CGFloat(nebula.r)))
        }

        // 星点
        for star in core.stars {
            let twinkle = 0.65 + 0.35 * sin(star.tw + core.time * 2.2)
            let alpha = max(0, min(1, star.alpha * twinkle))
            var dot = Path()
            dot.addEllipse(in: rc(star.x - star.size / 2, star.y - star.size / 2,
                                  star.size, star.size))
            ctx.fill(dot, with: .color(Color(red: 1, green: 1, blue: 1, opacity: alpha)))
        }
    }

    // MARK: 玩家

    private static func drawShip(_ ctx: inout GraphicsContext, x: Double, y: Double,
                                  tilt: Double, time: Double) {
        var canvas = ctx
        canvas.translateBy(x: CGFloat(x), y: CGFloat(y))
        canvas.scaleBy(x: CGFloat(max(0.2, 1 - abs(tilt))), y: 1)

        let flame = 9 + sin(time * 42) * 4

        var outerFlame = Path()
        outerFlame.move(to: pt(-7, 20))
        outerFlame.addLine(to: pt(0, 28 + flame))
        outerFlame.addLine(to: pt(7, 20))
        outerFlame.closeSubpath()
        canvas.fill(outerFlame, with: .color(hex(0xff9f1c)))

        var innerFlame = Path()
        innerFlame.move(to: pt(-4, 20))
        innerFlame.addLine(to: pt(0, 20 + flame))
        innerFlame.addLine(to: pt(4, 20))
        innerFlame.closeSubpath()
        canvas.fill(innerFlame, with: .color(hex(0xfff3b0)))

        var body = Path()
        body.move(to: pt(0, -10))
        body.addLine(to: pt(25, 12))
        body.addLine(to: pt(25, 20))
        body.addLine(to: pt(7, 14))
        body.addLine(to: pt(-7, 14))
        body.addLine(to: pt(-25, 20))
        body.addLine(to: pt(-25, 12))
        body.closeSubpath()
        canvas.fill(body, with: .color(hex(0x2f6fd6)))

        var leftWing = Path()
        leftWing.move(to: pt(-22, 13))
        leftWing.addLine(to: pt(-14, 7))
        leftWing.addLine(to: pt(-15, 12))
        leftWing.addLine(to: pt(-10, 12))
        leftWing.addLine(to: pt(-19, 19))
        leftWing.addLine(to: pt(-18, 14))
        leftWing.closeSubpath()
        canvas.fill(leftWing, with: .color(hex(0xffd23f)))

        var rightWing = Path()
        rightWing.move(to: pt(22, 13))
        rightWing.addLine(to: pt(14, 7))
        rightWing.addLine(to: pt(15, 12))
        rightWing.addLine(to: pt(10, 12))
        rightWing.addLine(to: pt(19, 19))
        rightWing.addLine(to: pt(18, 14))
        rightWing.closeSubpath()
        canvas.fill(rightWing, with: .color(hex(0xffd23f)))

        var cockpit = Path()
        cockpit.move(to: pt(0, -27))
        cockpit.addLine(to: pt(7, -8))
        cockpit.addLine(to: pt(8, 16))
        cockpit.addLine(to: pt(0, 22))
        cockpit.addLine(to: pt(-8, 16))
        cockpit.addLine(to: pt(-7, -8))
        cockpit.closeSubpath()
        canvas.fill(cockpit, with: .color(hex(0xeaf5ff)))

        var canopy = Path()
        canopy.addEllipse(in: rc(-3.2, -15, 6.4, 16))
        canvas.fill(canopy, with: .color(hex(0x39d5ff)))
    }

    private static func drawWingman(_ ctx: inout GraphicsContext, x: Double, y: Double) {
        var shape = Path()
        shape.move(to: pt(x, y - 11))
        shape.addLine(to: pt(x + 8, y + 6))
        shape.addLine(to: pt(x, y + 3))
        shape.addLine(to: pt(x - 8, y + 6))
        shape.closeSubpath()
        ctx.fill(shape, with: .color(hex(0x7fe3ff)))

        var bright = Path()
        bright.addRect(rc(x - 1.5, y - 6, 3, 6))
        ctx.fill(bright, with: .color(Color.white))
    }

    private static func drawPlayer(_ ctx: inout GraphicsContext, core: GameCore) {
        let player = core.player
        if player.dead { return }

        var wingCount = 0
        if player.weapon >= 5 { wingCount = 2 } else if player.weapon >= 3 { wingCount = 1 }
        let shown = min(wingCount, player.wings.count)
        for index in 0..<shown {
            let wing = player.wings[index]
            drawWingman(&ctx, x: wing.x, y: wing.y)
        }

        // 无敌状态下闪烁
        let blink = player.inv > 0 && Int(core.time * 18) % 2 == 0
        if !blink {
            drawShip(&ctx, x: player.x, y: player.y, tilt: player.vol, time: core.time)
        }

        var dot = Path()
        dot.addEllipse(in: rc(player.x - 3, player.y - 3, 6, 6))
        ctx.fill(dot, with: .color(Color.white))
        ctx.stroke(dot, with: .color(hex(0xff4d6d)), lineWidth: CGFloat(1.5))

        // 护盾
        if player.shield > 0 {
            let alpha = player.shield < 2 ? 0.35 + 0.35 * sin(core.time * 20) : 0.75
            var shield = Path()
            shield.addEllipse(in: rc(player.x - 34, player.y - 34, 68, 68))
            ctx.fill(shield, with: .color(Color(red: 80.0 / 255.0, green: 170.0 / 255.0, blue: 1,
                                             opacity: alpha * 0.25)))
            ctx.stroke(shield, with: .color(Color(red: 140.0 / 255.0, green: 210.0 / 255.0, blue: 1,
                                                  opacity: alpha)),
                       lineWidth: CGFloat(2.5))
        }
    }

    // MARK: 敌机

    private static func drawEnemies(_ ctx: inout GraphicsContext, core: GameCore) {
        for enemy in core.enemies {
            drawEnemy(&ctx, enemy: enemy)
        }
    }

    private static func drawEnemy(_ ctx: inout GraphicsContext, enemy: Enemy) {
        let flashing = enemy.flash > 0
        var canvas = ctx
        canvas.translateBy(x: CGFloat(enemy.x), y: CGFloat(enemy.y))

        switch enemy.kind {
        case .scout:
            var shape = Path()
            shape.move(to: pt(0, 16))
            shape.addLine(to: pt(14, -6))
            shape.addLine(to: pt(5, -2))
            shape.addLine(to: pt(0, -14))
            shape.addLine(to: pt(-5, -2))
            shape.addLine(to: pt(-14, -6))
            shape.closeSubpath()
            canvas.fill(shape, with: .color(flashing ? Color.white : hex(0xe5484d)))

            var inner = Path()
            inner.move(to: pt(0, 10))
            inner.addLine(to: pt(4, -2))
            inner.addLine(to: pt(-4, -2))
            inner.closeSubpath()
            canvas.fill(inner, with: .color(flashing ? Color.white : hex(0xffb3b3)))

            var eye = Path()
            eye.addEllipse(in: rc(-2.5, -1.5, 5, 5))
            canvas.fill(eye, with: .color(hex(0x2b0d12)))

        case .zigzag:
            var shape = Path()
            shape.move(to: pt(0, 17))
            shape.addLine(to: pt(10, 2))
            shape.addLine(to: pt(17, -10))
            shape.addLine(to: pt(6, -8))
            shape.addLine(to: pt(0, -15))
            shape.addLine(to: pt(-6, -8))
            shape.addLine(to: pt(-17, -10))
            shape.addLine(to: pt(-10, 2))
            shape.closeSubpath()
            canvas.fill(shape, with: .color(flashing ? Color.white : hex(0x9b5de5)))

            var inner = Path()
            inner.move(to: pt(0, 9))
            inner.addLine(to: pt(5, -2))
            inner.addLine(to: pt(0, -9))
            inner.addLine(to: pt(-5, -2))
            inner.closeSubpath()
            canvas.fill(inner, with: .color(flashing ? Color.white : hex(0xe0c3fc)))

        case .kamikaze:
            canvas.rotate(by: .radians(enemy.t * 6))
            var star = Path()
            for index in 0..<16 {
                let radius: Double = index % 2 == 1 ? 7 : 15
                let angle = Double(index) / 16 * Double.pi * 2
                let point = pt(cos(angle) * radius, sin(angle) * radius)
                if index == 0 { star.move(to: point) } else { star.addLine(to: point) }
            }
            star.closeSubpath()
            canvas.fill(star, with: .color(flashing ? Color.white : hex(0xff9f1c)))

            var hub = Path()
            hub.addEllipse(in: rc(-4, -4, 8, 8))
            canvas.fill(hub, with: .color(hex(0x3d1d00)))

        case .shooter:
            var shape = Path()
            shape.move(to: pt(0, -20))
            shape.addLine(to: pt(26, -4))
            shape.addLine(to: pt(22, 14))
            shape.addLine(to: pt(8, 8))
            shape.addLine(to: pt(0, 22))
            shape.addLine(to: pt(-8, 8))
            shape.addLine(to: pt(-22, 14))
            shape.addLine(to: pt(-26, -4))
            shape.closeSubpath()
            canvas.fill(shape, with: .color(flashing ? Color.white : hex(0x3a86ff)))

            var inner = Path()
            inner.move(to: pt(0, -10))
            inner.addLine(to: pt(9, 0))
            inner.addLine(to: pt(0, 14))
            inner.addLine(to: pt(-9, 0))
            inner.closeSubpath()
            canvas.fill(inner, with: .color(flashing ? Color.white : hex(0xbfe0ff)))

            var coreDot = Path()
            coreDot.addEllipse(in: rc(-4, -4, 8, 8))
            canvas.fill(coreDot, with: .color(hex(0xff3b6b)))

        case .heavy:
            var shape = Path()
            for index in 0..<6 {
                let angle = Double(index) / 6 * Double.pi * 2 + Double.pi / 6
                let point = pt(cos(angle) * 35, sin(angle) * 35)
                if index == 0 { shape.move(to: point) } else { shape.addLine(to: point) }
            }
            shape.closeSubpath()
            canvas.fill(shape, with: .color(flashing ? Color.white : hex(0x6c757d)))

            var inner = Path()
            for index in 0..<6 {
                let angle = Double(index) / 6 * Double.pi * 2 + Double.pi / 6
                let point = pt(cos(angle) * 24, sin(angle) * 24)
                if index == 0 { inner.move(to: point) } else { inner.addLine(to: point) }
            }
            inner.closeSubpath()
            canvas.fill(inner, with: .color(flashing ? Color.white : hex(0x495057)))

            var hub = Path()
            hub.addEllipse(in: rc(-9, -9, 18, 18))
            canvas.fill(hub, with: .color(hex(0xff6b6b)))

            var bright = Path()
            bright.addEllipse(in: rc(-4, -4, 8, 8))
            canvas.fill(bright, with: .color(Color.white))

        case .elite:
            var shape = Path()
            shape.move(to: pt(0, 36))
            shape.addLine(to: pt(18, 10))
            shape.addLine(to: pt(44, -8))
            shape.addLine(to: pt(30, -26))
            shape.addLine(to: pt(10, -18))
            shape.addLine(to: pt(0, -32))
            shape.addLine(to: pt(-10, -18))
            shape.addLine(to: pt(-30, -26))
            shape.addLine(to: pt(-44, -8))
            shape.addLine(to: pt(-18, 10))
            shape.closeSubpath()
            canvas.fill(shape, with: .color(flashing ? Color.white : hex(0x2b2d42)))
            canvas.stroke(shape, with: .color(hex(0xffd166)), lineWidth: CGFloat(2.5))

            var mark = Path()
            mark.move(to: pt(0, 16))
            mark.addLine(to: pt(10, 0))
            mark.addLine(to: pt(0, -14))
            mark.addLine(to: pt(-10, 0))
            mark.closeSubpath()
            canvas.fill(mark, with: .color(hex(0xffd166)))

            var hub = Path()
            hub.addEllipse(in: rc(-5, -5, 10, 10))
            canvas.fill(hub, with: .color(hex(0xef476f)))

        case .boss:
            drawBoss(&canvas, enemy: enemy, flashing: flashing)
        }

        // 血条（轻甲机型）
        var showBar = true
        switch enemy.kind {
        case .boss, .scout, .zigzag, .kamikaze:
            showBar = false
        case .shooter, .heavy, .elite:
            showBar = true
        }
        if showBar && enemy.hp < enemy.maxHp {
            let ratio = enemy.maxHp > 0 ? max(0, enemy.hp / enemy.maxHp) : 0
            let barWidth = enemy.r * 2
            var backdrop = Path()
            backdrop.addRect(rc(enemy.x - enemy.r, enemy.y - enemy.r - 12, barWidth, 4))
            ctx.fill(backdrop, with: .color(Color(red: 0, green: 0, blue: 0, opacity: 0.5)))

            var fillBar = Path()
            fillBar.addRect(rc(enemy.x - enemy.r, enemy.y - enemy.r - 12, barWidth * ratio, 4))
            ctx.fill(fillBar, with: .color(hex(0x9dffb0)))
        }
    }

    private static func drawBoss(_ ctx: inout GraphicsContext, enemy: Enemy, flashing: Bool) {
        let rage = enemy.hp < enemy.maxHp * 0.4
        let outline = rage ? hex(0xff4d6d) : hex(0xc77dff)

        var hull = Path()
        hull.move(to: pt(0, -52))
        hull.addLine(to: pt(40, -44))
        hull.addLine(to: pt(112, -14))
        hull.addLine(to: pt(104, 26))
        hull.addLine(to: pt(60, 34))
        hull.addLine(to: pt(34, 58))
        hull.addLine(to: pt(0, 46))
        hull.addLine(to: pt(-34, 58))
        hull.addLine(to: pt(-60, 34))
        hull.addLine(to: pt(-104, 26))
        hull.addLine(to: pt(-112, -14))
        hull.addLine(to: pt(-40, -44))
        hull.closeSubpath()
        ctx.fill(hull, with: .color(flashing ? Color.white : hex(0x3b2a4a)))
        ctx.stroke(hull, with: .color(outline), lineWidth: CGFloat(3))

        var leftWing = Path()
        leftWing.move(to: pt(-98, -8))
        leftWing.addLine(to: pt(-44, -32))
        leftWing.addLine(to: pt(-30, 8))
        leftWing.addLine(to: pt(-86, 20))
        leftWing.closeSubpath()
        ctx.fill(leftWing, with: .color(flashing ? Color.white : hex(0x5a3f73)))

        var rightWing = Path()
        rightWing.move(to: pt(98, -8))
        rightWing.addLine(to: pt(44, -32))
        rightWing.addLine(to: pt(30, 8))
        rightWing.addLine(to: pt(86, 20))
        rightWing.closeSubpath()
        ctx.fill(rightWing, with: .color(flashing ? Color.white : hex(0x5a3f73)))

        for side in [-1.0, 1.0] {
            var socket = Path()
            socket.addEllipse(in: rc(side * 70 - 11, 19, 22, 22))
            ctx.fill(socket, with: .color(hex(0x1d1426)))

            var eye = Path()
            eye.addEllipse(in: rc(side * 70 - 5, 25, 10, 10))
            ctx.fill(eye, with: .color(hex(0xff7ad9)))
        }

        let pulse = 15 + sin(enemy.t * 6) * 3
        var core = Path()
        core.addEllipse(in: rc(-pulse, 8 - pulse, pulse * 2, pulse * 2))
        ctx.fill(core, with: .radialGradient(
            Gradient(colors: [Color.white, rage ? hex(0xff4d6d) : hex(0xc77dff)]),
            center: pt(0, 8),
            startRadius: 0,
            endRadius: CGFloat(pulse)))
    }

    // MARK: 子弹

    private static func drawPlayerBullets(_ ctx: inout GraphicsContext, core: GameCore) {
        var trail = Path()
        for bullet in core.playerBullets where bullet.kind == 0 {
            trail.move(to: pt(bullet.x, bullet.y))
            trail.addLine(to: pt(bullet.x - bullet.vx * 0.022, bullet.y - bullet.vy * 0.022))
        }
        if !trail.isEmpty {
            ctx.stroke(trail, with: .color(Color(red: 80.0 / 255.0, green: 200.0 / 255.0, blue: 1,
                                                 opacity: 0.35)),
                       lineWidth: CGFloat(7))
            ctx.stroke(trail, with: .color(hex(0xe6fbff)), lineWidth: CGFloat(3))
        }

        for bullet in core.playerBullets where bullet.kind != 0 {
            var canvas = ctx
            canvas.translateBy(x: CGFloat(bullet.x), y: CGFloat(bullet.y))
            canvas.rotate(by: .radians(atan2(bullet.vy, bullet.vx)))
            var arrow = Path()
            arrow.move(to: pt(10, 0))
            arrow.addLine(to: pt(-5, 4.5))
            arrow.addLine(to: pt(-2, 0))
            arrow.addLine(to: pt(-5, -4.5))
            arrow.closeSubpath()
            canvas.fill(arrow, with: .color(hex(0xffb347)))
        }
    }

    private static func drawEnemyBullets(_ ctx: inout GraphicsContext, core: GameCore) {
        for bullet in core.enemyBullets {
            var outer = Path()
            outer.addEllipse(in: rc(bullet.x - bullet.r - 1.5, bullet.y - bullet.r - 1.5,
                                    (bullet.r + 1.5) * 2, (bullet.r + 1.5) * 2))
            ctx.fill(outer, with: .color(Color(tint: bullet.tint)))

            var inner = Path()
            inner.addEllipse(in: rc(bullet.x - bullet.r * 0.5, bullet.y - bullet.r * 0.5,
                                    bullet.r, bullet.r))
            ctx.fill(inner, with: .color(Color.white))
        }
    }

    // MARK: 拾取物

    private static func drawPickups(_ ctx: inout GraphicsContext, core: GameCore) {
        for coin in core.coinList {
            var outer = Path()
            outer.addEllipse(in: rc(coin.x - 6, coin.y - 6, 12, 12))
            ctx.fill(outer, with: .color(hex(0xffb703)))

            var shine = Path()
            shine.addEllipse(in: rc(coin.x - 3.6, coin.y - 3.6, 5.2, 5.2))
            ctx.fill(shine, with: .color(hex(0xfff3b0)))
        }

        for item in core.items {
            var canvas = ctx
            let scale = 1 + sin(item.t * 6) * 0.08
            canvas.translateBy(x: CGFloat(item.x), y: CGFloat(item.y))
            canvas.scaleBy(x: CGFloat(scale), y: CGFloat(scale))

            var box = Path()
            box.addRoundedRect(in: rc(-16, -16, 32, 32), cornerSize: CGSize(width: 8, height: 8))
            canvas.fill(box, with: .color(Color(tint: item.type.tint)))
            canvas.stroke(box, with: .color(Color.white), lineWidth: CGFloat(2))
            label(&canvas, item.type.label, size: 19, color: Color.white, x: 0, y: 1)
        }
    }

    // MARK: 特效

    private static func drawEffects(_ ctx: inout GraphicsContext, core: GameCore) {
        for ring in core.rings {
            let alpha = ring.max > 0 ? max(0, ring.life / ring.max) : 0
            var shape = Path()
            shape.addEllipse(in: rc(ring.x - ring.r, ring.y - ring.r, ring.r * 2, ring.r * 2))
            ctx.stroke(shape, with: .color(Color(tint: ring.tint, alpha: alpha)),
                       lineWidth: CGFloat(ring.w))
        }

        for particle in core.particles {
            let alpha = particle.max > 0 ? max(0, particle.life / particle.max) : 0
            var shape = Path()
            shape.addRect(rc(particle.x - particle.size / 2, particle.y - particle.size / 2,
                             particle.size, particle.size))
            ctx.fill(shape, with: .color(Color(tint: particle.tint, alpha: alpha)))
        }

        for popup in core.popups {
            let alpha = popup.max > 0 ? min(1, popup.life / popup.max * 2) : 0
            label(&ctx, popup.text, size: popup.size,
                  color: Color(tint: popup.tint, alpha: alpha), x: popup.x, y: popup.y)
        }
    }

    // MARK: HUD

    private static func drawHUD(_ ctx: inout GraphicsContext, core: GameCore) {
        let width = BoardGeometry.logicalWidth
        let player = core.player

        label(&ctx, padded(core.score), size: 20, color: Color.white,
              x: 14, y: core.hudScoreY, anchor: .topLeading)
        label(&ctx, "最高 " + padded(max(core.best, core.score)), size: 12, weight: .regular,
              color: Color(red: 1, green: 1, blue: 1, opacity: 0.65),
              x: 14, y: core.hudBestY, anchor: .topLeading)

        let wave = max(1, core.wave)
        label(&ctx, "第 \(core.stage) 关 · 第 \(wave) 波", size: 14,
              color: Color(red: 1, green: 1, blue: 1, opacity: 0.9),
              x: width / 2, y: core.hudStageY, anchor: .top)

        if core.combo >= 3 {
            label(&ctx, "\(core.combo) 连击", size: 16, color: hex(0xffd166),
                  x: width / 2, y: core.hudComboY, anchor: .top)
        }

        for index in 0..<max(0, player.lives) {
            drawHeart(&ctx, x: width - 20 - Double(index) * 24, y: core.hudHeartsY,
                      size: 9, color: hex(0xff4d6d))
        }

        label(&ctx, "金币 \(core.coins)", size: 13, color: hex(0xffd166),
              x: width - 12, y: core.hudCoinsY, anchor: .topTrailing)

        // Boss 血条
        if let boss = core.boss, boss.hp > 0 {
            let barWidth = 340.0
            let barX = (width - barWidth) / 2
            let barY = core.hudBossBarY
            let ratio = boss.maxHp > 0 ? max(0, boss.hp / boss.maxHp) : 0
            label(&ctx, boss.name, size: 13, color: hex(0xffd9e0),
                  x: width / 2, y: barY - 4, anchor: .top)

            var backdrop = Path()
            backdrop.addRect(rc(barX - 2, barY + 16, barWidth + 4, 12))
            ctx.fill(backdrop, with: .color(Color(red: 0, green: 0, blue: 0, opacity: 0.55)))

            var fillBar = Path()
            fillBar.addRect(rc(barX, barY + 18, barWidth * ratio, 8))
            ctx.fill(fillBar, with: .color(ratio < 0.4 ? hex(0xff4d6d) : hex(0xc77dff)))
        }

        // 火力等级
        label(&ctx, "火力", size: 13, color: hex(0xffb347),
              x: 14, y: core.hudWeaponY, anchor: .leading)
        for index in 0..<5 {
            var bar = Path()
            bar.addRect(rc(48 + Double(index) * 17, core.hudWeaponY - 6, 13, 11))
            if index < player.weapon {
                ctx.fill(bar, with: .color(hex(0xffb347)))
            } else {
                ctx.fill(bar, with: .color(Color(red: 1, green: 1, blue: 1, opacity: 0.18)))
            }
        }

        // 暂停按钮
        let pause = core.pauseButtonRect
        var pauseCircle = Path()
        pauseCircle.addEllipse(in: rc(pause.centerX - 15, pause.centerY - 15, 30, 30))
        ctx.fill(pauseCircle, with: .color(Color(red: 1, green: 1, blue: 1, opacity: 0.10)))
        ctx.stroke(pauseCircle, with: .color(Color(red: 1, green: 1, blue: 1, opacity: 0.45)),
                   lineWidth: CGFloat(1.5))
        var pauseLeft = Path()
        pauseLeft.addRect(rc(pause.centerX - 5, pause.centerY - 7, 4, 14))
        var pauseRight = Path()
        pauseRight.addRect(rc(pause.centerX + 2, pause.centerY - 7, 4, 14))
        ctx.fill(pauseLeft, with: .color(Color(red: 1, green: 1, blue: 1, opacity: 0.85)))
        ctx.fill(pauseRight, with: .color(Color(red: 1, green: 1, blue: 1, opacity: 0.85)))

        // 必杀按钮
        let bomb = core.bombButtonCenter
        let hasBomb = player.bombs > 0
        var bombCircle = Path()
        bombCircle.addEllipse(in: rc(bomb.x - 34, bomb.y - 34, 68, 68))
        if hasBomb {
            ctx.fill(bombCircle, with: .color(Color(red: 239.0 / 255.0, green: 71.0 / 255.0,
                                                   blue: 111.0 / 255.0, opacity: 0.32)))
            ctx.stroke(bombCircle, with: .color(hex(0xff8fa3)), lineWidth: CGFloat(2))
        } else {
            ctx.fill(bombCircle, with: .color(Color(red: 1, green: 1, blue: 1, opacity: 0.08)))
            ctx.stroke(bombCircle, with: .color(Color(red: 1, green: 1, blue: 1, opacity: 0.30)),
                       lineWidth: CGFloat(2))
        }
        label(&ctx, "必杀", size: 15,
              color: hasBomb ? Color.white : Color(red: 1, green: 1, blue: 1, opacity: 0.4),
              x: bomb.x, y: bomb.y - 7)
        label(&ctx, "×\(player.bombs)", size: 13, color: hex(0xffd166),
              x: bomb.x, y: bomb.y + 11)
    }

    private static func drawHeart(_ ctx: inout GraphicsContext, x: Double, y: Double,
                                  size: Double, color: Color) {
        var shape = Path()
        shape.move(to: pt(x, y + size * 0.9))
        shape.addCurve(to: pt(x, y - size * 0.3),
                       control1: pt(x - size * 1.4, y - size * 0.1),
                       control2: pt(x - size * 0.7, y - size * 1.1))
        shape.addCurve(to: pt(x, y + size * 0.9),
                       control1: pt(x + size * 0.7, y - size * 1.1),
                       control2: pt(x + size * 1.4, y - size * 0.1))
        ctx.fill(shape, with: .color(color))
    }

    private static func padded(_ value: Int) -> String {
        let text = String(value)
        if text.count >= 7 { return String(text.suffix(7)) }
        return String(repeating: "0", count: 7 - text.count) + text
    }

    // MARK: 横幅

    private static func drawBanner(_ ctx: inout GraphicsContext, banner: Banner,
                                   core: GameCore, board: BoardGeometry) {
        let width = BoardGeometry.logicalWidth
        let ratio = banner.max > 0 ? banner.life / banner.max : 0
        let alpha = max(0, min(1, min(ratio, 1 - ratio) * 6))
        let centerY = board.logicalHeight * 0.38

        switch banner.tint {
        case .red:
            var band = Path()
            band.addRect(rc(0, centerY - 50, width, 100))
            ctx.fill(band, with: .color(Color(tint: .red, alpha: alpha * 0.2)))

            var topLine = Path()
            topLine.addRect(rc(0, centerY - 50, width, 3))
            var bottomLine = Path()
            bottomLine.addRect(rc(0, centerY + 47, width, 3))
            ctx.fill(topLine, with: .color(Color(tint: .red, alpha: alpha)))
            ctx.fill(bottomLine, with: .color(Color(tint: .red, alpha: alpha)))

            label(&ctx, banner.text, size: 42, color: Color(tint: .red, alpha: alpha),
                  x: width / 2, y: centerY - 10 + sin(core.time * 20) * 2)
            label(&ctx, banner.sub, size: 16,
                  color: Color(red: 1, green: 1, blue: 1, opacity: alpha),
                  x: width / 2, y: centerY + 26)
        default:
            label(&ctx, banner.text, size: 34, color: Color(tint: banner.tint, alpha: alpha),
                  x: width / 2, y: centerY)
            label(&ctx, banner.sub, size: 15, weight: .regular,
                  color: Color(red: 1, green: 1, blue: 1, opacity: alpha * 0.8),
                  x: width / 2, y: centerY + 34)
        }
    }

    // MARK: 按钮

    private static func drawButtons(_ ctx: inout GraphicsContext, core: GameCore) {
        for button in core.buttons() {
            switch button.action {
            case .pause, .useBomb:
                // 暂停与必杀按钮由 HUD 单独绘制
                continue
            case .start, .resume, .toggleMute, .restart:
                break
            }
            let small = button.id == "mute"
            var alpha = 1.0
            if button.id == "start" {
                alpha = 0.78 + 0.22 * sin(core.time * 4)
            }
            let corner: Double = small ? 8 : 12
            var shape = Path()
            shape.addRoundedRect(in: rc(button.rect.x, button.rect.y,
                                        button.rect.width, button.rect.height),
                                 cornerSize: CGSize(width: corner, height: corner))
            ctx.fill(shape, with: .color(Color(red: 58.0 / 255.0, green: 134.0 / 255.0, blue: 1,
                                               opacity: 0.3 * alpha)))
            ctx.stroke(shape, with: .color(hex(0x7fe3ff, alpha: alpha)), lineWidth: CGFloat(2))
            label(&ctx, button.title, size: small ? 14 : 22, color: Color.white,
                  x: button.rect.centerX, y: button.rect.centerY + 1)
        }
    }

    // MARK: 菜单

    private static func drawMenu(_ ctx: inout GraphicsContext, core: GameCore, board: BoardGeometry) {
        let width = BoardGeometry.logicalWidth
        let offset = core.layout.designOffsetY

        var shade = Path()
        shade.addRect(rc(0, 0, width, board.logicalHeight))
        ctx.fill(shade, with: .color(Color(red: 4.0 / 255.0, green: 6.0 / 255.0, blue: 16.0 / 255.0,
                                         opacity: 0.4)))

        // 标题：纯色 + 光晕
        let titleY = 166 + offset
        for step in 0..<5 {
            let size = 66.0 + Double(step) * 2.0
            let alpha = 0.14 - Double(step) * 0.026
            label(&ctx, "雷霆飞机", size: size, weight: .heavy,
                  color: hex(0x7fe3ff, alpha: alpha), x: width / 2, y: titleY)
        }
        label(&ctx, "雷霆飞机", size: 66, weight: .heavy, color: Color.white,
              x: width / 2, y: titleY)

        label(&ctx, "自 动 射 击 · 弹 幕 空 战", size: 18, color: hex(0xffd166),
              x: width / 2, y: 222 + offset)
        label(&ctx, "最高分 " + padded(core.best), size: 14, weight: .regular,
              color: Color(red: 1, green: 1, blue: 1, opacity: 0.75),
              x: width / 2, y: 346 + offset)

        label(&ctx, "操 作 说 明", size: 15, color: hex(0x7fe3ff),
              x: width / 2, y: 398 + offset)
        label(&ctx, "移动：触屏拖动战机", size: 14, weight: .regular,
              color: Color(red: 1, green: 1, blue: 1, opacity: 0.88),
              x: width / 2, y: 428 + offset)
        label(&ctx, "射击：全程自动开火，无需按键", size: 14, weight: .regular,
              color: Color(red: 1, green: 1, blue: 1, opacity: 0.88),
              x: width / 2, y: 454 + offset)
        label(&ctx, "必杀：右下角按钮 —— 清屏并重创敌机", size: 14, weight: .regular,
              color: Color(red: 1, green: 1, blue: 1, opacity: 0.88),
              x: width / 2, y: 480 + offset)
        label(&ctx, "左上角按钮暂停，右上角开关音效", size: 14, weight: .regular,
              color: Color(red: 1, green: 1, blue: 1, opacity: 0.88),
              x: width / 2, y: 506 + offset)

        label(&ctx, "道 具", size: 15, color: hex(0x7fe3ff),
              x: width / 2, y: 556 + offset)
        for (index, item) in ItemType.allCases.enumerated() {
            let itemX = width / 2 - 135 + Double(index) * 90
            var box = Path()
            box.addRoundedRect(in: rc(itemX - 16, 584 + offset, 32, 32),
                               cornerSize: CGSize(width: 8, height: 8))
            ctx.fill(box, with: .color(Color(tint: item.tint)))
            ctx.stroke(box, with: .color(Color.white), lineWidth: CGFloat(2))
            label(&ctx, item.label, size: 19, color: Color.white, x: itemX, y: 601 + offset)
            label(&ctx, item.name, size: 13, weight: .regular,
                  color: Color(red: 1, green: 1, blue: 1, opacity: 0.85),
                  x: itemX, y: 636 + offset)
        }

        drawShip(&ctx, x: width / 2, y: 716 + offset + sin(core.time * 2.4) * 5,
                 tilt: 0, time: core.time)
    }

    // MARK: 暂停面板

    private static func drawPause(_ ctx: inout GraphicsContext, core: GameCore, board: BoardGeometry) {
        let width = BoardGeometry.logicalWidth
        let offset = core.layout.designOffsetY

        var shade = Path()
        shade.addRect(rc(0, 0, width, board.logicalHeight))
        ctx.fill(shade, with: .color(Color(red: 4.0 / 255.0, green: 6.0 / 255.0, blue: 16.0 / 255.0,
                                         opacity: 0.66)))

        label(&ctx, "已 暂 停", size: 38, color: Color.white, x: width / 2, y: 320 + offset)
        label(&ctx, "点击继续游戏 · 右上角开关音效", size: 13, weight: .regular,
              color: Color(red: 1, green: 1, blue: 1, opacity: 0.7),
              x: width / 2, y: 456 + offset)
    }

    // MARK: 结算面板

    private static func drawGameOver(_ ctx: inout GraphicsContext, core: GameCore, board: BoardGeometry) {
        let width = BoardGeometry.logicalWidth
        let offset = core.layout.designOffsetY
        let alpha = min(1, core.overTime * 2)

        var panel = Path()
        panel.addRoundedRect(in: rc(56, 214 + offset, 368, 344),
                             cornerSize: CGSize(width: 18, height: 18))
        ctx.fill(panel, with: .color(Color(red: 8.0 / 255.0, green: 12.0 / 255.0, blue: 28.0 / 255.0,
                                          opacity: 0.86 * alpha)))
        ctx.stroke(panel, with: .color(Color(red: 127.0 / 255.0, green: 227.0 / 255.0, blue: 1,
                                             opacity: 0.6 * alpha)),
                   lineWidth: CGFloat(2))

        label(&ctx, "战 机 坠 毁", size: 40, color: hex(0xff4d6d, alpha: alpha),
              x: width / 2, y: 266 + offset)
        label(&ctx, "得分", size: 14, weight: .regular,
              color: Color(red: 1, green: 1, blue: 1, opacity: 0.7 * alpha),
              x: width / 2, y: 312 + offset)
        label(&ctx, String(core.score), size: 46,
              color: Color(red: 1, green: 1, blue: 1, opacity: alpha),
              x: width / 2, y: 352 + offset)

        if core.newBest {
            label(&ctx, "新 纪 录 ！", size: 18, color: hex(0xffd166, alpha: alpha),
                  x: width / 2, y: 398 + offset)
        } else {
            label(&ctx, "最高分 \(core.best)", size: 14, weight: .regular,
                  color: Color(red: 1, green: 1, blue: 1, opacity: 0.7 * alpha),
                  x: width / 2, y: 398 + offset)
        }

        label(&ctx, "击落 \(core.kills) · 金币 \(core.coins) · 第 \(core.stage) 关 第 \(core.wave) 波",
              size: 14, weight: .regular,
              color: Color(red: 1, green: 1, blue: 1, opacity: 0.85 * alpha),
              x: width / 2, y: 430 + offset)
        label(&ctx, "点击下方按钮再来一局", size: 12, weight: .regular,
              color: Color(red: 1, green: 1, blue: 1, opacity: 0.55 * alpha),
              x: width / 2, y: 536 + offset)
    }
}
