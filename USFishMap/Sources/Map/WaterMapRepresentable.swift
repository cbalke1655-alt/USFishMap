import SwiftUI

struct WaterMapRepresentable: UIViewControllerRepresentable {
    @ObservedObject var state: FishingAppState

    func makeUIViewController(context: Context) -> WaterMapViewController {
        WaterMapViewController(state: state)
    }

    func updateUIViewController(_ uiViewController: WaterMapViewController, context: Context) {
        // Updates are driven reactively via Combine inside WaterMapViewController.
    }
}
