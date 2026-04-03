import SwiftUI

struct TrackListView: View {
    let tracks: [SpotifyTrack]
    let onSelectTrack: (SpotifyTrack) -> Void

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 6) {
                ForEach(tracks) { track in
                    TrackRow(track: track) {
                        onSelectTrack(track)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
    }
}

struct TrackListEmptyView: View {
    let message: String
    let icon: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 48))
                .foregroundColor(.white.opacity(0.2))

            Text(message)
                .font(.system(size: 15))
                .foregroundColor(.white.opacity(0.4))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 60)
    }
}
