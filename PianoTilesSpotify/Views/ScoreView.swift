import SwiftUI

struct ScoreView: View {
    let score: GameScore
    let animated: Bool

    @State private var displayedScore: Int = 0
    @State private var showDetails = false

    var body: some View {
        VStack(spacing: 16) {
            // Main score
            Text("\(animated ? displayedScore : score.points)")
                .font(.system(size: 56, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .contentTransition(.numericText())

            // Grade
            Text(score.grade)
                .font(.system(size: 40, weight: .black, design: .rounded))
                .foregroundStyle(gradeGradient)
                .glowEffect(color: gradeColor, radius: 15)

            Text(score.gradeDescription)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.white.opacity(0.6))

            // Stats grid
            if showDetails || !animated {
                statsGrid
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onAppear {
            if animated {
                animateScore()
            }
        }
    }

    private var statsGrid: some View {
        VStack(spacing: 12) {
            HStack(spacing: 20) {
                statItem(label: "Parfait", value: "\(score.perfectCount)", color: AppConstants.GameColors.tilePerfect)
                statItem(label: "Super", value: "\(score.greatCount)", color: AppConstants.GameColors.tileGreat)
                statItem(label: "Bien", value: "\(score.goodCount)", color: AppConstants.GameColors.tileGood)
                statItem(label: "Raté", value: "\(score.missCount)", color: AppConstants.GameColors.tileMiss)
            }

            HStack(spacing: 30) {
                statItem(label: "Max Combo", value: "\(score.maxCombo)", color: AppConstants.GameColors.spotifyGreen)
                statItem(label: "Précision", value: String(format: "%.1f%%", score.accuracy), color: AppConstants.GameColors.accentPurple)
            }
        }
        .padding(.top, 8)
    }

    private func statItem(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.4))
        }
    }

    private var gradeColor: Color {
        switch score.grade {
        case "S+", "S": return .yellow
        case "A+", "A": return AppConstants.GameColors.spotifyGreen
        case "B": return AppConstants.GameColors.tileGreat
        default: return .white.opacity(0.3)
        }
    }

    private var gradeGradient: LinearGradient {
        switch score.grade {
        case "S+", "S":
            return LinearGradient(colors: [.yellow, .orange], startPoint: .top, endPoint: .bottom)
        case "A+", "A":
            return LinearGradient(colors: [AppConstants.GameColors.spotifyGreen, .cyan], startPoint: .top, endPoint: .bottom)
        default:
            return LinearGradient(colors: [.white, .gray], startPoint: .top, endPoint: .bottom)
        }
    }

    private func animateScore() {
        let duration = 1.5
        let steps = 30
        let increment = score.points / steps

        for step in 0...steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + duration / Double(steps) * Double(step)) {
                withAnimation(.easeOut(duration: 0.05)) {
                    displayedScore = min(increment * step, score.points)
                }
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + duration + 0.3) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                showDetails = true
            }
        }
    }
}
