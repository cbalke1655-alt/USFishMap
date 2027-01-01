import SwiftUI

@main
struct USFishMapApp: App {
    @StateObject private var state = FishingAppState.shared

    var body: some Scene {
        WindowGroup {
            MainWaterView(state: state)
                .preferredColorScheme(.dark)
        }
    }
}
