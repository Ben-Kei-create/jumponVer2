# JumpOn 2: Event Horizon — Technical Design Document

## Overview

**JumpOn 2: Event Horizon** is the sequel to the cult-classic iOS physics jumper.
A stickman bounces on a trampoline from Ground (0m) to the Edge of the Observable Universe (13.8 billion light-years).

The laws of physics change as altitude increases.

## Architecture

```
JumpOn2/
├── Sources/
│   ├── JumpOn2App.swift          # App entry point
│   ├── Physics/
│   │   ├── PhysicsEngine.swift   # Core physics: gravity, drag, trampoline, relativity
│   │   └── LogarithmicScaler.swift # Maps 1m–10²⁶m to screen coordinates
│   ├── State/
│   │   ├── GameState.swift       # MVVM + Redux-like single source of truth
│   │   └── ProgressStore.swift   # UserDefaults persistence for lifetime progress
│   ├── Rendering/
│   │   └── GameCanvas.swift      # SwiftUI Canvas rendering (no SpriteKit)
│   ├── Haptics/
│   │   └── HapticsManager.swift  # CoreHaptics patterns (Stretch/Release/Perfect)
│   ├── Mutations/
│   │   └── Mutation.swift        # Roguelite mutation system (The Lab)
│   ├── Data/
│   │   └── MilestoneManager.swift # Altitude milestone tracking
│   ├── Views/
│   │   ├── ContentView.swift     # Root view + all UI screens
│   │   └── LabView.swift         # The Lab (mutation purchase screen)
│   └── Resources/
│       └── UniverseData.json     # 19 altitude milestones with surreal commentary
```

## Key Systems

### 1. Physics Engine
- **Variable Gravity:** g = GM/(R+h)² — weakens with altitude
- **Atmospheric Drag:** ρ(h) = ρ₀ × exp(-h/H) — drops exponentially
- **Trampoline Spring:** F = kx + bv (Hooke's law + damping)
- **Relativistic Time Dilation:** γ = 1/√(1 - v²/c²) — timestep shrinks as v→c

### 2. The "Snap" Mechanic
- Tap at maximum trampoline depression = PERFECT (1.5× launch bonus)
- Visual: screen shake, color invert, haptic transient
- Tap window shrinks with relativistic speed (0.15s → 0.02s)

### 3. Logarithmic Scale
- Game handles altitudes from 1m to 1.305×10²⁶m
- log₁₀ mapping prevents floating-point overflow
- Altitude bar uses phase markers (Kármán, Moon, Sun, Galaxy, etc.)

### 4. World Phases
Nine phases from Ground to Event Horizon, each with distinct:
- Background color (white → black)
- Line color inversion
- Star density and visual effects

### 5. Roguelite Mutations (The Lab)
Seven mutations purchasable with Dark Matter:
- Aerodynamic Head (-40% drag)
- Tungsten Bones (+mass, +spring)
- Quantum Legs (+30% spring)
- Vacuum Skin (-80% drag)
- Neutron Star Core (+mass, +spring, -gravity)
- Dark Energy Infusion (-50% gravity)
- Hawking Radiation Exhaust (+spring, -gravity)

### 6. Haptic Feedback (CoreHaptics)
- **Stretch:** Low-frequency continuous hum during trampoline contact
- **Release:** Sharp transient + aftershock on launch
- **Perfect:** Double-transient with resonant decay
- **Landing:** Soft thud on trampoline contact

## Target
- SwiftUI (iOS 17+)
- Combine for reactive state
- Canvas API for rendering
- CoreHaptics for tactile feedback (no-op on devices without haptics)
- UserDefaults for on-device progress (best altitude, milestones, Dark Matter, Lab upgrades)
- No external dependencies
