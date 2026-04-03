import UIKit

final class HapticManager {
    static let shared = HapticManager()

    private let lightGenerator = UIImpactFeedbackGenerator(style: .light)
    private let mediumGenerator = UIImpactFeedbackGenerator(style: .medium)
    private let heavyGenerator = UIImpactFeedbackGenerator(style: .heavy)
    private let notificationGenerator = UINotificationFeedbackGenerator()
    private let selectionGenerator = UISelectionFeedbackGenerator()

    var isEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: AppConstants.StorageKeys.hapticEnabled) }
        set { UserDefaults.standard.set(newValue, forKey: AppConstants.StorageKeys.hapticEnabled) }
    }

    private init() {
        if UserDefaults.standard.object(forKey: AppConstants.StorageKeys.hapticEnabled) == nil {
            UserDefaults.standard.set(true, forKey: AppConstants.StorageKeys.hapticEnabled)
        }
        prepare()
    }

    func prepare() {
        lightGenerator.prepare()
        mediumGenerator.prepare()
        heavyGenerator.prepare()
        notificationGenerator.prepare()
    }

    func tileTap() {
        guard isEnabled else { return }
        lightGenerator.impactOccurred()
    }

    func perfectHit() {
        guard isEnabled else { return }
        mediumGenerator.impactOccurred(intensity: 0.8)
    }

    func comboMilestone() {
        guard isEnabled else { return }
        heavyGenerator.impactOccurred()
    }

    func miss() {
        guard isEnabled else { return }
        notificationGenerator.notificationOccurred(.error)
    }

    func gameOver() {
        guard isEnabled else { return }
        notificationGenerator.notificationOccurred(.warning)
    }

    func selection() {
        guard isEnabled else { return }
        selectionGenerator.selectionChanged()
    }
}
