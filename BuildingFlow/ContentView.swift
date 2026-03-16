import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var splashDone = false

    var body: some View {
        Group {
            if !splashDone {
                SplashView(onComplete: { splashDone = true })
            } else if !appState.hasCompletedOnboarding {
                OnboardingView()
            } else {
                MainTabView()
            }
        }
        .preferredColorScheme(.dark)
    }
}
