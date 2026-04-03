import Foundation

/// Generates tile patterns based on Spotify audio features (tempo, energy, etc.)
/// This creates rhythm-synced tiles without needing actual audio samples.
final class AudioAnalyzer {

    struct BeatMap {
        let beats: [Beat]
        let tempo: Double
        let totalDuration: Double
    }

    struct Beat {
        let time: Double     // seconds
        let lane: Int        // 0-3
        let strength: Double // 0.0-1.0
        let isHold: Bool
        let holdDuration: Double?
    }

    /// Generate a beat map from Spotify audio features
    static func generateBeatMap(
        features: SpotifyAudioFeatures,
        durationMs: Int,
        difficulty: AppConstants.Difficulty
    ) -> BeatMap {
        let tempo = features.tempo
        let energy = features.energy
        let danceability = features.danceability
        let duration = Double(durationMs) / 1000.0

        let beatInterval = 60.0 / tempo
        let density = difficulty.tileDensity
        let totalBeats = Int(duration / beatInterval)

        var beats: [Beat] = []
        var rng = SeededRandomGenerator(seed: UInt64(tempo * 1000) ^ UInt64(energy * 1000))
        var lastLane = -1

        for i in 0..<totalBeats {
            let time = Double(i) * beatInterval + 1.0 // 1 second offset for countdown

            // Skip some beats based on density and energy
            let beatProbability = density * (0.5 + energy * 0.5)
            if rng.nextDouble() > beatProbability { continue }

            // Determine lane - avoid repeating same lane too much
            var lane = rng.nextInt(bound: AppConstants.numberOfLanes)
            if lane == lastLane && rng.nextDouble() > 0.3 {
                lane = (lane + 1 + rng.nextInt(bound: AppConstants.numberOfLanes - 1)) % AppConstants.numberOfLanes
            }
            lastLane = lane

            // Beat strength based on position in measure
            let measurePosition = i % 4
            let strength: Double = measurePosition == 0 ? 1.0 : (measurePosition == 2 ? 0.7 : 0.4)

            // Hold notes for high energy sections
            let isHold = difficulty != .easy && energy > 0.7 && danceability > 0.6
                && measurePosition == 0 && rng.nextDouble() < 0.15
            let holdDuration = isHold ? beatInterval * Double(1 + rng.nextInt(bound: 2)) : nil

            beats.append(Beat(
                time: time,
                lane: lane,
                strength: strength,
                isHold: isHold,
                holdDuration: holdDuration
            ))

            // Add chord patterns on strong beats for harder difficulties
            if difficulty == .hard || difficulty == .expert {
                if measurePosition == 0 && rng.nextDouble() < energy * 0.3 {
                    var chordLane = (lane + 1 + rng.nextInt(bound: 2)) % AppConstants.numberOfLanes
                    if chordLane == lane { chordLane = (chordLane + 1) % AppConstants.numberOfLanes }
                    beats.append(Beat(
                        time: time,
                        lane: chordLane,
                        strength: strength * 0.8,
                        isHold: false,
                        holdDuration: nil
                    ))
                }
            }

            // Add syncopated notes for expert
            if difficulty == .expert && rng.nextDouble() < danceability * 0.4 {
                let offbeatTime = time + beatInterval * 0.5
                if offbeatTime < duration {
                    let offbeatLane = rng.nextInt(bound: AppConstants.numberOfLanes)
                    beats.append(Beat(
                        time: offbeatTime,
                        lane: offbeatLane,
                        strength: 0.3,
                        isHold: false,
                        holdDuration: nil
                    ))
                }
            }
        }

        beats.sort { $0.time < $1.time }

        return BeatMap(
            beats: beats,
            tempo: tempo,
            totalDuration: duration
        )
    }

    /// Generate a fallback beat map when audio features aren't available
    static func generateFallbackBeatMap(
        durationMs: Int,
        difficulty: AppConstants.Difficulty,
        tempo: Double = 120.0
    ) -> BeatMap {
        let features = SpotifyAudioFeatures(
            tempo: tempo,
            energy: 0.6,
            danceability: 0.65,
            valence: 0.5,
            timeSignature: 4
        )
        return generateBeatMap(features: features, durationMs: durationMs, difficulty: difficulty)
    }
}

// MARK: - Seeded Random Number Generator

struct SeededRandomGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 1 : seed
    }

    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }

    mutating func nextDouble() -> Double {
        return Double(next() % 10000) / 10000.0
    }

    mutating func nextInt(bound: Int) -> Int {
        guard bound > 0 else { return 0 }
        return Int(next() % UInt64(bound))
    }
}
