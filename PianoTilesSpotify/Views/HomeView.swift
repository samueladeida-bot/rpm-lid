import SwiftUI

struct HomeView: View {
    @StateObject private var viewModel = HomeViewModel()
    @State private var selectedTrack: SpotifyTrack?
    @State private var showGame = false
    @State private var showSettings = false
    @State private var difficulty: AppConstants.Difficulty = .medium

    var body: some View {
        NavigationStack {
            ZStack {
                AppConstants.GameColors.background.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Header
                    header

                    // Difficulty Picker
                    difficultyPicker
                        .padding(.horizontal)
                        .padding(.bottom, 12)

                    // Tab Selector
                    tabSelector
                        .padding(.horizontal)
                        .padding(.bottom, 8)

                    // Content
                    switch viewModel.selectedTab {
                    case .search:
                        searchView
                    case .playlists:
                        playlistsView
                    case .saved:
                        savedView
                    }
                }
            }
            .fullScreenCover(isPresented: $showGame) {
                if let track = selectedTrack {
                    GameView(track: track, difficulty: difficulty)
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .onAppear {
                if let stored = UserDefaults.standard.string(forKey: AppConstants.StorageKeys.selectedDifficulty),
                   let diff = AppConstants.Difficulty(rawValue: stored) {
                    difficulty = diff
                }
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Piano Tiles")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                HStack(spacing: 4) {
                    Text("×")
                        .foregroundColor(.white.opacity(0.5))
                    Text("Spotify")
                        .foregroundStyle(AppConstants.GameColors.spotifyGreen)
                }
                .font(.system(size: 16, weight: .medium))
            }

            Spacer()

            // High Score
            VStack(alignment: .trailing, spacing: 2) {
                Text("Meilleur")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.4))
                Text("\(UserDefaults.standard.integer(forKey: AppConstants.StorageKeys.highScore).formatWithSeparator())")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(AppConstants.GameColors.accentPurple)
            }

            Button(action: { showSettings = true }) {
                Image(systemName: "gearshape.fill")
                    .font(.title3)
                    .foregroundColor(.white.opacity(0.6))
                    .frame(width: 44, height: 44)
            }
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    // MARK: - Difficulty Picker

