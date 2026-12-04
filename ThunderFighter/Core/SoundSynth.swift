import Foundation

/// 纯软件音效合成器：按网页版 index.html 的 WebAudio 参数表离线合成 16 位单声道 PCM。
/// 不依赖任何外部音频文件，iOS / macOS / Windows 命令行均可直接调用。
public enum SoundSynth {

    // MARK: - 对外接口

    /// 全部可合成音效事件（与 GameCore 发出的 SoundEvent 一一对应）。
    public static func allEvents() -> [SoundEvent] {
        SoundEvent.allCases
    }

    /// 按事件合成 16 位单声道 PCM（-32768...32767）。
    /// 返回长度即有效声音长度（尾部静音会被裁掉），单个事件不超过 2 秒。
    public static func samples(for event: SoundEvent, sampleRate: Int = 44100) -> [Int16] {
        let sr = max(1, sampleRate)
        let mixed = render(event, sr: sr)
        var out = [Int16]()
        out.reserveCapacity(mixed.count)
        for v in mixed {
            let clipped = max(-1.0, min(1.0, v))
            out.append(Int16(clipped * 32767.0))
        }
        return out
    }

    // MARK: - 事件表（参数与网页版 sfx 表一致）

    private enum Wave { case square, sine, triangle, sawtooth }

    private static func render(_ event: SoundEvent, sr: Int) -> [Double] {
        var buf = [Double](repeating: 0, count: sr * 2)
        switch event {
        case .shoot:
            tone(&buf, freq: 980, dur: 0.05, wave: .square, vol: 0.014, toFreq: 420, delay: 0, sr: sr)
        case .coin:
            tone(&buf, freq: 1320, dur: 0.07, wave: .sine, vol: 0.05, toFreq: 1760, delay: 0, sr: sr)
        case .boomSmall:
            noise(&buf, dur: 0.16, vol: 0.16, lp: 1400, toLp: 300, delay: 0, sr: sr, seed: 0xB001_5A11)
        case .boomMedium:
            noise(&buf, dur: 0.30, vol: 0.26, lp: 1100, toLp: 200, delay: 0, sr: sr, seed: 0xB001_5A12)
            tone(&buf, freq: 140, dur: 0.25, wave: .sine, vol: 0.12, toFreq: 50, delay: 0, sr: sr)
        case .boomLarge:
            noise(&buf, dur: 0.55, vol: 0.36, lp: 900, toLp: 120, delay: 0, sr: sr, seed: 0xB001_5A13)
            tone(&buf, freq: 110, dur: 0.50, wave: .sine, vol: 0.20, toFreq: 35, delay: 0, sr: sr)
        case .power:
            tone(&buf, freq: 523, dur: 0.09, wave: .triangle, vol: 0.12, toFreq: nil, delay: 0, sr: sr)
            tone(&buf, freq: 659, dur: 0.09, wave: .triangle, vol: 0.12, toFreq: nil, delay: 0.08, sr: sr)
            tone(&buf, freq: 784, dur: 0.14, wave: .triangle, vol: 0.12, toFreq: nil, delay: 0.16, sr: sr)
        case .hurt:
            tone(&buf, freq: 240, dur: 0.35, wave: .sawtooth, vol: 0.20, toFreq: 50, delay: 0, sr: sr)
            noise(&buf, dur: 0.30, vol: 0.25, lp: 700, toLp: 150, delay: 0, sr: sr, seed: 0xB001_5A14)
        case .shield:
            tone(&buf, freq: 660, dur: 0.20, wave: .sine, vol: 0.12, toFreq: 990, delay: 0, sr: sr)
        case .bomb:
            noise(&buf, dur: 1.00, vol: 0.50, lp: 2400, toLp: 80, delay: 0, sr: sr, seed: 0xB001_5A15)
            tone(&buf, freq: 200, dur: 0.90, wave: .sawtooth, vol: 0.22, toFreq: 30, delay: 0, sr: sr)
        case .warn:
            for i in 0..<3 {
                let d = Double(i) * 0.6
                tone(&buf, freq: 620, dur: 0.22, wave: .square, vol: 0.10, toFreq: nil, delay: d, sr: sr)
                tone(&buf, freq: 465, dur: 0.22, wave: .square, vol: 0.10, toFreq: nil, delay: d + 0.3, sr: sr)
            }
        case .over:
            tone(&buf, freq: 392, dur: 0.25, wave: .triangle, vol: 0.16, toFreq: nil, delay: 0, sr: sr)
            tone(&buf, freq: 330, dur: 0.25, wave: .triangle, vol: 0.16, toFreq: nil, delay: 0.25, sr: sr)
            tone(&buf, freq: 262, dur: 0.50, wave: .triangle, vol: 0.16, toFreq: nil, delay: 0.50, sr: sr)
        case .start:
            tone(&buf, freq: 523, dur: 0.08, wave: .square, vol: 0.08, toFreq: nil, delay: 0, sr: sr)
            tone(&buf, freq: 784, dur: 0.16, wave: .square, vol: 0.08, toFreq: nil, delay: 0.08, sr: sr)
        }
        return trim(buf)
    }

