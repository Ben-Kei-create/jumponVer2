// LogarithmicScaler.swift
// JumpOn 2: Event Horizon
//
// Maps values from 1 meter to 1.3×10²⁶ meters (observable universe)
// onto a finite screen without floating-point catastrophe.
// This is the mathematical equivalent of fitting an elephant into a matchbox.

import Foundation

// MARK: - LogarithmicScaler

struct LogarithmicScaler {
    /// The minimum altitude value (1 meter — the floor is real)
    let minValue: Double = 1.0

    /// The maximum altitude value (observable universe radius in meters)
    /// 13.8 billion light-years ≈ 1.305×10²⁶ meters
    let maxValue: Double = 1.305e26

    /// Screen range in points (mapped output)
    let screenMin: Double
    let screenMax: Double

    init(screenMin: Double = 0.0, screenMax: Double = 1.0) {
        self.screenMin = screenMin
        self.screenMax = screenMax
    }

    /// Maps an altitude (in meters) to a normalized screen position [0, 1].
    /// Uses log₁₀ to compress the absurd range into something renderable.
    ///
    /// log₁₀(1) = 0, log₁₀(1.305×10²⁶) ≈ 26.115
    /// So we're mapping [0, ~26.1] → [screenMin, screenMax].
    func normalize(_ altitude: Double) -> Double {
        guard altitude > 0 else { return screenMin }
        let logAlt = log10(max(altitude, minValue))
        let logMax = log10(maxValue)
        let t = logAlt / logMax
        return screenMin + t * (screenMax - screenMin)
    }

    /// Inverse: maps a screen position back to an altitude.
    /// For UI interactions (e.g., "where on the progress bar am I?").
    func denormalize(_ screenPos: Double) -> Double {
        let logMax = log10(maxValue)
        let t = (screenPos - screenMin) / (screenMax - screenMin)
        let logAlt = t * logMax
        return pow(10.0, logAlt)
    }

    /// Returns a human-readable string for an altitude value.
    /// Because "3.7×10¹⁸ meters" is not helpful to most humans.
    static func formatAltitude(_ meters: Double) -> String {
        switch meters {
        case ..<1:
            return String(format: "%.1f cm", meters * 100)
        case ..<1_000:
            return String(format: "%.1f m", meters)
        case ..<1_000_000:
            return String(format: "%.2f km", meters / 1_000)
        case ..<1e9:
            return String(format: "%.1f Mm", meters / 1e6) // Megameters
        case ..<1.496e11:
            return String(format: "%.2f × Earth radius", meters / 6.371e6)
        case ..<9.461e15:
            return String(format: "%.3f AU", meters / 1.496e11)
        case ..<3.086e22:
            return String(format: "%.2f ly", meters / 9.461e15) // Light-years
        case ..<3.086e25:
            return String(format: "%.2f kly", meters / 9.461e18) // Kilo light-years
        default:
            return String(format: "%.2f Mly", meters / 9.461e21) // Mega light-years
        }
    }
}

// MARK: - World Phase

/// As altitude increases, the game transitions through distinct "phases"
/// each with different visual styles and physics tweaks.
/// Think of it as the universe slowly losing its mind.
enum WorldPhase: String, CaseIterable, Codable {
    case ground          // 0 – 100m: Normal. Boring. Safe.
    case atmosphere      // 100m – 100km: Wind picks up. Sky darkens.
    case space           // 100km – 384,400km (Moon): Silence. Stars appear.
    case solarSystem     // Moon – 4.5 billion km (Neptune orbit): Lonely.
    case interstellar    // Neptune – 4.24 ly (Proxima Centauri): Very lonely.
    case galactic        // 4.24 ly – 100,000 ly (Milky Way diameter): Existential.
    case intergalactic   // 100k ly – 1 billion ly: The void stares back.
    case cosmic          // 1 billion ly – 13.8 billion ly: Time has no meaning here.
    case eventHorizon    // 13.8 billion ly: You've reached the edge. Now what?

    static func phase(forAltitude meters: Double) -> WorldPhase {
        switch meters {
        case ..<100:                    return .ground
        case ..<100_000:                return .atmosphere
        case ..<3.844e8:                return .space
        case ..<4.5e12:                 return .solarSystem
        case ..<4.014e16:               return .interstellar
        case ..<9.461e20:               return .galactic
        case ..<9.461e24:               return .intergalactic
        case ..<1.305e26:               return .cosmic
        default:                        return .eventHorizon
        }
    }

    /// Background color transitions (from clinical white to absolute void)
    var backgroundWhiteness: Double {
        switch self {
        case .ground:       return 1.0
        case .atmosphere:   return 0.95
        case .space:        return 0.15
        case .solarSystem:  return 0.10
        case .interstellar: return 0.07
        case .galactic:     return 0.05
        case .intergalactic: return 0.03
        case .cosmic:       return 0.01
        case .eventHorizon: return 0.0
        }
    }

    /// Stickman line color (inverts as background darkens)
    var strokeWhiteness: Double {
        return backgroundWhiteness < 0.5 ? 1.0 : 0.0
    }

    var displayName: String {
        switch self {
        case .ground:       return "Ground Level"
        case .atmosphere:   return "Atmosphere"
        case .space:        return "Low Orbit"
        case .solarSystem:  return "Solar System"
        case .interstellar: return "Interstellar Space"
        case .galactic:     return "Galactic Scale"
        case .intergalactic: return "Intergalactic Void"
        case .cosmic:       return "Cosmic Web"
        case .eventHorizon: return "Event Horizon"
        }
    }
}
