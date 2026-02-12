// Mutation.swift
// JumpOn 2: Event Horizon
//
// The Lab: where a stickman goes to transcend its geometric limitations.
// Each mutation alters the physics engine parameters.
// Some make you faster. Some make you heavier. All make you weirder.

import Foundation

// MARK: - Mutation Effect

enum MutationEffect: Codable, Equatable {
    case gravityMultiplier(Double)
    case dragMultiplier(Double)
    case springMultiplier(Double)
    case massMultiplier(Double)

    // Codable conformance
    enum CodingKeys: String, CodingKey {
        case type, value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        let value = try container.decode(Double.self, forKey: .value)
        switch type {
        case "gravity":  self = .gravityMultiplier(value)
        case "drag":     self = .dragMultiplier(value)
        case "spring":   self = .springMultiplier(value)
        case "mass":     self = .massMultiplier(value)
        default:         self = .gravityMultiplier(1.0)
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .gravityMultiplier(let v):
            try container.encode("gravity", forKey: .type)
            try container.encode(v, forKey: .value)
        case .dragMultiplier(let v):
            try container.encode("drag", forKey: .type)
            try container.encode(v, forKey: .value)
        case .springMultiplier(let v):
            try container.encode("spring", forKey: .type)
            try container.encode(v, forKey: .value)
        case .massMultiplier(let v):
            try container.encode("mass", forKey: .type)
            try container.encode(v, forKey: .value)
        }
    }
}

// MARK: - Mutation

struct Mutation: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let description: String
    let scientificNote: String  // The "mad science teacher" explanation
    let cost: Int               // Dark Matter cost
    let iconSymbol: String      // SF Symbol name
    let effects: [MutationEffect]

    static func == (lhs: Mutation, rhs: Mutation) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Mutation Catalog

/// All available mutations. Unlocked progressively.
/// Each one is scientifically "justified" in the most unhinged way possible.
enum MutationCatalog {
    static let all: [Mutation] = [
        Mutation(
            id: "aerodynamic_head",
            name: "Aerodynamic Head",
            description: "Reshape skull into a cone. Reduces air drag by 40%.",
            scientificNote: "The human skull is aerodynamically embarrassing. A cone reduces the drag coefficient from ~1.0 to ~0.5. Your stickman's social life will suffer, but physics doesn't care about social lives.",
            cost: 50,
            iconSymbol: "triangle.fill",
            effects: [.dragMultiplier(0.6)]
        ),
        Mutation(
            id: "tungsten_bones",
            name: "Tungsten Bones",
            description: "Replace skeleton with tungsten. 3.4× heavier. Falls faster. Stores more energy.",
            scientificNote: "Tungsten has a density of 19,250 kg/m³ vs bone's 1,900 kg/m³. Your trampoline will hate you, but kinetic energy is ½mv², and v is what we're here for.",
            cost: 75,
            iconSymbol: "cube.fill",
            effects: [.massMultiplier(2.0), .springMultiplier(1.3)]
        ),
        Mutation(
            id: "quantum_legs",
            name: "Quantum Legs",
            description: "Legs exist in superposition. 30% chance of double spring force.",
            scientificNote: "In quantum mechanics, a particle can be in multiple states simultaneously. Your legs now do the same. Schrödinger had a cat; you have legs. Both are equally confused.",
            cost: 100,
            iconSymbol: "atom",
            effects: [.springMultiplier(1.3)]
        ),
        Mutation(
            id: "vacuum_skin",
            name: "Vacuum Skin",
            description: "Skin becomes a perfect vacuum insulator. Air resistance drops to near zero.",
            scientificNote: "If your surface has zero friction with air molecules, drag force approaches zero. This is physically impossible but this is a game about a stickman bouncing to the edge of the universe, so we'll allow it.",
            cost: 150,
            iconSymbol: "wind",
            effects: [.dragMultiplier(0.2)]
        ),
        Mutation(
            id: "neutron_star_core",
            name: "Neutron Star Core",
            description: "Implant a microscopic neutron star in your chest. Absurd mass. Absurd energy.",
            scientificNote: "A teaspoon of neutron star material weighs 6 billion tons. We're using a very small teaspoon. The trampoline springs have been upgraded to compensate. Probably.",
            cost: 300,
            iconSymbol: "star.fill",
            effects: [.massMultiplier(5.0), .springMultiplier(3.0), .gravityMultiplier(0.8)]
        ),
        Mutation(
            id: "dark_energy_infusion",
            name: "Dark Energy Infusion",
            description: "Infuse limbs with dark energy. Gravity's pull weakens by 50%.",
            scientificNote: "Dark energy is responsible for the accelerating expansion of the universe. By injecting it into your stickman, local gravity becomes a suggestion rather than a law. Ethics board approval: pending.",
            cost: 500,
            iconSymbol: "sparkles",
            effects: [.gravityMultiplier(0.5)]
        ),
        Mutation(
            id: "hawking_radiation_exhaust",
            name: "Hawking Radiation Exhaust",
            description: "Emit Hawking radiation downward for a passive thrust. Spring force +100%.",
            scientificNote: "Stephen Hawking proved that black holes slowly evaporate via quantum effects near the event horizon. We've miniaturized this process and pointed it downward. He would either be proud or horrified.",
            cost: 1000,
            iconSymbol: "flame.fill",
            effects: [.springMultiplier(2.0), .gravityMultiplier(0.7)]
        )
    ]

    /// Returns mutations affordable with the given dark matter amount
    static func affordable(darkMatter: Int) -> [Mutation] {
        all.filter { $0.cost <= darkMatter }
    }

    /// Returns mutations unlocked at a given altitude
    static func available(forMaxAltitude altitude: Double) -> [Mutation] {
        let phase = WorldPhase.phase(forAltitude: altitude)
        switch phase {
        case .ground, .atmosphere:
            return Array(all.prefix(2))
        case .space:
            return Array(all.prefix(3))
        case .solarSystem:
            return Array(all.prefix(4))
        case .interstellar:
            return Array(all.prefix(5))
        case .galactic:
            return Array(all.prefix(6))
        case .intergalactic, .cosmic, .eventHorizon:
            return all
        }
    }
}
