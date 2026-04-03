import Foundation
import SwiftUI
import Combine

@MainActor
final class GameEngine: ObservableObject {
    // MARK: - Published State
    @Published var tiles: [Tile] = []
    @Published var phase: GamePhase = .idle
    @Published var score: GameScore = GameScore()
    @Published var elapsedTime: Double = 0
    @Published var lastHitQuality: HitQuality?
    @Published var showComboPopup = false
    @Published var progress: Double = 0

    // MARK: - Configuration
    private var beatMap: AudioAnalyzer.BeatMap?
    private var difficulty: AppConstants.Difficulty = .medium
    private var trackDuration: Double = 0
    private var tileSpeed: CGFloat { AppConstants.tileSpeed * difficulty.speedMultiplier }

    // MARK: - Internal State
    private var displayLink: CADisplayLink?
    private var lastFrameTime: CFTimeInterval = 0
    private var beatIndex: Int = 0
    private var screenHeight: CGFloat = 0
    private var laneWidth: CGFloat = 0
    private var hitLineY: CGFloat = 0
    private var countdownTimer: Timer?
    private var isPaused = false

    // MARK: - Constants
    private let spawnOffset: CGFloat = -200 // spawn above screen
    private let missThreshold: CGFloat = 50 // pixels past hit line before auto-miss

    // MARK: - Setup

    func configure(
        beatMap: AudioAnalyzer.BeatMap,
        difficulty: AppConstants.Difficulty,
        screenSize: CGSize
    ) {
        self.beatMap = beatMap
        self.difficulty = difficulty
        self.trackDuration = beatMap.totalDuration
        self.screenHeight = screenSize.height
        self.laneWidth = screenSize.width / CGFloat(AppConstants.numberOfLanes)
        self.hitLineY = screenSize.height * 0.82

        reset()
    }

    func reset() {
        tiles = []
        score = GameScore()
        elapsedTime = 0
        beatIndex = 0
        lastHitQuality = nil
        showComboPopup = false
        progress = 0
        phase = .idle
        stopDisplayLink()
    }

    // MARK: - Game Flow

