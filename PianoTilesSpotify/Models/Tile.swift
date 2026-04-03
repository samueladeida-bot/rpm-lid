import Foundation
import SwiftUI

struct Tile: Identifiable, Equatable {
    let id = UUID()
    let lane: Int           // 0-3 (left to right)
    let beatTime: Double    // time in seconds when this tile should be hit
    var yPosition: CGFloat  // current y position on screen
    var state: TileState = .active
    var holdDuration: Double? // for long press tiles (nil = tap tile)

    var isActive: Bool { state == .active }
    var isHit: Bool { state == .hit }
    var isMissed: Bool { state == .missed }

    static func == (lhs: Tile, rhs: Tile) -> Bool {
        lhs.id == rhs.id
    }
}

enum TileState: Equatable {
    case active
    case hit(HitQuality)
    case missed
    case holding(progress: Double) // 0.0 to 1.0

    static func == (lhs: TileState, rhs: TileState) -> Bool {
        switch (lhs, rhs) {
        case (.active, .active): return true
        case (.hit(let a), .hit(let b)): return a == b
        case (.missed, .missed): return true
        case (.holding(let a), .holding(let b)): return a == b
        default: return false
        }
    }
}

enum HitQuality: String, Equatable {
    case perfect = "PARFAIT"
    case great = "SUPER"
    case good = "BIEN"
    case miss = "RATÉ"

    var color: Color {
        switch self {
        case .perfect: return AppConstants.GameColors.tilePerfect
        case .great: return AppConstants.GameColors.tileGreat
        case .good: return AppConstants.GameColors.tileGood
        case .miss: return AppConstants.GameColors.tileMiss
        }
    }

    var score: Int {
        switch self {
        case .perfect: return AppConstants.perfectScore
        case .great: return AppConstants.greatScore
        case .good: return AppConstants.goodScore
        case .miss: return AppConstants.missScore
        }
    }
}
