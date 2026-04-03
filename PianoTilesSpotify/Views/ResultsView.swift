import SwiftUI

struct ResultsView: View {
    let score: GameScore
    let track: SpotifyTrack
    let difficulty: AppConstants.Difficulty
    let onReplay: () -> Void
    let onExit: () -> Void

    @State private var showContent = false

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [AppConstants.GameColors.gradientStart, AppConstants.GameColors.gradientEnd],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            // Particle effects for good scores
            if score.accuracy > 80 {
                ParticleEffectView()
                    .ignoresSafeArea()
            }

            VStack(spacing: 0) {
                Spacer()
                    .frame(height: 60)

                // Title
                Text("RÉSULTATS")
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .tracking(4)
                    .foregroundColor(.white.opacity(0.4))

                Spacer()
                    .frame(height: 20)

                // Track info
                if showContent {
                    trackInfoSection
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                Spacer()
                    .frame(height: 30)

                // Score
                ScoreView(score: score, animated: true)

                Spacer()

                // Actions
                if showContent {
                    actionButtons
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                Spacer()
                    .frame(height: 50)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5).delay(0.2)) {
                showContent = true
            }
        }
    }

    private var trackInfoSection: some View {
        HStack(spacing: 14) {
            AsyncImage(url: track.album.artworkURL) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white.opacity(0.1))
            }
            .frame(width: 60, height: 60)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.3), radius: 8)

            VStack(alignment: .leading, spacing: 4) {
                Text(track.name)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Text(track.artistName)
                    .font(.system(size: 14))
                    .foregroundColor(.white.opacity(0.5))
                    .lineLimit(1)
                Text(difficulty.rawValue)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppConstants.GameColors.spotifyGreen)
            }

            Spacer()
        }
        .padding(.horizontal, 30)
    }

    private var actionButtons: some View {
        VStack(spacing: 14) {
            Button(action: onReplay) {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.counterclockwise")
                    Text("Rejouer")
                }
                .font(.headline)
                .foregroundColor(.black)
                .frame(maxWidth: 260)
                .padding(.vertical, 16)
                .background(
                    Capsule().fill(AppConstants.GameColors.spotifyGreen)
                )
                .glowEffect(color: AppConstants.GameColors.spotifyGreen, radius: 10)
            }

            Button(action: onExit) {
                HStack(spacing: 10) {
                    Image(systemName: "music.note.list")
                    Text("Choisir une autre chanson")
                }
                .font(.subheadline.weight(.medium))
                .foregroundColor(.white.opacity(0.7))
                .frame(maxWidth: 260)
                .padding(.vertical, 14)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.1))
                        .overlay(Capsule().stroke(Color.white.opacity(0.15), lineWidth: 1))
                )
            }
        }
    }
}
