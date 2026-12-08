import Foundation
import Combine
import UIKit

enum StrikeTool: String, CaseIterable, Identifiable {
    case knuckle
    case barSpoon
    case tastingSpoon

    var id: String { rawValue }

    var title: String {
        switch self {
        case .knuckle: return "Knuckle"
        case .barSpoon: return "Bar spoon"
        case .tastingSpoon: return "Tasting spoon"
        }
    }

    var detail: String {
        switch self {
        case .knuckle: return "Soft strike, dulls the tone"
        case .barSpoon: return "Service standard"
        case .tastingSpoon: return "Light metal, brighter ring"
        }
    }

    /// How much this tool shifts a simulated ring toward bright (+) or dull (−).
    var bias: Int {
        switch self {
        case .knuckle: return -8
        case .barSpoon: return 0
        case .tastingSpoon: return 6
        }
    }
}

enum RingBand: Int, CaseIterable, Identifiable {
    case muddy
    case dull
    case clean
    case bright

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .muddy: return "Muddy"
        case .dull: return "Dull"
        case .clean: return "Clean"
        case .bright: return "Bright"
        }
    }

    static func from(score: Int) -> RingBand {
        switch score {
        case 85...: return .bright
        case 65..<85: return .clean
        case 45..<65: return .dull
        default: return .muddy
        }
    }
}

enum SessionDrift {
    case unknown
    case tightening
    case opening
    case steady

    var title: String {
        switch self {
        case .unknown: return "Need a few more strikes"
        case .tightening: return "Tone is falling off"
        case .opening: return "Tone is opening up"
        case .steady: return "Holding steady"
        }
    }
}

@MainActor
final class CrystalRingViewModel: ObservableObject {
    @Published var taps: [RingTap] = []
    @Published var lastScore: Int?
    @Published var rippleToken = 0
    @Published var isListening = false
    @Published var shape: IceShape = .sphere
    @Published var tool: StrikeTool = .barSpoon

    struct RingTap: Identifiable {
        let id = UUID()
        let score: Int
        let date: Date
        let shape: IceShape
        let tool: StrikeTool
    }

    var band: RingBand? {
        lastScore.map(RingBand.from(score:))
    }

    var headline: String {
        guard let band else { return "Strike the crystal" }
        switch band {
        case .bright: return "Bright ring"
        case .clean: return "Clean tone"
        case .dull: return "Dull thud"
        case .muddy: return "Muddy response"
        }
    }

    var reading: String {
        guard let score = lastScore, let band else {
            return "Tap the facet the way you would before service. Dense, clear ice carries the strike. Cloudy ice swallows it."
        }
        let mold = shape.title.lowercased()
        switch band {
        case .bright:
            return "The \(mold) sings at \(score). Low trapped air — this piece can go in the glass."
        case .clean:
            return "Solid \(mold) at \(score). Structure is there. A longer boil or a directional freeze would push it brighter."
        case .dull:
            return "The \(mold) is absorbing the strike at \(score). Likely bubbles in the core. Freeze slower from one open face."
        case .muddy:
            return "Cloudy \(mold) at \(score). The vibration dies immediately. Start over with boiled water and a directional cooler."
        }
    }

    var averageScore: Int? {
        guard !taps.isEmpty else { return nil }
        return taps.map(\.score).reduce(0, +) / taps.count
    }

    var bestScore: Int? {
        taps.map(\.score).max()
    }

    var drift: SessionDrift {
        guard taps.count >= 4 else { return .unknown }
        let recent = Array(taps.prefix(3)).map(\.score)
        let earlier = Array(taps.dropFirst(3).prefix(3)).map(\.score)
        guard !earlier.isEmpty else { return .unknown }
        let recentAvg = recent.reduce(0, +) / recent.count
        let earlierAvg = earlier.reduce(0, +) / earlier.count
        let delta = recentAvg - earlierAvg
        if delta >= 6 { return .opening }
        if delta <= -6 { return .tightening }
        return .steady
    }

    func strike() {
        isListening = true
        rippleToken += 1
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()

        let base = Int.random(in: 48...90)
        let history = taps.prefix(3).map(\.score)
        let driftBias = history.isEmpty ? 0 : (history.reduce(0, +) / history.count - 70) / 10
        let score = min(99, max(18, base + shapeBias + tool.bias + driftBias))
        lastScore = score
        taps.insert(
            RingTap(score: score, date: Date(), shape: shape, tool: tool),
            at: 0
        )
        if taps.count > 12 {
            taps = Array(taps.prefix(12))
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { [weak self] in
            self?.isListening = false
        }
    }

    func clearHistory() {
        taps.removeAll()
        lastScore = nil
    }

    private var shapeBias: Int {
        switch shape {
        case .sphere: return 8
        case .cube: return -6
        case .spear: return 2
        case .diamond: return 0
        }
    }
}
