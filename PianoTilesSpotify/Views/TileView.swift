import SwiftUI

struct TileView: View {
    let tile: Tile
    let laneWidth: CGFloat
    let tileHeight: CGFloat

    var body: some View {
        let xPos = CGFloat(tile.lane) * laneWidth + laneWidth / 2

        tileContent
            .frame(width: laneWidth - 6, height: tileHeight - 4)
            .position(x: xPos, y: tile.yPosition)
            .animation(.none, value: tile.yPosition)
    }

    @ViewBuilder
    private var tileContent: some View {
        switch tile.state {
        case .active:
            activeTile
        case .hit(let quality):
            hitTile(quality: quality)
        case .missed:
            missedTile
        case .holding(let progress):
            holdingTile(progress: progress)
        }
    }

    private var activeTile: some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.95),
                        Color.white.opacity(0.75)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.white.opacity(0.3), lineWidth: 1)
            )
            .overlay(
                // Piano key visual
                VStack(spacing: 0) {
                    Spacer()
                    Rectangle()
                        .fill(Color.white.opacity(0.15))
                        .frame(height: 4)
                }
                .clipShape(RoundedRectangle(cornerRadius: 10))
            )
            .shadow(color: Color.white.opacity(0.2), radius: 8, y: 2)
    }

    private func hitTile(quality: HitQuality) -> some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(quality.color.opacity(0.8))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(quality.color, lineWidth: 2)
            )
            .glowEffect(color: quality.color, radius: 12)
            .scaleEffect(AppConstants.tileTapScale)
            .opacity(0.6)
            .animation(.easeOut(duration: 0.2), value: tile.state)
    }

    private var missedTile: some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(AppConstants.GameColors.tileMiss.opacity(0.4))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(AppConstants.GameColors.tileMiss.opacity(0.6), lineWidth: 1)
            )
            .overlay(
                Image(systemName: "xmark")
                    .font(.title2.weight(.bold))
                    .foregroundColor(AppConstants.GameColors.tileMiss)
            )
            .opacity(0.5)
    }

    private func holdingTile(progress: Double) -> some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(
                LinearGradient(
                    colors: [
                        AppConstants.GameColors.spotifyGreen,
                        AppConstants.GameColors.accentPurple
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                GeometryReader { geo in
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.white.opacity(0.3))
                        .frame(height: geo.size.height * progress)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
                .clipShape(RoundedRectangle(cornerRadius: 10))
            )
            .glowEffect(color: AppConstants.GameColors.spotifyGreen, radius: 10)
    }
}
