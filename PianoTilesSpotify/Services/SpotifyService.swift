import Foundation
import AuthenticationServices
import CryptoKit

@MainActor
final class SpotifyService: ObservableObject {
    static let shared = SpotifyService()

    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var error: String?

    private var accessToken: String? {
        didSet { UserDefaults.standard.set(accessToken, forKey: AppConstants.StorageKeys.spotifyAccessToken) }
    }
    private var refreshToken: String? {
        didSet { UserDefaults.standard.set(refreshToken, forKey: AppConstants.StorageKeys.spotifyRefreshToken) }
    }
    private var tokenExpiry: Date? {
        didSet {
            if let expiry = tokenExpiry {
                UserDefaults.standard.set(expiry.timeIntervalSince1970, forKey: AppConstants.StorageKeys.spotifyTokenExpiry)
            }
        }
    }

    private var codeVerifier: String?

    private init() {
        loadStoredTokens()
    }

    // MARK: - Token Management

    private func loadStoredTokens() {
        accessToken = UserDefaults.standard.string(forKey: AppConstants.StorageKeys.spotifyAccessToken)
        refreshToken = UserDefaults.standard.string(forKey: AppConstants.StorageKeys.spotifyRefreshToken)
        let expiry = UserDefaults.standard.double(forKey: AppConstants.StorageKeys.spotifyTokenExpiry)
        if expiry > 0 {
            tokenExpiry = Date(timeIntervalSince1970: expiry)
        }
        isAuthenticated = accessToken != nil && tokenExpiry ?? .distantPast > Date()
    }

    private var isTokenValid: Bool {
        guard accessToken != nil else { return false }
        return tokenExpiry ?? .distantPast > Date().addingTimeInterval(60)
    }

    private func ensureValidToken() async throws {
        if isTokenValid { return }
        if let refreshToken = refreshToken {
            try await refreshAccessToken(refreshToken)
        } else {
            throw SpotifyError.notAuthenticated
        }
    }

    // MARK: - PKCE Auth Flow