    func startCountdown() {
        phase = .countdown(3)
        var count = 3

        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            Task { @MainActor in
                guard let self = self else { timer.invalidate(); return }
                count -= 1
                if count > 0 {
                    self.phase = .countdown(count)
                    HapticManager.shared.tileTap()
                } else {
                    timer.invalidate()
                    self.startPlaying()
                }
            }
        }
    }

    private func startPlaying() {
        phase = .playing
        lastFrameTime = CACurrentMediaTime()
        startDisplayLink()
        HapticManager.shared.comboMilestone()
    }

    func pause() {
        guard phase == .playing else { return }
        isPaused = true
        phase = .paused
        stopDisplayLink()
    }

    func resume() {
        guard phase == .paused else { return }
        isPaused = false
        phase = .playing
        lastFrameTime = CACurrentMediaTime()
        startDisplayLink()
    }

    func endGame() {
        phase = .gameOver
        stopDisplayLink()
        countdownTimer?.invalidate()
        HapticManager.shared.gameOver()

        // Save high score
        let currentHigh = UserDefaults.standard.integer(forKey: AppConstants.StorageKeys.highScore)
        if score.points > currentHigh {
            UserDefaults.standard.set(score.points, forKey: AppConstants.StorageKeys.highScore)
        }
    }

    // MARK: - Display Link / Game Loop

    private func startDisplayLink() {
        displayLink = CADisplayLink(target: DisplayLinkProxy(callback: { [weak self] in
            Task { @MainActor in
                self?.gameLoop()
            }
        }), selector: #selector(DisplayLinkProxy.tick))
        displayLink?.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        displayLink?.add(to: .main, forMode: .common)
    }

    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
    }

    private func gameLoop() {
        guard phase == .playing, let beatMap = beatMap else { return }

        let currentTime = CACurrentMediaTime()
        let deltaTime = currentTime - lastFrameTime
        lastFrameTime = currentTime

        // Update elapsed time
        elapsedTime += deltaTime
        progress = min(elapsedTime / trackDuration, 1.0)

        // Spawn new tiles
        spawnTiles(beatMap: beatMap)

        // Move existing tiles
        moveTiles(deltaTime: deltaTime)

        // Check for missed tiles
        checkMissedTiles()

        // Check game end
        if elapsedTime >= trackDuration && tiles.allSatisfy({ !$0.isActive }) {
            endGame()
        }

        // Check max misses
        if score.missCount >= AppConstants.maxMissedTiles * 3 {
            // More lenient - allow more misses
        }
    }

    private func spawnTiles(beatMap: AudioAnalyzer.BeatMap) {
        let lookAhead = Double(screenHeight / tileSpeed) + 0.5

        while beatIndex < beatMap.beats.count {
            let beat = beatMap.beats[beatIndex]
            if beat.time > elapsedTime + lookAhead { break }

            let timeUntilHit = beat.time - elapsedTime
            let yPosition = hitLineY - CGFloat(timeUntilHit) * tileSpeed

            let tile = Tile(
                lane: beat.lane,
                beatTime: beat.time,
                yPosition: yPosition,
                holdDuration: beat.isHold ? beat.holdDuration : nil
            )
            tiles.append(tile)
            beatIndex += 1
        }
    }

    private func moveTiles(deltaTime: TimeInterval) {
        let movement = CGFloat(deltaTime) * tileSpeed

        for i in tiles.indices {
            if tiles[i].isActive || tiles[i].state == .missed {
                tiles[i].yPosition += movement
            }
        }

        // Remove tiles that are way off screen
        tiles.removeAll { $0.yPosition > screenHeight + 200 }
    }

    private func checkMissedTiles() {
        for i in tiles.indices {
            if tiles[i].isActive && tiles[i].yPosition > hitLineY + missThreshold {
                tiles[i].state = .missed
                score.registerHit(.miss)
                lastHitQuality = .miss
                HapticManager.shared.miss()
            }
        }
    }

    // MARK: - Input Handling

    func handleTap(lane: Int, tapY: CGFloat) {
        guard phase == .playing else { return }

        // Find the closest active tile in this lane near the hit line
        var bestIndex: Int?
        var bestDistance: CGFloat = .infinity

        for (index, tile) in tiles.enumerated() {
            guard tile.isActive && tile.lane == lane else { continue }
            let distance = abs(tile.yPosition - hitLineY)
            if distance < bestDistance && distance < AppConstants.tileHeight * 1.2 {
                bestDistance = distance
                bestIndex = index
            }
        }

        guard let index = bestIndex else { return }

        // Determine hit quality based on distance
        let distance = abs(tiles[index].yPosition - hitLineY) / tileSpeed
        let quality: HitQuality
        if distance < AppConstants.perfectThreshold * Double(tileSpeed) / 60.0 {
            quality = .perfect
        } else if distance < AppConstants.greatThreshold * Double(tileSpeed) / 60.0 {
            quality = .great
        } else if distance < AppConstants.goodThreshold * Double(tileSpeed) / 60.0 {
            quality = .good
        } else {
            quality = .good // Still give points for hitting in range
        }

        tiles[index].state = .hit(quality)
        score.registerHit(quality)
        lastHitQuality = quality

        // Haptic feedback
        switch quality {
        case .perfect:
            HapticManager.shared.perfectHit()
        case .great, .good:
            HapticManager.shared.tileTap()
        case .miss:
            HapticManager.shared.miss()
        }

        // Combo popup
        if score.combo > 0 && score.combo % AppConstants.comboMultiplierStep == 0 {
            showComboPopup = true
            HapticManager.shared.comboMilestone()
            Task {
                try? await Task.sleep(for: .seconds(AppConstants.comboPopDuration))
                showComboPopup = false
            }
        }
    }
}

// MARK: - Display Link Proxy (for non-@objc compatibility)

private class DisplayLinkProxy {
    let callback: () -> Void

    init(callback: @escaping () -> Void) {
        self.callback = callback
    }

    @objc func tick() {
        callback()
    }
}
