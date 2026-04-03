import Foundation

enum GamePhase: Equatable {
    case idle
    case countdown(Int)
    case playing
    case paused
    case gameOver
}

struct GameScore: Equatable {
    var points: Int = 0
    var combo: Int = 0
    var maxCombo: Int = 0
    var perfectCount: Int = 0
    var greatCount: Int = 0
    var goodCount: Int = 0
    var missCount: Int = 0
    var totalTiles: Int = 0

    var accuracy: Double {
        guard totalTiles > 0 else { return 0 }
        let weighted = Double(perfectCount * 100 + greatCount * 75 + goodCount * 50) / Double(totalTiles * 100)
        return weighted * 100
    }

    var grade: String {
        switch accuracy {
        case 95...100: return "S+"
        case 90..<95: return "S"
        case 85..<90: return "A+"
        case 80..<85: return "A"
        case 70..<80: return "B"
        case 60..<70: return "C"
        case 50..<60: return "D"
        default: return "F"
        }
    }

    var gradeDescription: String {
        switch grade {
        case "S+": return "Perfection absolue !"
        case "S": return "Incroyable !"
        case "A+": return "Excellent !"
        case "A": return "Très bien !"
        case "B": return "Bien joué !"
        case "C": return "Pas mal"
        case "D": return "Peut mieux faire"
        default: return "Continue à t'entraîner"
        }
    }

    mutating func registerHit(_ quality: HitQuality) {
        totalTiles += 1
        switch quality {
        case .perfect:
            perfectCount += 1
            combo += 1
            points += AppConstants.perfectScore * comboMultiplier
        case .great:
            greatCount += 1
            combo += 1
            points += AppConstants.greatScore * comboMultiplier
        case .good:
            goodCount += 1
            combo += 1
            points += AppConstants.goodScore * comboMultiplier
        case .miss:
            missCount += 1
            combo = 0
        }
        maxCombo = max(maxCombo, combo)
    }

    var comboMultiplier: Int {
        return 1 + (combo / AppConstants.comboMultiplierStep)
    }
}

struct GameSession {
    let track: SpotifyTrack
    let difficulty: AppConstants.Difficulty
    var score: GameScore = GameScore()
    var phase: GamePhase = .idle
    var elapsedTime: Double = 0
    var progress: Double {
        guard track.durationMs > 0 else { return 0 }
        return min(elapsedTime / (Double(track.durationMs) / 1000.0), 1.0)
    }
}