    func getAuthURL() -> URL? {
        let verifier = generateCodeVerifier()
        self.codeVerifier = verifier
        guard let challenge = generateCodeChallenge(from: verifier) else { return nil }

        var components = URLComponents(string: AppConstants.spotifyAuthURL)
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: AppConstants.spotifyClientID),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: AppConstants.spotifyRedirectURI),
            URLQueryItem(name: "scope", value: AppConstants.spotifyScopes),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "show_dialog", value: "true")
        ]
        return components?.url
    }

    func handleCallback(url: URL) async {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let code = components.queryItems?.first(where: { $0.name == "code" })?.value else {
            error = "Code d'autorisation invalide"
            return
        }
        do {
            try await exchangeCodeForToken(code)
            isAuthenticated = true
            error = nil
        } catch {
            self.error = "Erreur d'authentification: \(error.localizedDescription)"
        }
    }

    private func exchangeCodeForToken(_ code: String) async throws {
        guard let verifier = codeVerifier else {
            throw SpotifyError.missingCodeVerifier
        }

        var request = URLRequest(url: URL(string: AppConstants.spotifyTokenURL)!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let body = [
            "grant_type": "authorization_code",
            "code": code,
            "redirect_uri": AppConstants.spotifyRedirectURI,
            "client_id": AppConstants.spotifyClientID,
            "code_verifier": verifier
        ]
        request.httpBody = body.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? $0.value)" }
            .joined(separator: "&").data(using: .utf8)

        let (data, _) = try await URLSession.shared.data(for: request)
        let tokenResponse = try JSONDecoder().decode(SpotifyTokenResponse.self, from: data)

        accessToken = tokenResponse.accessToken
        refreshToken = tokenResponse.refreshToken ?? refreshToken
        tokenExpiry = Date().addingTimeInterval(TimeInterval(tokenResponse.expiresIn))
        codeVerifier = nil
    }

    private func refreshAccessToken(_ token: String) async throws {
        var request = URLRequest(url: URL(string: AppConstants.spotifyTokenURL)!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let body = [
            "grant_type": "refresh_token",
            "refresh_token": token,
            "client_id": AppConstants.spotifyClientID
        ]
        request.httpBody = body.map { "\($0.key)=\($0.value)" }.joined(separator: "&").data(using: .utf8)

        let (data, _) = try await URLSession.shared.data(for: request)
        let tokenResponse = try JSONDecoder().decode(SpotifyTokenResponse.self, from: data)

        accessToken = tokenResponse.accessToken
        if let newRefresh = tokenResponse.refreshToken {
            refreshToken = newRefresh
        }
        tokenExpiry = Date().addingTimeInterval(TimeInterval(tokenResponse.expiresIn))
    }

    // MARK: - PKCE Helpers

    private func generateCodeVerifier() -> String {
        var bytes = [UInt8](repeating: 0, count: 64)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
            .prefix(128)
            .description
    }

    private func generateCodeChallenge(from verifier: String) -> String? {
        guard let data = verifier.data(using: .ascii) else { return nil }
        let digest = SHA256.hash(data: data)
        return Data(digest).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    // MARK: - API Calls

    func searchTracks(query: String) async throws -> [SpotifyTrack] {
        try await ensureValidToken()
        guard let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            return []
        }
        let url = URL(string: "\(AppConstants.spotifyAPIBaseURL)/search?q=\(encodedQuery)&type=track&limit=20")!
        let data = try await apiRequest(url: url)
        let response = try JSONDecoder().decode(SpotifySearchResponse.self, from: data)
        return response.tracks?.items ?? []
    }

    func getUserPlaylists() async throws -> [SpotifyPlaylist] {
        try await ensureValidToken()
        let url = URL(string: "\(AppConstants.spotifyAPIBaseURL)/me/playlists?limit=50")!
        let data = try await apiRequest(url: url)
        let response = try JSONDecoder().decode(SpotifyPlaylistsResponse.self, from: data)
        return response.items
    }

    func getPlaylistTracks(playlistId: String) async throws -> [SpotifyTrack] {
        try await ensureValidToken()
        let url = URL(string: "\(AppConstants.spotifyAPIBaseURL)/playlists/\(playlistId)/tracks?limit=50")!
        let data = try await apiRequest(url: url)
        let response = try JSONDecoder().decode(SpotifyPlaylistTracksResponse.self, from: data)
        return response.items.compactMap(\.track)
    }

    func getAudioFeatures(trackId: String) async throws -> SpotifyAudioFeatures {
        try await ensureValidToken()
        let url = URL(string: "\(AppConstants.spotifyAPIBaseURL)/audio-features/\(trackId)")!
        let data = try await apiRequest(url: url)
        return try JSONDecoder().decode(SpotifyAudioFeatures.self, from: data)
    }

    func getSavedTracks() async throws -> [SpotifyTrack] {
        try await ensureValidToken()
        let url = URL(string: "\(AppConstants.spotifyAPIBaseURL)/me/tracks?limit=50")!
        let data = try await apiRequest(url: url)

        struct SavedTracksResponse: Codable {
            let items: [SavedTrackItem]
        }
        struct SavedTrackItem: Codable {
            let track: SpotifyTrack
        }

        let response = try JSONDecoder().decode(SavedTracksResponse.self, from: data)
        return response.items.map(\.track)
    }

    func getTopTracks() async throws -> [SpotifyTrack] {
        try await ensureValidToken()
        let url = URL(string: "\(AppConstants.spotifyAPIBaseURL)/me/top/tracks?limit=20&time_range=short_term")!
        let data = try await apiRequest(url: url)

        struct TopTracksResponse: Codable {
            let items: [SpotifyTrack]
        }

        let response = try JSONDecoder().decode(TopTracksResponse.self, from: data)
        return response.items
    }

    // MARK: - Playback Control

    func play(uri: String) async throws {
        try await ensureValidToken()
        let url = URL(string: "\(AppConstants.spotifyAPIBaseURL)/me/player/play")!
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(accessToken ?? "")", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body = ["uris": [uri]]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (_, response) = try await URLSession.shared.data(for: request)
        if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 403 {
            throw SpotifyError.premiumRequired
        }
    }

    func pause() async throws {
        try await ensureValidToken()
        let url = URL(string: "\(AppConstants.spotifyAPIBaseURL)/me/player/pause")!
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(accessToken ?? "")", forHTTPHeaderField: "Authorization")
        _ = try? await URLSession.shared.data(for: request)
    }

    func seek(positionMs: Int) async throws {
        try await ensureValidToken()
        let url = URL(string: "\(AppConstants.spotifyAPIBaseURL)/me/player/seek?position_ms=\(positionMs)")!
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(accessToken ?? "")", forHTTPHeaderField: "Authorization")
        _ = try? await URLSession.shared.data(for: request)
    }

    // MARK: - Helpers

    private func apiRequest(url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.setValue("Bearer \(accessToken ?? "")", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)

        if let httpResponse = response as? HTTPURLResponse {
            switch httpResponse.statusCode {
            case 200...299:
                return data
            case 401:
                if let refreshToken = refreshToken {
                    try await refreshAccessToken(refreshToken)
                    var retryRequest = URLRequest(url: url)
                    retryRequest.setValue("Bearer \(accessToken ?? "")", forHTTPHeaderField: "Authorization")
                    let (retryData, _) = try await URLSession.shared.data(for: retryRequest)
                    return retryData
                }
                throw SpotifyError.notAuthenticated
            default:
                throw SpotifyError.apiError(httpResponse.statusCode)
            }
        }
        return data
    }

    func logout() {
        accessToken = nil
        refreshToken = nil
        tokenExpiry = nil
        isAuthenticated = false
        UserDefaults.standard.removeObject(forKey: AppConstants.StorageKeys.spotifyAccessToken)
        UserDefaults.standard.removeObject(forKey: AppConstants.StorageKeys.spotifyRefreshToken)
        UserDefaults.standard.removeObject(forKey: AppConstants.StorageKeys.spotifyTokenExpiry)
    }
}

// MARK: - Errors

enum SpotifyError: LocalizedError {
    case notAuthenticated
    case missingCodeVerifier
    case premiumRequired
    case apiError(Int)

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Non connecté à Spotify"
        case .missingCodeVerifier:
            return "Erreur d'authentification PKCE"
        case .premiumRequired:
            return "Spotify Premium requis pour la lecture"
        case .apiError(let code):
            return "Erreur API Spotify (\(code))"
        }
    }
}
