import AVFoundation
import Foundation

/// 播放 SoundSynth 预渲染出来的 PCM 缓冲。
/// - 不依赖任何外部音频文件（全部由 SoundSynth 合成）
/// - 不申请任何系统权限（只做播放，不录音）
/// - 音频会话使用 .ambient，可以和其它 App 的音频共存
final class SoundPlayer {
    static let shared = SoundPlayer()
    static let sampleRate: Int = 44100

    private let session = AVAudioSession.sharedInstance()
    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private var buffers: [AVAudioPCMBuffer?]
    private var prepared = false
    private var muted = false

    private init() {
        buffers = Array(repeating: nil, count: 256)
    }

    var isMuted: Bool {
        return muted
    }

    /// 静音开关：静音时直接跳过播放，并把混音器音量降到 0
    func setMuted(_ value: Bool) {
        muted = value
        engine.mainMixerNode.outputVolume = value ? 0 : 1
    }

    /// 预渲染全部音效并配置音频会话（不会立刻出声）
    func prepare() {
        if prepared { return }
        prepared = true

        guard let format = AVAudioFormat(standardFormatWithSampleRate: Double(SoundPlayer.sampleRate), channels: 1) else {
            return
        }
        for event in SoundSynth.allEvents() {
            let samples = SoundSynth.samples(for: event, sampleRate: SoundPlayer.sampleRate)
            if let buffer = SoundPlayer.makeBuffer(samples: samples, format: format) {
                buffers[Int(event.rawValue)] = buffer
            }
        }

        do {
            try session.setCategory(.ambient)
        } catch {
            // 音频会话不可用时降级为无声
        }

        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        engine.prepare()
    }

    /// 播放一个音效；静音时直接忽略
    func play(_ event: SoundEvent) {
        if muted { return }
        prepare()
        guard let buffer = buffers[Int(event.rawValue)] else { return }

        if !engine.isRunning {
            do {
                try session.setActive(true)
            } catch {
                // 激活失败时仍然尝试播放
            }
            do {
                try engine.start()
            } catch {
                return
            }
        }
        if !node.isPlaying {
            node.play()
        }
        node.scheduleBuffer(buffer, at: nil, options: [])
    }

    /// Int16 采样转成 AVAudioPlayerNode 可直接播放的浮点缓冲
    private static func makeBuffer(samples: [Int16], format: AVAudioFormat) -> AVAudioPCMBuffer? {
        if samples.isEmpty { return nil }
        let count = samples.count
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)) else {
            return nil
        }
        buffer.frameLength = AVAudioFrameCount(count)
        guard let channel = buffer.floatChannelData?[0] else { return nil }
        for i in 0..<count {
            channel[i] = Float(samples[i]) / 32768.0
        }
        return buffer
    }
}
