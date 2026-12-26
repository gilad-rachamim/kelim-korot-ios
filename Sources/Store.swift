import SwiftUI

/// הנתונים נשמרים רק בקובץ במכשיר. אין שום תקשורת רשת.
final class Store: ObservableObject {
    @Published var cv: CV { didSet { scheduleSave() } }
    private var pending: DispatchWorkItem?
    private let file: URL?

    init(preset: CV? = nil) {
        if let preset {
            file = nil
            cv = preset
            return
        }
        let dir = URL.applicationSupportDirectory
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("cv.json")
        file = url
        #if DEBUG
        // בדיקות ענן: מתחילים ממכשיר נקי
        if ProcessInfo.processInfo.environment["UITEST_RESET"] == "1" {
            try? FileManager.default.removeItem(at: url)
            UserDefaults.standard.removeObject(forKey: "seenGuide")
        }
        #endif
        if let data = try? Data(contentsOf: url), let saved = try? JSONDecoder().decode(CV.self, from: data) {
            cv = saved
        } else {
            cv = CV()
        }
    }

    private func scheduleSave() {
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.save() }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: work)
    }

    func save() {
        guard let file, let data = try? JSONEncoder().encode(cv) else { return }
        try? data.write(to: file, options: [.atomic, .completeFileProtection])
    }
}
