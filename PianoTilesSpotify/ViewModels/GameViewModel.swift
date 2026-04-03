import Foundation
import SwiftUI
import Combine

@MainActor
final class GameViewModel: ObservableObject {
    @Published var engine = GameEngine()
    @Published var track: SpotifyTrack?
    @Published var difficulty: AppConstants.Difficulty = .medium
    @Published var isLoadingBeatMap = false
    @Published var audioFeatures: SpotifyAudioFeatures?
    @Published var error: String?

    private let spotify = SpotifyService.shared
    private var cancellables = Set<AnyCancellable>()

    init() {
        if let stored = UserDefaults.standard.string(forKey: AppConstants.StorageKeys.selectedDifficulty),
           let diff = AppConstants.Difficulty(rawValue: stored) {
            difficulty = diff
        }
    }

    var highScore: Int {
        UserDefaults.standard.integer(forKey: AppConstants.StorageKeys.highScore)
    }

    func prepareGame(track: SpotifyTrack, screenSize: CGSize) async {
        self.track = track
        isLoadingBeatMap = true

        do {
            // Fetch audio features from Spotify
            let features = try await spotify.getAudioFeatures(trackId: track.id)
            self.audioFeatures = features

            let beatMap = AudioAnalyzer.generateBeatMap(
                features: features,
                durationMs: track.durationMs,
                difficulty: difficulty
            )

            engine.configure(beatMap: beatMap, difficulty: difficulty, screenSize: screenSize)
            isLoadingBeatMap = false

            // Start playback
            try? await spotify.play(uri: track.uri)

            // Begin countdown
            engine.startCountdown()
        } catch {
            // Fallback beat map if audio features unavailable
            let beatMap = AudioAnalyzer.generateFallbackBeatMap(
                durationMs: track.durationMs,
                difficulty: difficulty
            )
            engine.configure(beatMap: beatMap, difficulty: difficulty, screenSize: screenSize)
            isLoadingBeatMap = false

            try? await spotify.play(uri: track.uri)
            engine.startCountdown()
        }
    }

    func setDifficulty(_ diff: AppConstants.Difficulty) {
        difficulty = diff
        UserDefaults.standard.set(diff.rawValue, forKey: AppConstants.StorageKeys.selectedDifficulty)
    }

    func pauseGame() {
        engine.pause()
        Task { try? await spotify.pause() }
    }

    func resumeGame() {
        engine.resume()
        if let track = track {
            Task { try? await spotify.play(uri: track.uri) }
        }
    }

    func endGame() {
        engine.endGame()
        Task { try? await spotify.pause() }
    }

    func restartGame(screenSize: CGSize) {
        guard let track = track else { return }
        engine.reset()
        Task {
            await prepareGame(track: track, screenSize: screenSize)
        }
    }
}
