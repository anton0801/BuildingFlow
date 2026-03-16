import SwiftUI

@main
struct BuildingFlowApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var viewModel = AppViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environmentObject(viewModel)
                .preferredColorScheme(appState.colorScheme)
        }
    }
}
