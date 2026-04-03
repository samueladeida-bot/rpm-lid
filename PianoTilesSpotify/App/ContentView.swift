import SwiftUI

struct ContentView: View {
    @EnvironmentObject var spotifyService: SpotifyService

    var body: some View {
        ZStack {
            AppConstants.GameColors.background
                .ignoresSafeArea()

            if spotifyService.isAuthenticated {
                HomeView()
            } else {
                SpotifyAuthView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: spotifyService.isAuthenticated)
    }
}