    // MARK: - 合成基元

    /// 单个振荡器：频率可指数滑到 toFreq，音量指数衰减到 0.0001，可叠加延迟。
    private static func tone(_ buf: inout [Double], freq: Double, dur: Double,
                              wave: Wave, vol: Double, toFreq: Double?, delay: Double, sr: Int) {
        let n = Int((dur * Double(sr)).rounded())
        if n <= 0 || vol <= 0 { return }
        let start = Int((delay * Double(sr)).rounded())
        guard start >= 0 else { return }
        reserve(&buf, start + n)
        let f0 = max(1, freq)
        let f1 = toFreq.map { max(20, $0) }
        var phase = 0.0
        for i in 0..<n {
            let k = Double(i) / Double(n)
            let f: Double
            if let f1 = f1 {
                f = f0 * pow(f1 / f0, k)
            } else {
                f = f0
            }
            phase += f / Double(sr)
            let g = vol * pow(0.0001 / vol, k)
            buf[start + i] += waveform(wave, phase) * g
        }
    }

    /// 低通白噪声：截止频率可指数滑到 toLp，音量指数衰减到 0.0001。
    private static func noise(_ buf: inout [Double], dur: Double, vol: Double,
                               lp: Double, toLp: Double?, delay: Double, sr: Int, seed: UInt64) {
        let n = Int((dur * Double(sr)).rounded())
        if n <= 0 || vol <= 0 { return }
        let start = Int((delay * Double(sr)).rounded())
        guard start >= 0 else { return }
        reserve(&buf, start + n)
        var rng = Lcg(seed: seed)
        var state = 0.0
        let c0 = max(30, lp)
        let c1 = toLp.map { max(30, $0) }
        for i in 0..<n {
            let k = Double(i) / Double(n)
            let x = rng.nextUnit() * 2 - 1
            let cutoff: Double
            if let c1 = c1 {
                cutoff = c0 * pow(c1 / c0, k)
            } else {
                cutoff = c0
            }
            let alpha = 1 - exp(-2 * Double.pi * cutoff / Double(sr))
            state += alpha * (x - state)
            let g = vol * pow(0.0001 / vol, k)
            buf[start + i] += state * g
        }
    }

    private static func waveform(_ wave: Wave, _ phase: Double) -> Double {
        let p = phase - floor(phase)
        switch wave {
        case .square: return p < 0.5 ? 1.0 : -1.0
        case .sine: return sin(2 * Double.pi * p)
        case .triangle: return p < 0.5 ? (4 * p - 1) : (3 - 4 * p)
        case .sawtooth: return 2 * p - 1
        }
    }

    private static func reserve(_ buf: inout [Double], _ n: Int) {
        if buf.count < n {
            buf.append(contentsOf: repeatElement(0, count: n - buf.count))
        }
    }

    /// 裁掉尾部静音，返回有效声音长度。
    private static func trim(_ buf: [Double]) -> [Double] {
        var last = -1
        var i = buf.count - 1
        while i >= 0 {
            if abs(buf[i]) > 0.00001 { last = i; break }
            i -= 1
        }
        if last < 0 { return [] }
        return Array(buf[0...last])
    }

    /// 确定性伪随机（xorshift），保证同一事件每次合成结果一致。
    private struct Lcg {
        private var state: UInt64
        init(seed: UInt64) {
            state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
        }
        mutating func nextUnit() -> Double {
            state ^= state >> 12
            state ^= state << 25
            state ^= state >> 27
            let v = state &* 2685821657736338717
            return Double(v >> 11) / 9007199254740992.0
        }
    }
}
