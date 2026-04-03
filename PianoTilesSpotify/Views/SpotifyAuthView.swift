import SwiftUI
import AuthenticationServices

struct SpotifyAuthView: View {
    @EnvironmentObject var spotifyService: SpotifyService
    @State private var animateGlow = false
    @State private var showWebAuth = false

    var body: some View {
        VStack(spacing: 40) {
            Spacer()

            // Logo & Title
            VStack(spacing: 20) {
                ZStack {
                    Circle()
                        .fill(AppConstants.GameColors.spotifyGreen.opacity(0.15))
                        .frame(width: 140, height: 140)
                        .scaleEffect(animateGlow ? 1.2 : 1.0)
                        .opacity(animateGlow ? 0.3 : 0.6)

                    Image(systemName: "pianokeys")
                        .font(.system(size: 60))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [AppConstants.GameColors.spotifyGreen, AppConstants.GameColors.accentPurple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .onAppear {
                    withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                        animateGlow = true
                    }
                }

                Text("Piano Tiles")
                    .font(.system(size: 42, weight: .black, design: .rounded))
                    .foregroundColor(.white)

                Text("× Spotify")
                    .font(.system(size: 24, weight: .medium, design: .rounded))
                    .foregroundStyle(AppConstants.GameColors.spotifyGreen)

                Text("Joue au rythme de ta musique")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.5))
            }

            Spacer()

            // Connect Button
            VStack(spacing: 16) {
                Button(action: { showWebAuth = true }) {
                    HStack(spacing: 12) {
                        Image(systemName: "music.note.list")
                            .font(.title3)
                        Text("Se connecter avec Spotify")
                            .font(.headline)
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        Capsule()
                            .fill(AppConstants.GameColors.spotifyGreen)
                    )
                    .glowEffect(color: AppConstants.GameColors.spotifyGreen, radius: 15)
                }
                .padding(.horizontal, 40)

                Text("Spotify Premium recommandé pour la lecture")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.3))
            }

            if let error = spotifyService.error {
                Text(error)
                    .font(.caption)
                    .foregroundColor(AppConstants.GameColors.tileMiss)
                    .padding(.horizontal)
            }

            Spacer()
                .frame(height: 60)
        }
        .background(
            LinearGradient(
                colors: [AppConstants.GameColors.gradientStart, AppConstants.GameColors.gradientEnd],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        )
        .sheet(isPresented: $showWebAuth) {
            SpotifyWebAuthView()
        }
    }
}

struct SpotifyWebAuthView: UIViewControllerRepresentable {
    @EnvironmentObject var spotifyService: SpotifyService

    func makeUIViewController(context: Context) -> UIViewController {
        let vc = UIViewController()
        DispatchQueue.main.async {
            guard let authURL = spotifyService.getAuthURL() else { return }
            let session = ASWebAuthenticationSession(
                url: authURL,
                callbackURLScheme: "piano-tiles-spotify"
            ) { callbackURL, error in
                guard let url = callbackURL else { return }
                Task {
                    await spotifyService.handleCallback(url: url)
                }
            }
            session.presentationContextProvider = context.coordinator
            session.prefersEphemeralWebBrowserSession = false
            session.start()
        }
        return vc
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    class Coordinator: NSObject, ASWebAuthenticationPresentationContextProviding {
        func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
            guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let window = scene.windows.first else {
                return ASPresentationAnchor()
            }
            return window
        }
    }
}
