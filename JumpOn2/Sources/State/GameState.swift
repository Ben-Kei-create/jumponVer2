// GameState.swift
// JumpOn 2: Event Horizon
//
// Single source of truth. Redux-like unidirectional data flow.
// All game state lives here. All mutations happen here.
// If something changes and you don't know why, look here first.

import SwiftUI
import Combine

// MARK: - Game Mode

enum GameMode: Equatable {
    case title          // Main menu
    case playing        // Active gameplay
    case paused         // Paused
    case lab            // The Lab (mutation screen)
    case gameOver       // You somehow died (not implemented yet, you're immortal)
    case victory        // Reached the Event Horizon. Universe collapses. Good job.
}

// MARK: - Game Action (Redux-style)

enum GameAction {
    case startGame
    case tap
    case pause
    case resume
    case openLab
    case closeLab
    case applyMutation(Mutation)
    case reset
    case resetProgress
    case physicsUpdate(PhysicsFrame)
    case collectDarkMatter(amount: Int)
}

// MARK: - Statistics

struct GameStats: Codable, Equatable {
    var maxAltitude: Double = 0
    var totalJumps: Int = 0
    var perfectJumps: Int = 0
    var totalDarkMatter: Int = 0
    var currentDarkMatter: Int = 0
    var highestPhase: WorldPhase = .ground
}

// MARK: - GameState

final class GameState: ObservableObject {
    // Core state
    @Published var mode: GameMode = .title
    @Published var altitude: Double = 0
    @Published var velocity: Double = 0
    @Published var currentPhase: WorldPhase = .ground
    @Published var timeScaleFactor: Double = 1.0
    @Published var lorentzFactor: Double = 1.0

    // Trampoline visuals
    @Published var trampolineDepression: Double = 0
    @Published var trampolineTension: Double = 0
    @Published var isOnTrampoline: Bool = false
    @Published var isPerfectTapZone: Bool = false

    // Tap feedback
    @Published var lastTapQuality: Double = 0
    @Published var showTapFeedback: Bool = false
    @Published var screenShakeIntensity: Double = 0
    @Published var invertColors: Bool = false

    // Stats & progression
    @Published var stats = GameStats()
    @Published var activeMutations: [Mutation] = []
    @Published var tapWindow: Double = PhysicsConstants.perfectTapWindowBase
    @Published var bestAltitude: Double = 0
    @Published var bestAltitudeDisplay: String = "0 m"
    @Published var progressEpoch: Int = 0

    // Display
    @Published var altitudeDisplay: String = "0 m"
    @Published var velocityDisplay: String = "0 m/s"
    @Published var phaseDisplay: String = "Ground Level"

    // Engine
    let physics = PhysicsEngine()
    private var displayLink: DisplayLinkPublisher?
    private var cancellables = Set<AnyCancellable>()

    // Haptics
    let haptics = HapticsManager()

    // Spaghettification tracking (fire haptic once at onset)
    private var hasFiredSpaghettificationHaptic: Bool = false
    // Doppler wind frame counter (don't fire every frame)
    private var dopplerFrameCounter: Int = 0
    private var lastPersistTime: TimeInterval = 0

    init() {
        haptics.prepareEngine()
        restoreProgress()
    }

    // MARK: - Dispatch

    func dispatch(_ action: GameAction) {
        switch action {
        case .startGame:
            mode = .playing
            physics.reset()
            physics.setInitialDrop(fromHeight: 50.0) // Start 50m up
            beginNewRunKeepingProgress()
            applyMutationsToEngine()
            startGameLoop()

        case .tap:
            guard mode == .playing else { return }
            let quality = physics.performTap()
            handleTapResult(quality: quality)

        case .pause:
            mode = .paused
            stopGameLoop()
            persistProgress(force: true)

        case .resume:
            mode = .playing
            startGameLoop()

        case .openLab:
            mode = .lab
            stopGameLoop()
            persistProgress(force: true)

        case .closeLab:
            mode = .playing
            startGameLoop()

        case .applyMutation(let mutation):
            guard stats.currentDarkMatter >= mutation.cost else { return }
            stats.currentDarkMatter -= mutation.cost
            if !activeMutations.contains(where: { $0.id == mutation.id }) {
                activeMutations.append(mutation)
            }
            applyMutationsToEngine()
            persistProgress(force: true)

        case .reset:
            persistProgress(force: true)
            stopGameLoop()
            mode = .title
            physics.reset()
            altitude = 0
            velocity = 0
            currentPhase = .ground
            screenShakeIntensity = 0
            invertColors = false

        case .resetProgress:
            stopGameLoop()
            ProgressStore.shared.reset()
            stats = GameStats()
            activeMutations = []
            bestAltitude = 0
            bestAltitudeDisplay = LogarithmicScaler.formatAltitude(0)
            applyMutationsToEngine()
            mode = .title
            physics.reset()
            altitude = 0
            velocity = 0
            currentPhase = .ground
            screenShakeIntensity = 0
            invertColors = false
            progressEpoch += 1

        case .physicsUpdate(let frame):
            updateFromPhysics(frame)

        case .collectDarkMatter(let amount):
            stats.currentDarkMatter += amount
            stats.totalDarkMatter += amount
            persistProgress(force: true)
        }
    }

