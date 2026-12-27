// HapticsManager.swift
// JumpOn 2: Event Horizon
//
// Custom haptic patterns using CoreHaptics.
// The "Stretch": a growing low-frequency hum as the trampoline sinks.
// The "Release": a sharp transient crack when the stickman launches.
// The "Perfect": screen-shaking intensity reserved for flawless timing.
// Devices without a Taptic Engine (Simulator, many iPads) skip playback.

import CoreHaptics
import UIKit

final class HapticsManager {
    private var engine: CHHapticEngine?
    private var stretchPlayer: CHHapticAdvancedPatternPlayer?
    private var isEngineReady = false

    /// Simulator, iPad, and some older devices report no haptic hardware.
    /// Every playback path must no-op instead of throwing.
    private var hardwareSupportsHaptics: Bool {
        CHHapticEngine.capabilitiesForHardware().supportsHaptics
    }

    // MARK: - Engine Lifecycle

    func prepareEngine() {
        guard hardwareSupportsHaptics else {
            engine = nil
            isEngineReady = false
            return
        }

        do {
            if engine == nil {
                engine = try CHHapticEngine()
                engine?.playsHapticsOnly = true

                engine?.stoppedHandler = { [weak self] _ in
                    self?.isEngineReady = false
                }

                engine?.resetHandler = { [weak self] in
                    self?.restartEngineAfterReset()
                }
            }

            try engine?.start()
            isEngineReady = true
        } catch {
            engine = nil
            isEngineReady = false
        }
    }

    /// Returns a running engine, or nil when haptics are unavailable.
    private func readyEngine() -> CHHapticEngine? {
        guard hardwareSupportsHaptics else { return nil }
        if !isEngineReady || engine == nil {
            prepareEngine()
        }
        guard isEngineReady, let engine else { return nil }
        return engine
    }

    private func restartEngineAfterReset() {
        guard hardwareSupportsHaptics else {
            isEngineReady = false
            return
        }
        do {
            try engine?.start()
            isEngineReady = true
        } catch {
            isEngineReady = false
        }
    }

    // MARK: - The "Stretch" (Trampoline Sinking)

    /// A continuous, low-intensity haptic that grows as the trampoline
    /// bends further. Feels like rubber stretching under your thumb.
    func playStretch(intensity: Float) {
        guard let engine = readyEngine() else { return }

        let clampedIntensity = min(max(intensity, 0.0), 1.0)

        do {
            // Continuous low-frequency rumble
            let hapticIntensity = CHHapticEventParameter(
                parameterID: .hapticIntensity,
                value: clampedIntensity * 0.4 // Keep it subtle
            )
            let sharpness = CHHapticEventParameter(
                parameterID: .hapticSharpness,
                value: 0.1 // Very dull, bassy
            )

            let event = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [hapticIntensity, sharpness],
                relativeTime: 0,
                duration: 0.05 // Short pulse, called repeatedly
            )

            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Haptic failure is non-fatal. The stickman doesn't care.
        }
    }

    // MARK: - The "Release" (Launch)

    /// A sharp, high-intensity transient. The snap of a rubber band.
    /// The crack of a whip. The sound of physics being violated.
    func playRelease() {
        guard let engine = readyEngine() else { return }

        do {
            // Sharp transient hit
            let sharpHit = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                ],
                relativeTime: 0
            )

            // Follow-up rumble (the aftershock)
            let aftershock = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
                ],
                relativeTime: 0.02,
                duration: 0.15
            )

            // Fade-out rumble
            let fadeOut = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.2),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.1)
                ],
                relativeTime: 0.17,
                duration: 0.1
            )

            let pattern = try CHHapticPattern(events: [sharpHit, aftershock, fadeOut], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Still non-fatal. Vibration is optional. Physics is not.
        }
    }

    // MARK: - The "Perfect" (God-Tier Tap)

    /// Reserved for the rarest of taps. A double-transient with a
    /// resonant decay. The user's finger will remember this.
    func playPerfect() {
        guard let engine = readyEngine() else { return }

        do {
            let events: [CHHapticEvent] = [
                // First hit — the contact
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                    ],
                    relativeTime: 0
                ),
                // Brief silence (10ms) — the "hold"
                // Second hit — the RELEASE
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.8)
                    ],
                    relativeTime: 0.03
                ),
                // Deep resonant decay
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)
                    ],
                    relativeTime: 0.05,
                    duration: 0.25
                ),
                // Final whisper
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.1),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.05)
                    ],
                    relativeTime: 0.30,
                    duration: 0.15
                )
            ]

            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // At this point, if haptics fail, the user has bigger problems.
        }
    }

    // MARK: - The "Landing" (Touching the Trampoline)

    /// A soft thud when the stickman first contacts the trampoline.
    func playLanding() {
        guard let engine = readyEngine() else { return }

        do {
            let thud = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
                ],
                relativeTime: 0
            )

            let pattern = try CHHapticPattern(events: [thud], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {}
    }

    // MARK: - Doppler Wind (Velocity-Dependent Pitch)

    /// Simulates the Doppler effect through haptics.
    /// Low velocity: slow, low-frequency pulses (wind whoosh).
    /// High velocity: rapid, sharp pulses (screaming through spacetime).
    /// Near light speed: silence (no medium to carry vibration in vacuum).
    func playDopplerWind(speedRatio: Float) {
        guard let engine = readyEngine() else { return }
        guard speedRatio < 0.95 else { return } // Near c: eerie silence. Vacuum wins.

        let clampedRatio = min(max(speedRatio, 0.0), 0.95)

        // Sharpness increases with speed (low rumble → high whine)
        let sharpness = clampedRatio * 0.8
        // Intensity peaks at ~0.7c then fades (Doppler redshift into inaudibility)
        let intensity: Float = clampedRatio < 0.7
            ? clampedRatio * 0.6
            : (1.0 - clampedRatio) * 2.0 * 0.6
        // Duration shortens with speed (pulses get faster)
        let duration: Double = Double(0.08 - clampedRatio * 0.06)

        do {
            let event = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
                ],
                relativeTime: 0,
                duration: duration
            )
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // The void doesn't vibrate. Neither does a failed haptic engine.
        }
    }

    // MARK: - Spaghettification Warning

    /// A deeply unsettling low-frequency pulse when tidal forces begin stretching.
    /// Fires once at onset (0.5c). The stickman should feel this in its bones.
    /// (It doesn't have bones. It's a line. The user has bones though.)
    func playSpaghettificationOnset() {
        guard let engine = readyEngine() else { return }

        do {
            let events: [CHHapticEvent] = [
                // Deep bass throb
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.9),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.05)
                    ],
                    relativeTime: 0,
                    duration: 0.4
                ),
                // Sharp crack (the moment of no return)
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.9)
                    ],
                    relativeTime: 0.2
                ),
                // Eerie fade
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.3),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.02)
                    ],
                    relativeTime: 0.4,
                    duration: 0.3
                )
            ]
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {}
    }

    // MARK: - Stop

    func stopAll() {
        try? stretchPlayer?.stop(atTime: CHHapticTimeImmediate)
        stretchPlayer = nil
    }
}
