import Foundation
import SwiftUI
import UIKit

// MARK: - 逻辑画布与屏幕坐标的映射

/// 逻辑宽固定 480，逻辑高落在 800...1120 之间。
/// 屏幕比例不合适时整体缩放并在两侧（必要时上下）留边，保证不裁切也不变形。
struct BoardGeometry {
    static let logicalWidth: Double = 480
    static let minHeight: Double = 800
    static let maxHeight: Double = 1120

    let logicalHeight: Double
    let scale: Double
    let originX: Double
    let originY: Double
    /// 安全区高度（逻辑单位），HUD 会自动避开
    let safeTop: Double
    let safeBottom: Double

    init(screenSize: CGSize, safeTopPoints: Double, safeBottomPoints: Double) {
        let screenWidth = Double(screenSize.width)
        let screenHeight = Double(screenSize.height)
        // 至少要能放下 800 高的逻辑画面，同时不能超出屏幕宽度
        var scale = min(screenWidth / BoardGeometry.logicalWidth, screenHeight / BoardGeometry.minHeight)
        if scale <= 0 { scale = 1 }
        var height = screenHeight / scale
        if height < BoardGeometry.minHeight { height = BoardGeometry.minHeight }
        if height > BoardGeometry.maxHeight { height = BoardGeometry.maxHeight }

        self.scale = scale
        self.logicalHeight = height
        self.originX = (screenWidth - BoardGeometry.logicalWidth * scale) / 2
        self.originY = (screenHeight - height * scale) / 2
        self.safeTop = safeTopPoints / scale
        self.safeBottom = safeBottomPoints / scale
    }

    /// 屏幕坐标 -> 逻辑坐标
    func logicalPoint(_ point: CGPoint) -> CGPoint {
        CGPoint(x: (Double(point.x) - originX) / scale,
                y: (Double(point.y) - originY) / scale)
    }
}

// MARK: - 安全区探测

enum SafeAreaProbe {
    struct Insets {
        let top: Double
        let bottom: Double
    }

    /// 从窗口场景读取刘海 / 底部横条高度（不申请任何权限）
    static func current() -> Insets {
        var top = 0.0
        var bottom = 0.0
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                let insets = window.safeAreaInsets
                top = max(top, Double(insets.top))
                bottom = max(bottom, Double(insets.bottom))
            }
        }
        return Insets(top: top, bottom: bottom)
    }
}

// MARK: - 帧驱动

/// 持有核心、音频与持久化状态；每帧推进核心并把音效队列交给 SoundPlayer。
final class GameDriver {
    static let bestKey = "thunder.best"
    static let mutedKey = "thunder.muted"

    let core: GameCore
    private let sound: SoundPlayer
    private var lastTime: Double = 0
    private var savedBest: Int
    private var savedMuted: Bool

    /// 拖动状态
    var dragActive = false
    var lastPoint = CGPoint.zero

    init(core: GameCore, sound: SoundPlayer, best: Int, muted: Bool) {
        self.core = core
        self.sound = sound
        self.savedBest = best
        self.savedMuted = muted
    }

    /// 每帧调用一次：推进核心 -> 取走音效 -> 写回持久化数据
    func tick(now: Double) {
        var dt = 0.0
        if lastTime > 0 {
            dt = now - lastTime
        }
        lastTime = now
        if dt > 0 {
            core.step(dt: dt)
        }
        drainSounds()
        persist()
    }

    private func drainSounds() {
        let events = core.takeSoundEvents()
        if events.isEmpty { return }
        for event in events {
            sound.play(event)
        }
    }

    private func persist() {
        if core.best != savedBest {
            savedBest = core.best
            UserDefaults.standard.set(savedBest, forKey: GameDriver.bestKey)
        }
        if core.muted != savedMuted {
            savedMuted = core.muted
            UserDefaults.standard.set(savedMuted, forKey: GameDriver.mutedKey)
            sound.setMuted(savedMuted)
        }
    }
}

// MARK: - 主视图

struct GameView: View {
    private let driver: GameDriver

    init() {
        let defaults = UserDefaults.standard
        let best = defaults.integer(forKey: GameDriver.bestKey)
        let muted = defaults.bool(forKey: GameDriver.mutedKey)
        let core = GameCore(best: best, muted: muted)
        driver = GameDriver(core: core, sound: SoundPlayer.shared, best: best, muted: muted)
        SoundPlayer.shared.setMuted(muted)
    }

    var body: some View {
        GeometryReader { geo in
            let board = makeBoard(size: geo.size)
            TimelineView(.animation) { timeline in
                Canvas { ctx, size in
                    driver.tick(now: timeline.date.timeIntervalSinceReferenceDate)
                    drawScene(ctx: ctx, size: size, board: board)
                }
            }
            .gesture(dragGesture(board: board))
        }
        .ignoresSafeArea()
        .background(Color.black)
        .onAppear {
            SoundPlayer.shared.prepare()
        }
    }

    // MARK: 画布

    /// 屏幕 -> 逻辑坐标的换算交给 BoardGeometry，这里只负责铺底色和变换
    private func drawScene(ctx: GraphicsContext, size: CGSize, board: BoardGeometry) {
        var canvas = ctx
        var backdrop = Path()
        backdrop.addRect(CGRect(origin: .zero, size: size))
        canvas.fill(backdrop, with: .color(Color.black))
        canvas.translateBy(x: CGFloat(board.originX), y: CGFloat(board.originY))
        canvas.scaleBy(x: CGFloat(board.scale), y: CGFloat(board.scale))
        GameRenderer.render(&canvas, core: driver.core, board: board)
    }

    private func makeBoard(size: CGSize) -> BoardGeometry {
        let insets = SafeAreaProbe.current()
        let board = BoardGeometry(screenSize: size,
                                  safeTopPoints: insets.top,
                                  safeBottomPoints: insets.bottom)
        driver.core.layout(width: BoardGeometry.logicalWidth,
                            height: board.logicalHeight,
                            safeTop: board.safeTop,
                            safeBottom: board.safeBottom)
        return board
    }

    // MARK: 输入

    /// 相对拖动：手指按下后按位移增量移动战机；位移很小视为点击，交给核心的 tap。
    private func dragGesture(board: BoardGeometry) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let start = board.logicalPoint(value.startLocation)
                let current = board.logicalPoint(value.location)
                if !driver.dragActive {
                    driver.dragActive = true
                    driver.lastPoint = current
                    driver.core.dragBegan(x: start.x, y: start.y)
                } else {
                    let dx = current.x - driver.lastPoint.x
                    let dy = current.y - driver.lastPoint.y
                    driver.lastPoint = current
                    driver.core.dragMoved(dx: dx, dy: dy)
                }
            }
            .onEnded { value in
                let start = board.logicalPoint(value.startLocation)
                let translation = value.translation
                let moved = (translation.width * translation.width + translation.height * translation.height).squareRoot()
                driver.core.dragEnded()
                driver.dragActive = false
                if moved < 12 {
                    driver.core.tap(x: start.x, y: start.y)
                }
            }
    }
}