    // MARK: - Game Loop

    private func startGameLoop() {
        displayLink = DisplayLinkPublisher()
        displayLink?.framePublisher
            .receive(on: RunLoop.main)
            .sink { [weak self] dt in
                self?.tick(dt: dt)
            }
            .store(in: &cancellables)
    }

    private func stopGameLoop() {
        cancellables.removeAll()
        displayLink = nil
    }

    private func tick(dt: Double) {
        guard mode == .playing else { return }

        let frame = physics.step(dt: dt)
        dispatch(.physicsUpdate(frame))

        // Dark matter collection: random chance based on altitude
        if frame.altitude > 100_000 { // Above 100km
            let chance = min(frame.altitude / 1e20, 0.05) // Up to 5% per frame
            if Double.random(in: 0...1) < chance {
                dispatch(.collectDarkMatter(amount: 1))
            }
        }

        // Doppler wind haptic (every 6th frame to avoid haptic saturation)
        dopplerFrameCounter += 1
        let speedRatio = Float(abs(frame.velocity) / PhysicsConstants.speedOfLight)
        if dopplerFrameCounter % 6 == 0 && speedRatio > 0.05 && !frame.trampoline.isContact {
            haptics.playDopplerWind(speedRatio: speedRatio)
        }

        // Spaghettification onset haptic (fires once when crossing 0.5c)
        if speedRatio > Float(PhysicsConstants.spaghettificationOnset) && !hasFiredSpaghettificationHaptic {
            hasFiredSpaghettificationHaptic = true
            haptics.playSpaghettificationOnset()
        } else if speedRatio < Float(PhysicsConstants.spaghettificationOnset) * 0.8 {
            hasFiredSpaghettificationHaptic = false // Reset for next acceleration
        }

        // Victory check
        if frame.altitude >= 1.305e26 {
            mode = .victory
            stopGameLoop()
            persistProgress(force: true)
        }
    }

    // MARK: - State Updates

    private func updateFromPhysics(_ frame: PhysicsFrame) {
        altitude = frame.altitude
        velocity = frame.velocity
        timeScaleFactor = frame.timeScaleFactor
        lorentzFactor = frame.lorentzFactor
        tapWindow = frame.tapWindow

        trampolineDepression = frame.trampoline.depression
        trampolineTension = frame.trampoline.normalizedTension
        isOnTrampoline = frame.trampoline.isContact
        isPerfectTapZone = frame.isPerfectTapZone

        // Phase transitions
        let newPhase = WorldPhase.phase(forAltitude: frame.altitude)
        if newPhase != currentPhase {
            currentPhase = newPhase
            phaseDisplay = newPhase.displayName
        }

        // Update stats
        if frame.altitude > stats.maxAltitude {
            stats.maxAltitude = frame.altitude
        }
        if frame.altitude > bestAltitude {
            bestAltitude = frame.altitude
            bestAltitudeDisplay = LogarithmicScaler.formatAltitude(bestAltitude)
            persistProgress()
        }
        let phase = WorldPhase.phase(forAltitude: max(bestAltitude, stats.maxAltitude))
        if let newIndex = WorldPhase.allCases.firstIndex(of: phase),
           let oldIndex = WorldPhase.allCases.firstIndex(of: stats.highestPhase),
           newIndex > oldIndex {
            stats.highestPhase = phase
        }

        // Display strings
        altitudeDisplay = LogarithmicScaler.formatAltitude(frame.altitude)
        velocityDisplay = formatVelocity(frame.velocity)
    }

