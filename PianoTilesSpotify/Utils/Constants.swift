import Foundation
import SwiftUI

enum AppConstants {
    // MARK: - Spotify Configuration
    // Replace these with your Spotify Developer credentials
    static let spotifyClientID = "YOUR_SPOTIFY_CLIENT_ID"
    static let spotifyClientSecret = "YOUR_SPOTIFY_CLIENT_SECRET"
    static let spotifyRedirectURI = "piano-tiles-spotify://callback"
    static let spotifyScopes = "user-read-playback-state user-modify-playback-state user-read-currently-playing playlist-read-private user-library-read streaming"

    // MARK: - Spotify API
    static let spotifyAuthURL = "https://accounts.spotify.com/authorize"
    static let spotifyTokenURL = "https://accounts.spotify.com/api/token"
    static let spotifyAPIBaseURL = "https://api.spotify.com/v1"

    // MARK: - Game Configuration
    static let numberOfLanes = 4
    static let tileSpeed: CGFloat = 400 // points per second (base)
    static let tileHeight: CGFloat = 160
    static let maxMissedTiles = 3
    static let perfectThreshold: TimeInterval = 0.05
    static let greatThreshold: TimeInterval = 0.1
    static let goodThreshold: TimeInterval = 0.2

    // MARK: - Scoring
    static let perfectScore = 100
    static let greatScore = 75
    static let goodScore = 50
    static let missScore = 0
    static let comboMultiplierStep = 10

    // MARK: - Difficulty
    enum Difficulty: String, CaseIterable, Identifiable {
        case easy = "Facile"
        case medium = "Normal"
        case hard = "Difficile"
        case expert = "Expert"

        var id: String { rawValue }

        var speedMultiplier: CGFloat {
            switch self {
            case .easy: return 0.7
            case .medium: return 1.0
            case .hard: return 1.4
            case .expert: return 1.8
            }
        }

        var tileDensity: Double {
            switch self {
            case .easy: return 0.5
            case .medium: return 0.7
            case .hard: return 0.85
            case .expert: return 1.0
            }
        }
    }

    // MARK: - Colors
    enum GameColors {
        static let background = Color(red: 0.05, green: 0.05, blue: 0.12)
        static let tileBlack = Color(red: 0.08, green: 0.08, blue: 0.15)
        static let tileActive = Color(red: 0.2, green: 0.6, blue: 1.0)
        static let tilePerfect = Color(red: 0.0, green: 1.0, blue: 0.6)
        static let tileGreat = Color(red: 0.4, green: 0.8, blue: 1.0)
        static let tileGood = Color(red: 1.0, green: 0.8, blue: 0.2)
        static let tileMiss = Color(red: 1.0, green: 0.2, blue: 0.3)
        static let spotifyGreen = Color(red: 0.12, green: 0.84, blue: 0.38)
        static let accentPurple = Color(red: 0.6, green: 0.3, blue: 1.0)
        static let gradientStart = Color(red: 0.1, green: 0.05, blue: 0.2)
        static let gradientEnd = Color(red: 0.02, green: 0.02, blue: 0.08)
        static let laneLines = Color.white.opacity(0.08)
    }

    // MARK: - Animation
    static let tileAppearDuration: TimeInterval = 0.15
    static let tileTapScale: CGFloat = 0.92
    static let comboPopDuration: TimeInterval = 0.3

    // MARK: - Storage Keys
    enum StorageKeys {
        static let highScore = "highScore"
        static let spotifyAccessToken = "spotifyAccessToken"
        static let spotifyRefreshToken = "spotifyRefreshToken"
        static let spotifyTokenExpiry = "spotifyTokenExpiry"
        static let selectedDifficulty = "selectedDifficulty"
        static let hapticEnabled = "hapticEnabled"
        static let soundEnabled = "soundEnabled"
    }
}
