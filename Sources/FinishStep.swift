import SwiftUI

/// כותב PDF לקובץ זמני לצורך שיתוף
func writePDF(_ cv: CV) -> URL? {
    let clean = cv.name.trimmed.components(separatedBy: CharacterSet(charactersIn: "/\\:*?\"<>|")).joined()
    // שם קובץ מוגבל ל-255 בתים; שם ארוך היה מעלים את כפתורי השיתוף וההדפסה
    let safe = String(String.UnicodeScalarView(clean.unicodeScalars.prefix(50)))
    let title = safe.isEmpty ? "קורות חיים" : "קורות חיים - \(safe)"
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(title + ".pdf")
    do {
        try makeDocument(cv).pdf(title: title).write(to: url, options: .atomic)
        return url
    } catch {
        return nil
    }
}

struct FinishStep: View {
    @EnvironmentObject var store: Store
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var url: URL?

    var body: some View {
        Text("בחרו תבנית").font(.headline)
        // בטקסט ענק הכפתורים זה מתחת לזה, כדי שמילה לא תישבר באמצע
        let templates = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
        templates {
            ForEach(TemplateKind.allCases) { kind in
                let chosen = store.cv.template == kind
                Button { store.cv.template = kind } label: {
                    Text(kind.title)
                        .font(.subheadline.weight(chosen ? .bold : .regular))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(chosen ? Color("AccentColor") : Color.white, in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(chosen ? Color.white : Color.primary)
                }
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        VStack(spacing: 10) {
            if let url {
                ShareLink(item: url) {
                    Label("שיתוף PDF", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity).foregroundStyle(.white)
                }
                .buttonStyle(.borderedProminent)
                Button { printPDF(url) } label: {
                    Label("הדפסה", systemImage: "printer").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .controlSize(.large)
        .task(id: store.cv) {
            try? await Task.sleep(for: .milliseconds(200))
            if !Task.isCancelled { url = writePDF(store.cv) }
        }
        Text("אפשר לחזור לכל שלב ולתקן. הפרטים שמורים במכשיר בלבד.\n\(credit)")
            .font(.footnote)
            .foregroundStyle(.secondary)
    }

    private func printPDF(_ url: URL) {
        let controller = UIPrintInteractionController.shared
        let info = UIPrintInfo(dictionary: nil)
        info.outputType = .general
        info.jobName = url.deletingPathExtension().lastPathComponent
        controller.printInfo = info
        controller.printingItem = url
        controller.present(animated: true)
    }
}
