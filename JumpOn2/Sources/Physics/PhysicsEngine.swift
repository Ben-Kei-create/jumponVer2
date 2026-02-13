// PhysicsEngine.swift
// JumpOn 2: Event Horizon
//
// Handles: Variable gravity (g = GM/r²), atmospheric drag,
// trampoline spring dynamics, and relativistic time dilation.
// Yes, we are simulating general relativity for a stickman on a trampoline.

import Foundation
import Combine

// MARK: - Constants

enum PhysicsConstants {
    static let G: Double = 6.674e-11                    // Gravitational constant (m³/kg/s²)
    static let earthMass: Double = 5.972e24             // Earth mass (kg)
    static let earthRadius: Double = 6.371e6            // Earth radius (m)
    static let speedOfLight: Double = 2.998e8           // c (m/s)
    static let seaLevelAirDensity: Double = 1.225       // kg/m³
    static let atmosphereScaleHeight: Double = 8500.0   // meters
    static let stickmanMass: Double = 70.0              // kg (a surprisingly heavy stickman)
    static let stickmanDragCoefficient: Double = 1.0    // Cd (roughly human-shaped)
    static let stickmanCrossSection: Double = 0.5       // m² (thin, but not that thin)

    // Trampoline properties
    static let trampolineSpringConstant: Double = 8000.0  // N/m
    static let trampolineDamping: Double = 50.0           // Ns/m
    static let trampolineMaxDepression: Double = 2.0      // meters (before structural failure)
    static let trampolineRestHeight: Double = 0.0         // ground level

    // Relativistic threshold: effects become noticeable above 1% of c
    static let relativisticThreshold: Double = 2.998e6    // 0.01c

    // Perfect tap window
    static let perfectTapWindowBase: Double = 0.15        // seconds at low altitude
    static let perfectTapWindowMin: Double = 0.02         // seconds at near-light-speed

    // Spaghettification (tidal force stretching)
    static let spaghettificationOnset: Double = 0.5       // Fraction of c where stretching begins
    static let spaghettificationMaxStretch: Double = 12.0 // Maximum vertical stretch multiplier
}

// MARK: - Trampoline State

struct TrampolineState {
    var depression: Double = 0.0        // How far the trampoline is pushed down (meters)
    var tension: Double = 0.0           // Current spring tension (Newtons)
    var normalizedTension: Double = 0.0 // 0.0 ... 1.0 (for visuals and tap timing)
    var isContact: Bool = false         // Is the stickman on the trampoline?
    var bezierControlY: Double = 0.0    // Y offset for the Bézier curve rendering

    // The critical moment: maximum depression reached
    var isAtMaxDepression: Bool = false
}

// MARK: - Physics Result

struct PhysicsFrame {
    let altitude: Double
    let velocity: Double
    let acceleration: Double
    let timeScaleFactor: Double
    let lorentzFactor: Double
    let gravity: Double
    let airDensity: Double
    let dragForce: Double
    let trampoline: TrampolineState
    let tapWindow: Double
    let isPerfectTapZone: Bool
}

// MARK: - PhysicsEngine

final class PhysicsEngine: ObservableObject {
    // State
    private(set) var altitude: Double = 0.0
    private(set) var velocity: Double = 0.0 // positive = upward
    private(set) var trampoline = TrampolineState()

    // Mutation modifiers (applied from The Lab)
    var gravityMultiplier: Double = 1.0
    var dragMultiplier: Double = 1.0
    var springMultiplier: Double = 1.0
    var massMultiplier: Double = 1.0

    // Tracking for tap timing
    private var previousDepression: Double = 0.0
    private var depressionIncreasing: Bool = true

    // MARK: - Gravity

    /// g = GM / (R + h)² — gravity weakens with altitude.
    /// At sea level: ~9.81 m/s². At ISS orbit (408km): ~8.66 m/s².
    /// At the Moon's distance: ~0.0027 m/s². Eventually: basically zero.
    func gravityAt(altitude h: Double) -> Double {
        let r = PhysicsConstants.earthRadius + max(h, 0)
        let g = (PhysicsConstants.G * PhysicsConstants.earthMass) / (r * r)
        return g * gravityMultiplier
    }

