// JumpOn2App.swift
// JumpOn 2: Event Horizon
// The sequel nobody asked for, but the universe demanded.

import SwiftUI

@main
struct JumpOn2App: App {
    @StateObject private var gameState = GameState()
    @StateObject private var milestones = MilestoneManager()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(gameState)
                .environmentObject(milestones)
                .preferredColorScheme(.light)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                gameState.persistProgress(force: true)
            }
        }
    }
}
