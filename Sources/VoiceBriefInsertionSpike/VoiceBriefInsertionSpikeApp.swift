import SwiftUI

@main
struct VoiceBriefInsertionSpikeApp: App {
    @StateObject private var viewModel = SpikeViewModel()

    var body: some Scene {
        WindowGroup("VoiceBrief Insertion Spike") {
            ContentView(viewModel: viewModel)
                .frame(minWidth: 760, minHeight: 620)
        }
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
    }
}