    private func handleTapResult(quality: Double) {
        lastTapQuality = quality
        showTapFeedback = true
        stats.totalJumps += 1

        if quality >= 0.95 {
            stats.perfectJumps += 1
            screenShakeIntensity = 1.0
            invertColors = true
            haptics.playRelease()

            // Reset visual effects after a short delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
                self?.invertColors = false
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                self?.screenShakeIntensity = 0
            }
        } else if quality > 0.5 {
            screenShakeIntensity = quality * 0.5
            haptics.playRelease()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                self?.screenShakeIntensity = 0
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.showTapFeedback = false
        }
    }

    // MARK: - Persistence

    /// Lab unlocks use the lifetime best, including the current run.
    var labUnlockAltitude: Double {
        max(bestAltitude, stats.maxAltitude)
    }

    func persistProgress(force: Bool = false) {
        let now = Date().timeIntervalSince1970
        if !force && now - lastPersistTime < 1.0 { return }
        lastPersistTime = now

        ProgressStore.shared.update { saved in
            saved.bestAltitude = max(saved.bestAltitude, bestAltitude)
            saved.highestPhase = WorldPhase.phase(forAltitude: saved.bestAltitude)
            saved.currentDarkMatter = stats.currentDarkMatter
            saved.totalDarkMatter = stats.totalDarkMatter
            saved.mutationIDs = activeMutations.map(\.id)
        }
    }

    private func restoreProgress() {
        let saved = ProgressStore.shared.load()
        bestAltitude = saved.bestAltitude
        bestAltitudeDisplay = LogarithmicScaler.formatAltitude(saved.bestAltitude)
        stats.currentDarkMatter = saved.currentDarkMatter
        stats.totalDarkMatter = saved.totalDarkMatter
        stats.highestPhase = saved.highestPhase
        stats.maxAltitude = saved.bestAltitude
        activeMutations = saved.mutationIDs.compactMap { id in
            MutationCatalog.all.first { $0.id == id }
        }
        applyMutationsToEngine()
    }

    private func beginNewRunKeepingProgress() {
        let darkMatter = stats.currentDarkMatter
        let totalDarkMatter = stats.totalDarkMatter
        let highestPhase = stats.highestPhase
        stats = GameStats()
        stats.currentDarkMatter = darkMatter
        stats.totalDarkMatter = totalDarkMatter
        stats.highestPhase = highestPhase
        stats.maxAltitude = 0
    }

    // MARK: - Mutations

    private func applyMutationsToEngine() {
        // Reset to defaults
        physics.gravityMultiplier = 1.0
        physics.dragMultiplier = 1.0
        physics.springMultiplier = 1.0
        physics.massMultiplier = 1.0

        // Apply each mutation
        for mutation in activeMutations {
            for effect in mutation.effects {
                switch effect {
                case .gravityMultiplier(let val):
                    physics.gravityMultiplier *= val
                case .dragMultiplier(let val):
                    physics.dragMultiplier *= val
                case .springMultiplier(let val):
                    physics.springMultiplier *= val
                case .massMultiplier(let val):
                    physics.massMultiplier *= val
                }
            }
        }
    }

    // MARK: - Formatting

    private func formatVelocity(_ v: Double) -> String {
        let absV = abs(v)
        let c = PhysicsConstants.speedOfLight
        if absV > c * 0.01 {
            return String(format: "%.4fc", absV / c)
        } else if absV > 1000 {
            return String(format: "%.1f km/s", absV / 1000)
        } else {
            return String(format: "%.1f m/s", absV)
        }
    }
}

// MARK: - DisplayLinkPublisher

/// Wraps CADisplayLink as a Combine publisher for frame-synced updates.
/// On macOS/simulator fallback: uses a Timer at 60fps.
final class DisplayLinkPublisher {
    let framePublisher = PassthroughSubject<Double, Never>()
    private var lastTimestamp: Double = 0
    private var timer: Timer?

    init() {
        // Use a timer for cross-platform compatibility
        // In production, replace with CADisplayLink wrapper for iOS
        lastTimestamp = CFAbsoluteTimeGetCurrent()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            let now = CFAbsoluteTimeGetCurrent()
            let dt = now - self.lastTimestamp
            self.lastTimestamp = now
            // Clamp dt to prevent physics explosions after app resume
            let clampedDt = min(dt, 1.0 / 30.0)
            self.framePublisher.send(clampedDt)
        }
    }

    deinit {
        timer?.invalidate()
    }
}
