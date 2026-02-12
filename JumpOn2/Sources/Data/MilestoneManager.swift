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

    // MARK: - Fallback Data

    static let fallbackMilestones: [Milestone] = [
        Milestone(altitude: 100, title: "100 Meters", surreal_comment: "The Statue of Liberty looks up at you.", background_effect_type: "none"),
        Milestone(altitude: 10_000, title: "10 Kilometers", surreal_comment: "The air is thin. You don't have lungs, so it's fine.", background_effect_type: "wind_lines"),
        Milestone(altitude: 100_000, title: "Kármán Line", surreal_comment: "You are officially in space.", background_effect_type: "stars_appear"),
        Milestone(altitude: 384_400_000, title: "The Moon", surreal_comment: "One small step for a stickman.", background_effect_type: "moon_flyby"),
        Milestone(altitude: 1.496e11, title: "1 AU", surreal_comment: "You just passed the Sun.", background_effect_type: "solar_glow"),
        Milestone(altitude: 4.014e16, title: "Proxima Centauri", surreal_comment: "The nearest star.", background_effect_type: "starfield_dense"),
        Milestone(altitude: 9.461e20, title: "Edge of Milky Way", surreal_comment: "You've left the galaxy.", background_effect_type: "galaxy_receding"),
        Milestone(altitude: 1.305e26, title: "Event Horizon", surreal_comment: "The universe was the trampoline all along.", background_effect_type: "event_horizon")
    ]
}
