#if targetEnvironment(simulator)
import UIKit
import PDFKit

/// -selftest: מפיק קבצי PDF לדוגמה, מצלם את העמודים שלהם ובודק אותם (לבנייה בענן)
enum SelfTest {
    static func run() {
        let dir = URL.documentsDirectory
        var failures = 0
        func check(_ name: String, _ ok: Bool) {
            print("\(ok ? "PASS" : "FAIL") \(name)")
            if !ok { failures += 1 }
        }
        for template in TemplateKind.allCases {
            for (label, base, photo) in [("short", CV.sample, false), ("long", CV.longSample, true)] {
                var cv = base
                cv.template = template
                if photo { cv.photo = placeholderPhoto() }
                let name = "\(label)-\(template.rawValue)"
                let document = makeDocument(cv)
                let data = document.pdf(title: name)
                try? data.write(to: dir.appendingPathComponent(name + ".pdf"))
                guard let pdf = PDFDocument(data: data) else { check("\(name) opens", false); continue }
                check("\(name) pages=\(pdf.pageCount)", label == "short" ? pdf.pageCount == 1 : pdf.pageCount > 1)
                let inside = document.pages.allSatisfy { $0.allSatisfy { $0.rect.minY >= 0 && $0.rect.maxY <= pageSize.height + 1 } }
                check("\(name) inside page", inside)
                let text = pdf.string ?? ""
                check("\(name) has email", text.contains("noa.levi@example.com"))
                check("\(name) has phone", text.contains("050-000-0000"))
                for i in 0..<min(pdf.pageCount, 3) {
                    guard let page = pdf.page(at: i) else { continue }
                    let png = page.thumbnail(of: CGSize(width: 1190, height: 1684), for: .mediaBox).pngData()
                    try? png?.write(to: dir.appendingPathComponent("\(name)-p\(i + 1).png"))
                }
            }
        }
        let original = CV.sample
        let saved = try? JSONDecoder().decode(CV.self, from: JSONEncoder().encode(original))
        check("save round trip", saved == original)
        print("SELFTEST DONE failures=\(failures)")
        fflush(stdout)
        exit(0) // מצב בדיקה בלבד
    }

    private static func placeholderPhoto() -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 300, height: 300)).jpegData(withCompressionQuality: 0.9) { context in
            UIColor.systemTeal.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 300, height: 300))
            UIColor.white.setFill()
            UIBezierPath(ovalIn: CGRect(x: 90, y: 60, width: 120, height: 120)).fill()
            UIBezierPath(ovalIn: CGRect(x: 40, y: 190, width: 220, height: 200)).fill()
        }
    }
}
#endif
