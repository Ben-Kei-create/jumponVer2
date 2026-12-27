// MilestoneManager.swift
// JumpOn 2: Event Horizon
//
// Loads and tracks altitude milestones from UniverseData.json.
// Responsible for triggering milestone notifications when the
// stickman passes significant cosmic landmarks.

import Foundation

// MARK: - Milestone Model

struct Milestone: Codable, Identifiable {
    let altitude: Double
    let title: String
    let surreal_comment: String
    let background_effect_type: String

    var id: Double { altitude }
}

struct MilestoneData: Codable {
    let milestones: [Milestone]
}

// MARK: - MilestoneManager

final class MilestoneManager: ObservableObject {
    @Published var milestones: [Milestone] = []
    @Published var reachedMilestones: Set<Double> = []
    @Published var latestMilestone: Milestone?
    @Published var showMilestonePopup: Bool = false

    init() {
        loadMilestones()
        restoreUnlockedMilestones()
    }

    func restoreUnlockedMilestones() {
        let saved = ProgressStore.shared.load()
        reachedMilestones = Set(saved.unlockedMilestoneAltitudes)
        latestMilestone = nil
        showMilestonePopup = false
    }

    func resetUnlockedMilestones() {
        reachedMilestones = []
        latestMilestone = nil
        showMilestonePopup = false
    }

    private func loadMilestones() {
        // Load from bundle
        guard let url = Bundle.main.url(forResource: "UniverseData", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(MilestoneData.self, from: data) else {
            // Fallback: use hardcoded milestones if JSON fails
            milestones = Self.fallbackMilestones
            return
        }
        milestones = decoded.milestones
    }

    /// Check if a new milestone was reached
    func checkMilestone(altitude: Double) {
        for milestone in milestones {
            guard !reachedMilestones.contains(milestone.altitude) else { continue }
            if altitude >= milestone.altitude {
                reachedMilestones.insert(milestone.altitude)
                persistUnlockedMilestones()
                latestMilestone = milestone
                showMilestonePopup = true

                // Auto-dismiss after 3 seconds
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
                    if self?.latestMilestone?.altitude == milestone.altitude {
                        self?.showMilestonePopup = false
                    }
                }
            }
        }
    }

    /// Progress as fraction (0...1) based on milestones reached
    var progress: Double {
        guard !milestones.isEmpty else { return 0 }
        return Double(reachedMilestones.count) / Double(milestones.count)
    }

    private func persistUnlockedMilestones() {
        let altitudes = Array(reachedMilestones).sorted()
        ProgressStore.shared.update { saved in
            saved.unlockedMilestoneAltitudes = altitudes
        }
    }

    // MARK: - Fallback Data

    static let fallbackMilestones: [Milestone] = [
        Milestone(altitude: 0, title: "Ground Zero", surreal_comment: "The starting point. Gravity is 1G. Enjoy it while it lasts.", background_effect_type: "none"),
        Milestone(altitude: 333, title: "Tokyo Tower", surreal_comment: "A red and white steel structure. Physics doesn't care about tourism.", background_effect_type: "none"),
        Milestone(altitude: 8848, title: "Mt. Everest", surreal_comment: "The air is thin. You don't have lungs, so it's irrelevant.", background_effect_type: "wind_particles"),
        Milestone(altitude: 100_000, title: "Kármán Line", surreal_comment: "Space begins here. The sky turns black, not out of malice, but lack of scattering.", background_effect_type: "fade_to_black"),
        Milestone(altitude: 400_000, title: "ISS Orbit", surreal_comment: "You are falling around the Earth. It's called orbit. Don't vomit.", background_effect_type: "floating_debris"),
        Milestone(altitude: 384_400_000, title: "The Moon", surreal_comment: "A desolate rock. Lower gravity means slower falls. Timing is key.", background_effect_type: "moon_surface"),
        Milestone(altitude: 1.496e11, title: "1 AU — Sun Distance", surreal_comment: "It's hot. But in a vacuum, heat transfer is inefficient. You're fine.", background_effect_type: "solar_glare"),
        Milestone(altitude: 9.461e15, title: "1 Light Year", surreal_comment: "The concept of 'distance' starts to lose meaning. Time dilation active.", background_effect_type: "star_streaks"),
        Milestone(altitude: 2.366e22, title: "Andromeda", surreal_comment: "A trillion stars. None of them know you exist.", background_effect_type: "galaxy_spiral"),
        Milestone(altitude: 1.305e26, title: "Event Horizon", surreal_comment: "The edge of the observable universe. There is nothing beyond. Jump anyway.", background_effect_type: "cmb_noise")
    ]
}
