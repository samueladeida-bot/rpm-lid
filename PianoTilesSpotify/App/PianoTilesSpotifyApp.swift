import SwiftUI

@main
struct PianoTilesSpotifyApp: App {
    @StateObject private var spotifyService = SpotifyService.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(spotifyService)
                .preferredColorScheme(.dark)
                .onOpenURL { url in
                    Task {
                        await spotifyService.handleCallback(url: url)
                    }
                }
        }
    }
}