    // MARK: - Air Resistance

    /// Air density drops exponentially with altitude.
    /// ρ(h) = ρ₀ × exp(-h / H)
    /// Above ~100km (Kármán line), it's effectively zero. You're in space. Congratulations.
    func airDensityAt(altitude h: Double) -> Double {
        guard h < 200_000 else { return 0.0 } // Above 200km, no atmosphere
        return PhysicsConstants.seaLevelAirDensity * exp(-h / PhysicsConstants.atmosphereScaleHeight)
    }

    /// F_drag = 0.5 × ρ × v² × Cd × A
    /// Direction always opposes motion.
    func dragForce(velocity v: Double, altitude h: Double) -> Double {
        let rho = airDensityAt(altitude: h)
        let cd = PhysicsConstants.stickmanDragCoefficient * dragMultiplier
        let area = PhysicsConstants.stickmanCrossSection
        let force = 0.5 * rho * v * v * cd * area
        return v > 0 ? -force : force // Opposes direction of travel
    }

    // MARK: - Relativistic Time Dilation

    /// Lorentz factor: γ = 1 / √(1 - v²/c²)
    /// At v=0: γ=1 (normal time). At v→c: γ→∞ (time stops for external observers).
    /// We use this to scale the physics timestep — making everything feel
    /// progressively more "stretched" as you approach the speed of light.
    func lorentzFactor(velocity v: Double) -> Double {
        let c = PhysicsConstants.speedOfLight
        let beta = min(abs(v) / c, 0.9999) // Clamp to prevent singularity
        return 1.0 / sqrt(1.0 - beta * beta)
    }

    /// Time scale factor: the inverse of the Lorentz factor.
    /// As γ increases, the effective dt shrinks — the game "slows down"
    /// but the tap window becomes brutally tight.
    func timeScaleFactor(velocity v: Double) -> Double {
        return 1.0 / lorentzFactor(velocity: v)
    }

    // MARK: - Tap Window

    /// The window of time in which a "perfect tap" is valid.
    /// Shrinks as velocity increases (relativistic contraction of opportunity).
    func tapWindow(velocity v: Double) -> Double {
        let gamma = lorentzFactor(velocity: v)
        let window = PhysicsConstants.perfectTapWindowBase / gamma
        return max(window, PhysicsConstants.perfectTapWindowMin)
    }

    // MARK: - Trampoline Physics

    /// Spring force: F = -kx - bv (Hooke's law + damping)
    /// x = depression depth, v = depression velocity
    private func updateTrampoline(dt: Double) {
        guard trampoline.isContact else {
            trampoline.depression = 0
            trampoline.tension = 0
            trampoline.normalizedTension = 0
            trampoline.bezierControlY = 0
            trampoline.isAtMaxDepression = false
            return
        }

        let k = PhysicsConstants.trampolineSpringConstant * springMultiplier
        let b = PhysicsConstants.trampolineDamping
        let mass = PhysicsConstants.stickmanMass * massMultiplier

        // Depression increases as stickman pushes down
        // velocity < 0 means falling, which increases depression
        let depressionVelocity = -velocity
        trampoline.depression += depressionVelocity * dt
        trampoline.depression = max(0, min(trampoline.depression, PhysicsConstants.trampolineMaxDepression))

        // Spring force (pushes stickman back up)
        let springForce = k * trampoline.depression
        let dampingForce = b * depressionVelocity
        trampoline.tension = springForce - dampingForce

        // Normalized tension for visuals
        let maxForce = k * PhysicsConstants.trampolineMaxDepression
        trampoline.normalizedTension = min(trampoline.tension / maxForce, 1.0)

        // Bézier control point for visual curve
        trampoline.bezierControlY = trampoline.depression * 50.0 // Scale for screen

        // Detect maximum depression (the "perfect tap" moment)
        if trampoline.depression >= previousDepression && depressionIncreasing {
            trampoline.isAtMaxDepression = false
        } else if trampoline.depression < previousDepression && depressionIncreasing {
            // We just passed the peak — this is THE moment
            trampoline.isAtMaxDepression = true
            depressionIncreasing = false
        } else {
            trampoline.isAtMaxDepression = false
        }

        previousDepression = trampoline.depression

        // Apply spring force to velocity
        let springAcceleration = trampoline.tension / mass
        velocity += springAcceleration * dt
    }

