import Foundation

struct SpotifyTrack: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let artists: [SpotifyArtist]
    let album: SpotifyAlbum
    let durationMs: Int
    let previewUrl: String?
    let uri: String

    var artistName: String {
        artists.map(\.name).joined(separator: ", ")
    }

    var durationFormatted: String {
        let seconds = durationMs / 1000
        return Double(seconds).formatTime()
    }

    enum CodingKeys: String, CodingKey {
        case id, name, artists, album, uri
        case durationMs = "duration_ms"
        case previewUrl = "preview_url"
    }
}

struct SpotifyArtist: Identifiable, Codable, Hashable {
    let id: String
    let name: String
}

struct SpotifyAlbum: Codable, Hashable {
    let id: String
    let name: String
    let images: [SpotifyImage]

    var artworkURL: URL? {
        guard let urlString = images.first?.url else { return nil }
        return URL(string: urlString)
    }

    var thumbnailURL: URL? {
        guard let urlString = images.last?.url else { return nil }
        return URL(string: urlString)
    }
}

struct SpotifyImage: Codable, Hashable {
    let url: String
    let height: Int?
    let width: Int?
}

// MARK: - Spotify API Response Models

struct SpotifySearchResponse: Codable {
    let tracks: SpotifyTracksResult?
}

struct SpotifyTracksResult: Codable {
    let items: [SpotifyTrack]
    let total: Int
    let limit: Int
    let offset: Int
}

struct SpotifyPlaylistsResponse: Codable {
    let items: [SpotifyPlaylist]
}

struct SpotifyPlaylist: Identifiable, Codable {
    let id: String
    let name: String
    let images: [SpotifyImage]
    let tracks: SpotifyPlaylistTracksRef

    var artworkURL: URL? {
        guard let urlString = images.first?.url else { return nil }
        return URL(string: urlString)
    }
}

struct SpotifyPlaylistTracksRef: Codable {
    let total: Int
}

struct SpotifyPlaylistTracksResponse: Codable {
    let items: [SpotifyPlaylistTrackItem]
}

struct SpotifyPlaylistTrackItem: Codable {
    let track: SpotifyTrack?
}

struct SpotifyAudioFeatures: Codable {
    let tempo: Double
    let energy: Double
    let danceability: Double
    let valence: Double
    let timeSignature: Int

    enum CodingKeys: String, CodingKey {
        case tempo, energy, danceability, valence
        case timeSignature = "time_signature"
    }
}

struct SpotifyTokenResponse: Codable {
    let accessToken: String
    let tokenType: String
    let expiresIn: Int
    let refreshToken: String?
    let scope: String?

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case tokenType = "token_type"
        case expiresIn = "expires_in"
        case refreshToken = "refresh_token"
        case scope
    }
}
