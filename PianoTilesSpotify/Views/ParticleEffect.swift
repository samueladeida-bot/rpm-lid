import SwiftUI

struct Particle: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var scale: CGFloat
    var opacity: Double
    var rotation: Double
    var color: Color
    var speed: CGFloat
}

struct ParticleEffectView: View {
    @State private var particles: [Particle] = []
    let timer = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()

    var body: some View {
        Canvas { context, size in
            for particle in particles {
                let rect = CGRect(
                    x: particle.x - 4 * particle.scale,
                    y: particle.y - 4 * particle.scale,
                    width: 8 * particle.scale,
                    height: 8 * particle.scale
                )
                context.opacity = particle.opacity
                context.fill(
                    Circle().path(in: rect),
                    with: .color(particle.color)
                )
            }
        }
        .onReceive(timer) { _ in
            updateParticles()
        }
        .onAppear {
            spawnBurst()
        }
    }

    private func spawnBurst() {
        let colors: [Color] = [
            AppConstants.GameColors.spotifyGreen,
            AppConstants.GameColors.accentPurple,
            .yellow,
            .cyan,
            .white
        ]

        let screenWidth = UIScreen.main.bounds.width
        let screenHeight = UIScreen.main.bounds.height

        for _ in 0..<40 {
            let particle = Particle(
                x: CGFloat.random(in: 0...screenWidth),
                y: screenHeight + 20,
                scale: CGFloat.random(in: 0.5...2.0),
                opacity: Double.random(in: 0.4...1.0),
                rotation: Double.random(in: 0...360),
                color: colors.randomElement() ?? .white,
                speed: CGFloat.random(in: 2...6)
            )
            particles.append(particle)
        }
    }

    private func updateParticles() {
        for i in particles.indices {
            particles[i].y -= particles[i].speed
            particles[i].x += CGFloat.random(in: -1...1)
            particles[i].opacity -= 0.008
            particles[i].rotation += Double.random(in: -5...5)
        }

        particles.removeAll { $0.opacity <= 0 || $0.y < -20 }

        // Spawn new particles occasionally
        if particles.count < 15 && Int.random(in: 0...3) == 0 {
            let screenWidth = UIScreen.main.bounds.width
            let screenHeight = UIScreen.main.bounds.height
            let colors: [Color] = [
                AppConstants.GameColors.spotifyGreen,
                AppConstants.GameColors.accentPurple,
                .yellow
            ]
            particles.append(Particle(
                x: CGFloat.random(in: 0...screenWidth),
                y: screenHeight + 10,
                scale: CGFloat.random(in: 0.5...1.5),
                opacity: Double.random(in: 0.3...0.8),
                rotation: 0,
                color: colors.randomElement() ?? .white,
                speed: CGFloat.random(in: 2...5)
            ))
        }
    }
}