    // MARK: - Main Physics Step

    /// Advance the simulation by one frame.
    /// Returns a PhysicsFrame snapshot for rendering.
    @discardableResult
    func step(dt rawDt: Double) -> PhysicsFrame {
        // Apply relativistic time dilation
        let tsf = timeScaleFactor(velocity: velocity)
        let dt = rawDt * tsf

        let mass = PhysicsConstants.stickmanMass * massMultiplier
        let g = gravityAt(altitude: altitude)
        let drag = dragForce(velocity: velocity, altitude: altitude)
        let dragAccel = drag / mass

        // Net acceleration (gravity pulls down, drag opposes motion)
        let gravitationalAccel = -g // Downward
        let totalAccel = gravitationalAccel + dragAccel

        // Only apply gravity/drag when NOT on trampoline
        if !trampoline.isContact {
            velocity += totalAccel * dt
        }

        // Update altitude
        altitude += velocity * dt
        altitude = max(0, altitude)

        // Check trampoline contact
        if altitude <= 0 && velocity <= 0 {
            trampoline.isContact = true
            altitude = 0
        }

        // Update trampoline if in contact
        if trampoline.isContact {
            updateTrampoline(dt: dt)

            // Release from trampoline when depression returns to zero and moving up
            if velocity > 0 && trampoline.depression <= 0.01 {
                trampoline.isContact = false
                trampoline.depression = 0
                depressionIncreasing = true
                previousDepression = 0
            }
        }

        let gamma = lorentzFactor(velocity: velocity)
        let tw = tapWindow(velocity: velocity)
        let density = airDensityAt(altitude: altitude)

        return PhysicsFrame(
            altitude: altitude,
            velocity: velocity,
            acceleration: totalAccel,
            timeScaleFactor: tsf,
            lorentzFactor: gamma,
            gravity: g,
            airDensity: density,
            dragForce: drag,
            trampoline: trampoline,
            tapWindow: tw,
            isPerfectTapZone: trampoline.isAtMaxDepression
        )
    }

    // MARK: - Player Actions

    /// The user tapped. If timing is perfect, apply maximum launch force.
    /// Returns a multiplier (0.0 ... 1.0) indicating tap quality.
    func performTap() -> Double {
        guard trampoline.isContact else { return 0.0 }

        let quality: Double
        if trampoline.isAtMaxDepression {
            // PERFECT TAP — maximum energy transfer
            quality = 1.0
        } else {
            // Partial — based on how close to max depression
            let maxDep = PhysicsConstants.trampolineMaxDepression
            quality = trampoline.depression / maxDep
        }

        // Launch velocity based on stored elastic potential energy
        // E = 0.5 * k * x², v = sqrt(2E/m)
        let k = PhysicsConstants.trampolineSpringConstant * springMultiplier
        let x = trampoline.depression
        let mass = PhysicsConstants.stickmanMass * massMultiplier
        let energy = 0.5 * k * x * x * quality
        let launchVelocity = sqrt(2.0 * energy / mass)

        // Apply a bonus multiplier for perfect taps (the "Snap")
        let perfectBonus: Double = quality >= 0.95 ? 1.5 : 1.0
        velocity = launchVelocity * perfectBonus

        // Release from trampoline
        trampoline.isContact = false
        trampoline.depression = 0
        trampoline.tension = 0
        trampoline.normalizedTension = 0
        trampoline.isAtMaxDepression = false
        depressionIncreasing = true
        previousDepression = 0

        return quality
    }

    // MARK: - Reset

    func reset() {
        altitude = 0
        velocity = 0
        trampoline = TrampolineState()
        previousDepression = 0
        depressionIncreasing = true
    }

    func setInitialDrop(fromHeight height: Double) {
        altitude = height
        velocity = 0
    }
}
