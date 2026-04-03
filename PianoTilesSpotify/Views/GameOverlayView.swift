import SwiftUI

struct GameOverlayView: View {
    let phase: GamePhase
    let score: GameScore

    var body: some View {
        switch phase {
        case .countdown(let count):
            countdownView(count)
        case .gameOver:
            gameOverView
        default:
            EmptyView()
        }
    }

    private func countdownView(_ count: Int) -> some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()

            Text("\(count)")
                .font(.system(size: 120, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .glowEffect(color: AppConstants.GameColors.spotifyGreen, radius: 25)
                .scaleEffect(1.0)
                .animation(.spring(response: 0.3, dampingFraction: 0.5), value: count)
        }
    }

    private var gameOverView: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Text("GAME OVER")
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundColor(.white)

                Text("Score: \(score.points.formatWithSeparator())")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(AppConstants.GameColors.spotifyGreen)
            }
        }
    }
}
