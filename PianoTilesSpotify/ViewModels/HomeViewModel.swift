import Foundation
import SwiftUI

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var searchQuery = ""
    @Published var searchResults: [SpotifyTrack] = []
    @Published var playlists: [SpotifyPlaylist] = []
    @Published var savedTracks: [SpotifyTrack] = []
    @Published var isSearching = false
    @Published var isLoadingPlaylists = false
    @Published var selectedTab: BrowseTab = .search
    @Published var error: String?

    private let spotify = SpotifyService.shared
    private var searchTask: Task<Void, Never>?

    enum BrowseTab: String, CaseIterable {
        case search = "Rechercher"
        case playlists = "Playlists"
        case saved = "Favoris"
    }

    func search() {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            searchResults = []
            return
        }

        searchTask?.cancel()
        searchTask = Task {
            isSearching = true
            defer { isSearching = false }

            // Debounce
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }

            do {
                searchResults = try await spotify.searchTracks(query: query)
            } catch {
                self.error = error.localizedDescription
            }
        }
    }

    func loadPlaylists() {
        Task {
            isLoadingPlaylists = true
            defer { isLoadingPlaylists = false }
            do {
                playlists = try await spotify.getUserPlaylists()
            } catch {
                self.error = error.localizedDescription
            }
        }
    }

    func loadSavedTracks() {
        Task {
            do {
                savedTracks = try await spotify.getSavedTracks()
            } catch {
                self.error = error.localizedDescription
            }
        }
    }

    func loadPlaylistTracks(_ playlist: SpotifyPlaylist) async -> [SpotifyTrack] {
        do {
            return try await spotify.getPlaylistTracks(playlistId: playlist.id)
        } catch {
            self.error = error.localizedDescription
            return []
        }
    }
}
