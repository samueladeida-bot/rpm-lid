import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var spotifyService: SpotifyService
    @Environment(\.dismiss) private var dismiss
    @State private var hapticEnabled = HapticManager.shared.isEnabled

    var body: some View {
        NavigationStack {
            ZStack {
                AppConstants.GameColors.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Game Settings
                        settingsSection(title: "Jeu") {
                            toggleRow(
                                icon: "iphone.radiowaves.left.and.right",
                                title: "Vibrations",
                                subtitle: "Retour haptique pendant le jeu",
                                isOn: $hapticEnabled
                            )
                        }

                        // Spotify Account
                        settingsSection(title: "Spotify") {
                            HStack(spacing: 14) {
                                Image(systemName: "person.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(AppConstants.GameColors.spotifyGreen)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Connecté")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundColor(.white)
                                    Text("Compte Spotify lié")
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.4))
                                }

                                Spacer()

                                Circle()
                                    .fill(AppConstants.GameColors.spotifyGreen)
                                    .frame(width: 8, height: 8)
                            }
                            .padding(16)
                        }

                        // About
                        settingsSection(title: "À propos") {
                            infoRow(title: "Version", value: "1.0.0")
                            Divider().opacity(0.1)
                            infoRow(title: "Plateforme", value: "iOS 17+")
                            Divider().opacity(0.1)
                            infoRow(title: "Moteur", value: "SwiftUI + Spotify API")
                        }

                        // Logout
                        Button(action: {
                            spotifyService.logout()
                            dismiss()
                        }) {
                            HStack {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                Text("Se déconnecter de Spotify")
                            }
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(AppConstants.GameColors.tileMiss)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(AppConstants.GameColors.tileMiss.opacity(0.1))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .stroke(AppConstants.GameColors.tileMiss.opacity(0.2), lineWidth: 1)
                                    )
                            )
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Réglages")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fermer") { dismiss() }
                        .foregroundStyle(AppConstants.GameColors.spotifyGreen)
                }
            }
            .toolbarBackground(AppConstants.GameColors.background, for: .navigationBar)
            .onChange(of: hapticEnabled) { _, newValue in
                HapticManager.shared.isEnabled = newValue
            }
        }
    }

    private func settingsSection(title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white.opacity(0.3))
                .tracking(1)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                content()
            }
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.white.opacity(0.08), lineWidth: 1)
                    )
            )
        }
    }

    private func toggleRow(icon: String, title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(AppConstants.GameColors.accentPurple)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.4))
            }

            Spacer()

            Toggle("", isOn: isOn)
                .tint(AppConstants.GameColors.spotifyGreen)
                .labelsHidden()
        }
        .padding(16)
    }

    private func infoRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 15))
                .foregroundColor(.white.opacity(0.6))
            Spacer()
            Text(value)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}
