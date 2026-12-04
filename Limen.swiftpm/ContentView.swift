import SwiftUI
import SwiftData

struct ContentView: View {
    @Query private var profiles: [UserProfile]
    @State private var showingOnboarding = false
    
    var body: some View {
        Group {
            if let profile = profiles.first, profile.onboardingCompleted {
                TabView {
                    HomeView()
                        .tabItem {
                            Label("Home", systemImage: "house.fill")
                        }
                        .toolbarBackground(Color(UIColor.systemBackground), for: .tabBar)
                        .toolbarBackground(.visible, for: .tabBar)
                    
                    HistoryView()
                        .tabItem {
                            Label("History", systemImage: "clock.fill")
                        }
                        .toolbarBackground(Color(UIColor.systemBackground), for: .tabBar)
                        .toolbarBackground(.visible, for: .tabBar)
                    
                    ProfileView()
                        .tabItem {
                            Label("Profile", systemImage: "person.crop.circle.fill")
                        }
                        .toolbarBackground(Color(UIColor.systemBackground), for: .tabBar)
                        .toolbarBackground(.visible, for: .tabBar)
                    
                    SettingsView()
                        .tabItem {
                            Label("Settings", systemImage: "gearshape")
                        }
                        .toolbarBackground(Color(UIColor.systemBackground), for: .tabBar)
                        .toolbarBackground(.visible, for: .tabBar)
                }
                .tint(.blue) // Ensure selected tab is Apple standard blue
            } else {
                OnboardingContainerView(onboardingCompleted: Binding(
                    get: { false },
                    set: { _ in }
                ))
            }
        }
    }
}