    private var difficultyPicker: some View {
        HStack(spacing: 8) {
            ForEach(AppConstants.Difficulty.allCases) { diff in
                Button(action: {
                    withAnimation(.spring(response: 0.3)) {
                        difficulty = diff
                        UserDefaults.standard.set(diff.rawValue, forKey: AppConstants.StorageKeys.selectedDifficulty)
                    }
                    HapticManager.shared.selection()
                }) {
                    Text(diff.rawValue)
                        .font(.system(size: 13, weight: difficulty == diff ? .bold : .medium))
                        .foregroundColor(difficulty == diff ? .black : .white.opacity(0.6))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(difficulty == diff ? AppConstants.GameColors.spotifyGreen : Color.white.opacity(0.08))
                        )
                }
            }
        }
    }

    // MARK: - Tab Selector

    private var tabSelector: some View {
        HStack(spacing: 0) {
            ForEach(HomeViewModel.BrowseTab.allCases, id: \.self) { tab in
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.selectedTab = tab
                    }
                    if tab == .playlists && viewModel.playlists.isEmpty {
                        viewModel.loadPlaylists()
                    }
                    if tab == .saved && viewModel.savedTracks.isEmpty {
                        viewModel.loadSavedTracks()
                    }
                }) {
                    Text(tab.rawValue)
                        .font(.system(size: 14, weight: viewModel.selectedTab == tab ? .semibold : .regular))
                        .foregroundColor(viewModel.selectedTab == tab ? .white : .white.opacity(0.4))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .overlay(alignment: .bottom) {
                            if viewModel.selectedTab == tab {
                                Rectangle()
                                    .fill(AppConstants.GameColors.spotifyGreen)
                                    .frame(height: 2)
                            }
                        }
                }
            }
        }
    }

    // MARK: - Search

    private var searchView: some View {
        VStack(spacing: 0) {
            // Search bar
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.white.opacity(0.4))

                TextField("Rechercher une chanson...", text: $viewModel.searchQuery)
                    .foregroundColor(.white)
                    .autocorrectionDisabled()
                    .onChange(of: viewModel.searchQuery) { _, _ in
                        viewModel.search()
                    }

                if !viewModel.searchQuery.isEmpty {
                    Button(action: {
                        viewModel.searchQuery = ""
                        viewModel.searchResults = []
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.white.opacity(0.4))
                    }
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.white.opacity(0.08))
            )
            .padding(.horizontal)
            .padding(.vertical, 8)

            if viewModel.isSearching {
                ProgressView()
                    .tint(AppConstants.GameColors.spotifyGreen)
                    .padding(.top, 40)
                Spacer()
            } else {
                trackList(viewModel.searchResults)
            }
        }
    }

    // MARK: - Playlists

    private var playlistsView: some View {
        Group {
            if viewModel.isLoadingPlaylists {
                ProgressView()
                    .tint(AppConstants.GameColors.spotifyGreen)
                    .padding(.top, 40)
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(viewModel.playlists) { playlist in
                            NavigationLink {
                                PlaylistDetailView(
                                    playlist: playlist,
                                    viewModel: viewModel,
                                    onSelectTrack: { track in
                                        selectedTrack = track
                                        showGame = true
                                    }
                                )
                            } label: {
                                playlistRow(playlist)
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                }
            }
        }
    }

    private func playlistRow(_ playlist: SpotifyPlaylist) -> some View {
        HStack(spacing: 14) {
            AsyncImage(url: playlist.artworkURL) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.white.opacity(0.1))
                    .overlay(Image(systemName: "music.note.list").foregroundColor(.white.opacity(0.3)))
            }
            .frame(width: 56, height: 56)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 4) {
                Text(playlist.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Text("\(playlist.tracks.total) titres")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.4))
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.white.opacity(0.3))
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.04))
        )
    }

    // MARK: - Saved Tracks

    private var savedView: some View {
        trackList(viewModel.savedTracks)
    }

    // MARK: - Shared Track List

    private func trackList(_ tracks: [SpotifyTrack]) -> some View {
        ScrollView {
            LazyVStack(spacing: 6) {
                ForEach(tracks) { track in
                    TrackRow(track: track) {
                        selectedTrack = track
                        showGame = true
                    }
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)
        }
    }
}

// MARK: - Track Row

struct TrackRow: View {
    let track: SpotifyTrack
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                AsyncImage(url: track.album.thumbnailURL) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.white.opacity(0.1))
                        .overlay(Image(systemName: "music.note").foregroundColor(.white.opacity(0.3)))
                }
                .frame(width: 50, height: 50)
                .clipShape(RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 3) {
                    Text(track.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Text(track.artistName)
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.5))
                        .lineLimit(1)
                }

                Spacer()

                Text(track.durationFormatted)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(.white.opacity(0.3))

                Image(systemName: "play.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(AppConstants.GameColors.spotifyGreen)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(AppConstants.GameColors.spotifyGreen.opacity(0.15)))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white.opacity(0.04))
            )
        }
    }
}

// MARK: - Playlist Detail

struct PlaylistDetailView: View {
    let playlist: SpotifyPlaylist
    @ObservedObject var viewModel: HomeViewModel
    let onSelectTrack: (SpotifyTrack) -> Void

    @State private var tracks: [SpotifyTrack] = []
    @State private var isLoading = true

    var body: some View {
        ZStack {
            AppConstants.GameColors.background.ignoresSafeArea()

            if isLoading {
                ProgressView()
                    .tint(AppConstants.GameColors.spotifyGreen)
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(tracks) { track in
                            TrackRow(track: track) {
                                onSelectTrack(track)
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                }
            }
        }
        .navigationTitle(playlist.name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            tracks = await viewModel.loadPlaylistTracks(playlist)
            isLoading = false
        }
    }
}
