import SwiftUI

struct GameView: View {
    let track: SpotifyTrack
    let difficulty: AppConstants.Difficulty

    @StateObject private var viewModel = GameViewModel()
    @Environment(\.dismiss) private var dismiss
    @State private var screenSize: CGSize = .zero
    @State private var showResults = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                LinearGradient(
                    colors: [AppConstants.GameColors.gradientStart, AppConstants.GameColors.gradientEnd],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                // Lane lines
                laneLines(in: geometry)

                // Hit line
                hitLine(in: geometry)

                // Tiles
                ForEach(viewModel.engine.tiles) { tile in
                    TileView(
                        tile: tile,
                        laneWidth: geometry.size.width / CGFloat(AppConstants.numberOfLanes),
                        tileHeight: AppConstants.tileHeight
                    )
                }

                // Lane tap areas
                laneTapAreas(in: geometry)

                // Top HUD
                gameHUD(in: geometry)

                // Hit quality indicator
                hitQualityOverlay

                // Combo popup
                comboPopup

                // Countdown overlay
                countdownOverlay

                // Pause overlay
                if viewModel.engine.phase == .paused {
                    pauseOverlay
                }

                // Loading
                if viewModel.isLoadingBeatMap {
                    loadingOverlay
                }
            }
            .onAppear {
                screenSize = geometry.size
                viewModel.setDifficulty(difficulty)
                Task {
                    await viewModel.prepareGame(track: track, screenSize: geometry.size)
                }
            }
            .onChange(of: viewModel.engine.phase) { _, newPhase in
                if newPhase == .gameOver {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                        showResults = true
                    }
                }
            }
            .fullScreenCover(isPresented: $showResults) {
                ResultsView(
                    score: viewModel.engine.score,
                    track: track,
                    difficulty: difficulty,
                    onReplay: {
                        showResults = false
                        viewModel.restartGame(screenSize: screenSize)
                    },
                    onExit: {
                        showResults = false
                        dismiss()
                    }
                )
            }
        }
        .ignoresSafeArea()
        .statusBarHidden()
    }

    // MARK: - Lane Lines

    private func laneLines(in geometry: GeometryProxy) -> some View {
        let laneWidth = geometry.size.width / CGFloat(AppConstants.numberOfLanes)
        return ForEach(1..<AppConstants.numberOfLanes, id: \.self) { i in
            Rectangle()
                .fill(AppConstants.GameColors.laneLines)
                .frame(width: 1)
                .position(x: laneWidth * CGFloat(i), y: geometry.size.height / 2)
                .frame(height: geometry.size.height)
        }
    }

    // MARK: - Hit Line

    private func hitLine(in geometry: GeometryProxy) -> some View {
        let hitY = geometry.size.height * 0.82
        return ZStack {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            AppConstants.GameColors.spotifyGreen.opacity(0),
                            AppConstants.GameColors.spotifyGreen.opacity(0.3),
                            AppConstants.GameColors.spotifyGreen.opacity(0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: 40)
                .position(x: geometry.size.width / 2, y: hitY)

            Rectangle()
                .fill(AppConstants.GameColors.spotifyGreen.opacity(0.8))
                .frame(height: 2)
                .glowEffect(color: AppConstants.GameColors.spotifyGreen, radius: 8)
                .position(x: geometry.size.width / 2, y: hitY)
        }
    }

    // MARK: - Tap Areas

    private func laneTapAreas(in geometry: GeometryProxy) -> some View {
        let laneWidth = geometry.size.width / CGFloat(AppConstants.numberOfLanes)
        return HStack(spacing: 0) {
            ForEach(0..<AppConstants.numberOfLanes, id: \.self) { lane in
                Color.clear
                    .contentShape(Rectangle())
                    .frame(width: laneWidth)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                viewModel.engine.handleTap(lane: lane, tapY: value.location.y)
                            }
                    )
            }
        }
    }

    // MARK: - HUD

    private func gameHUD(in geometry: GeometryProxy) -> some View {
        VStack {
            HStack {
                // Back button
                Button(action: {
                    viewModel.pauseGame()
                }) {
                    Image(systemName: "pause.fill")
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.7))
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Color.black.opacity(0.4)))
                }

                Spacer()

                // Score
                VStack(spacing: 2) {
                    Text("\(viewModel.engine.score.points.formatWithSeparator())")
                        .font(.system(size: 24, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    if viewModel.engine.score.combo > 1 {
                        Text("×\(viewModel.engine.score.comboMultiplier) COMBO \(viewModel.engine.score.combo)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(AppConstants.GameColors.spotifyGreen)
                    }
                }

                Spacer()

                // Progress ring
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.1), lineWidth: 3)
                    Circle()
                        .trim(from: 0, to: viewModel.engine.progress)
                        .stroke(AppConstants.GameColors.spotifyGreen, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(Int(viewModel.engine.progress * 100))%")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.6))
                }
                .frame(width: 40, height: 40)
            }
            .padding(.horizontal, 20)
            .padding(.top, 60)

            // Track info
            HStack(spacing: 8) {
                AsyncImage(url: track.album.thumbnailURL) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Color.white.opacity(0.1)
                }
                .frame(width: 28, height: 28)
                .clipShape(RoundedRectangle(cornerRadius: 4))

                Text(track.name)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
                    .lineLimit(1)

                Text("•")
                    .foregroundColor(.white.opacity(0.3))

                Text(track.artistName)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.3))
                    .lineLimit(1)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)

            Spacer()
        }
    }

    // MARK: - Hit Quality Overlay

    private var hitQualityOverlay: some View {
        Group {
            if let quality = viewModel.engine.lastHitQuality, quality != .miss {
                Text(quality.rawValue)
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundColor(quality.color)
                    .glowEffect(color: quality.color, radius: 6)
                    .transition(.asymmetric(
                        insertion: .scale(scale: 1.5).combined(with: .opacity),
                        removal: .opacity
                    ))
                    .id(UUID()) // Force re-animation
                    .position(x: UIScreen.main.bounds.width / 2, y: UIScreen.main.bounds.height * 0.72)
            }
        }
        .animation(.easeOut(duration: 0.3), value: viewModel.engine.lastHitQuality)
    }

    // MARK: - Combo Popup

    private var comboPopup: some View {
        Group {
            if viewModel.engine.showComboPopup {
                VStack(spacing: 4) {
                    Text("🔥 COMBO")
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                    Text("×\(viewModel.engine.score.comboMultiplier)")
                        .font(.system(size: 36, weight: .black, design: .rounded))
                }
                .foregroundStyle(
                    LinearGradient(
                        colors: [AppConstants.GameColors.spotifyGreen, .yellow],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .transition(.scale.combined(with: .opacity))
                .position(x: UIScreen.main.bounds.width / 2, y: UIScreen.main.bounds.height * 0.4)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: viewModel.engine.showComboPopup)
    }

    // MARK: - Countdown

    private var countdownOverlay: some View {
        Group {
            if case .countdown(let count) = viewModel.engine.phase {
                ZStack {
                    Color.black.opacity(0.6).ignoresSafeArea()

                    Text("\(count)")
                        .font(.system(size: 100, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .glowEffect(color: AppConstants.GameColors.spotifyGreen, radius: 20)
                        .transition(.scale.combined(with: .opacity))
                        .id(count)
                }
                .animation(.spring(response: 0.3), value: count)
            }
        }
    }

    // MARK: - Pause

    private var pauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
                .onTapGesture { }

            VStack(spacing: 24) {
                Text("PAUSE")
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundColor(.white)

                VStack(spacing: 12) {
                    Text(track.name)
                        .font(.headline)
                        .foregroundColor(.white)
                    Text(track.artistName)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.5))
                }

                VStack(spacing: 14) {
                    Button(action: { viewModel.resumeGame() }) {
                        Label("Reprendre", systemImage: "play.fill")
                            .font(.headline)
                            .foregroundColor(.black)
                            .frame(maxWidth: 220)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(AppConstants.GameColors.spotifyGreen))
                    }

                    Button(action: {
                        viewModel.restartGame(screenSize: screenSize)
                    }) {
                        Label("Recommencer", systemImage: "arrow.counterclockwise")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: 220)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(Color.white.opacity(0.15)))
                    }

                    Button(action: {
                        viewModel.endGame()
                        dismiss()
                    }) {
                        Label("Quitter", systemImage: "xmark")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.5))
                    }
                    .padding(.top, 8)
                }
            }
        }
        .transition(.opacity)
    }

    // MARK: - Loading

    private var loadingOverlay: some View {
        ZStack {
            Color.black.opacity(0.8).ignoresSafeArea()

            VStack(spacing: 20) {
                ProgressView()
                    .scaleEffect(1.5)
                    .tint(AppConstants.GameColors.spotifyGreen)
                Text("Analyse du rythme...")
                    .font(.headline)
                    .foregroundColor(.white.opacity(0.7))
            }
        }
    }
}
