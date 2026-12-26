import SwiftUI

@main
struct KorotApp: App {
    @Environment(\.scenePhase) private var phase
    @StateObject private var store: Store

    init() {
        let args = ProcessInfo.processInfo.arguments
        #if targetEnvironment(simulator)
        if args.contains("-selftest") { SelfTest.run() }
        #endif
        _store = StateObject(wrappedValue: Store(preset: args.contains("-demo") ? (args.contains("-empty") ? CV() : .sample) : nil))
    }

    var body: some Scene {
        WindowGroup {
            WizardView()
                .environmentObject(store)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he"))
                .preferredColorScheme(.light)
                .tint(Color("AccentColor"))
        }
        .onChange(of: phase) { _, new in
            if new != .active { store.save() }
        }
    }
}

/// ערך של ארגומנט הפעלה, לצילומי מסך בסימולטור
func launchValue(_ name: String) -> Int? {
    let args = ProcessInfo.processInfo.arguments
    guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
    return Int(args[i + 1])
}
