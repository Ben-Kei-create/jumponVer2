// ProgressStore.swift
// JumpOn 2: Event Horizon
//
// Lightweight on-device persistence for lifetime progress.
// Uses UserDefaults + Codable JSON under a versioned key.
// Corrupt or future-version payloads fall back to a fresh save.

import Foundation

// MARK: - Saved Progress

struct SavedProgress: Codable, Equatable {
    var version: Int
    var bestAltitude: Double
    var highestPhase: WorldPhase
    var currentDarkMatter: Int
    var totalDarkMatter: Int
    var mutationIDs: [String]
    var unlockedMilestoneAltitudes: [Double]

    static let empty = SavedProgress(
        version: ProgressStore.currentVersion,
        bestAltitude: 0,
        highestPhase: .ground,
        currentDarkMatter: 0,
        totalDarkMatter: 0,
        mutationIDs: [],
        unlockedMilestoneAltitudes: []
    )

    enum CodingKeys: String, CodingKey {
        case version
        case bestAltitude
        case highestPhase
        case currentDarkMatter
        case totalDarkMatter
        case mutationIDs
        case unlockedMilestoneAltitudes
    }

    init(
        version: Int,
        bestAltitude: Double,
        highestPhase: WorldPhase,
        currentDarkMatter: Int,
        totalDarkMatter: Int,
        mutationIDs: [String],
        unlockedMilestoneAltitudes: [Double]
    ) {
        self.version = version
        self.bestAltitude = bestAltitude
        self.highestPhase = highestPhase
        self.currentDarkMatter = currentDarkMatter
        self.totalDarkMatter = totalDarkMatter
        self.mutationIDs = mutationIDs
        self.unlockedMilestoneAltitudes = unlockedMilestoneAltitudes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decodeIfPresent(Int.self, forKey: .version) ?? 1
        bestAltitude = try container.decodeIfPresent(Double.self, forKey: .bestAltitude) ?? 0
        if let phaseRaw = try container.decodeIfPresent(String.self, forKey: .highestPhase),
           let phase = WorldPhase(rawValue: phaseRaw) {
            highestPhase = phase
        } else {
            highestPhase = .ground
        }
        currentDarkMatter = try container.decodeIfPresent(Int.self, forKey: .currentDarkMatter) ?? 0
        totalDarkMatter = try container.decodeIfPresent(Int.self, forKey: .totalDarkMatter) ?? 0
        mutationIDs = try container.decodeIfPresent([String].self, forKey: .mutationIDs) ?? []
        unlockedMilestoneAltitudes = try container.decodeIfPresent([Double].self, forKey: .unlockedMilestoneAltitudes) ?? []
    }

    /// Drop impossible values so a damaged save cannot crash gameplay.
    func sanitized() -> SavedProgress {
        let knownMutationIDs = Set(MutationCatalog.all.map(\.id))
        var seenMutations = Set<String>()
        let cleanedMutations = mutationIDs.filter { id in
            guard knownMutationIDs.contains(id), !seenMutations.contains(id) else { return false }
            seenMutations.insert(id)
            return true
        }

        let cleanedMilestones = Array(
            Set(unlockedMilestoneAltitudes.filter { $0.isFinite && $0 >= 0 })
        ).sorted()

        let safeBest = (bestAltitude.isFinite && bestAltitude > 0) ? bestAltitude : 0
        let safeCurrentDM = max(0, currentDarkMatter)
        let safeTotalDM = max(safeCurrentDM, max(0, totalDarkMatter))
        return SavedProgress(
            version: ProgressStore.currentVersion,
            bestAltitude: safeBest,
            highestPhase: WorldPhase.phase(forAltitude: safeBest),
            currentDarkMatter: safeCurrentDM,
            totalDarkMatter: safeTotalDM,
            mutationIDs: cleanedMutations,
            unlockedMilestoneAltitudes: cleanedMilestones
        )
    }
}

// MARK: - Progress Store

final class ProgressStore {
    static let shared = ProgressStore()
    static let defaultsKey = "jumpon2.progress.v1"
    static let currentVersion = 1

    private let defaults: UserDefaults
    private var cache: SavedProgress

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.cache = .empty
        self.cache = loadFromDefaults()
    }

    func load() -> SavedProgress {
        cache
    }

    /// Mutate the cached save and write it back. Other fields stay intact.
    func update(_ mutate: (inout SavedProgress) -> Void) {
        var next = cache
        mutate(&next)
        save(next)
    }

    func save(_ progress: SavedProgress) {
        let sanitized = progress.sanitized()
        cache = sanitized
        do {
            let data = try JSONEncoder().encode(sanitized)
            defaults.set(data, forKey: Self.defaultsKey)
        } catch {
            // Disk write failure is non-fatal; in-memory cache still holds progress.
        }
    }

    func reset() {
        defaults.removeObject(forKey: Self.defaultsKey)
        cache = .empty
    }

    private func loadFromDefaults() -> SavedProgress {
        guard let data = defaults.data(forKey: Self.defaultsKey) else {
            return .empty
        }

        do {
            let decoded = try JSONDecoder().decode(SavedProgress.self, from: data)
            if decoded.version > Self.currentVersion {
                return .empty
            }
            return decoded.sanitized()
        } catch {
            return .empty
        }
    }
}
