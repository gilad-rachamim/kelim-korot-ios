import XCTest
import PDFKit
@testable import Korot

private let marks = CharacterSet(charactersIn: "\u{200E}\u{200F}\u{2066}\u{2067}\u{2068}\u{2069}\u{202A}\u{202B}\u{202C}")

private func plain(_ s: String) -> String {
    String(String.UnicodeScalarView(s.unicodeScalars.filter { !marks.contains($0) }))
        .replacingOccurrences(of: "\u{00A0}", with: " ")
}

private let mixed: CV = {
    var cv = CV()
    cv.name = "דנה Cohen"
    cv.headline = "מנהלת QA ו-Automation"
    cv.phone = "+972-52-123-4567"
    cv.email = "dana.cohen@example.com"
    cv.city = "תל אביב"
    cv.link = "linkedin.com/in/dana-cohen"
    cv.summary = "8 שנים ב-QA. עבדתי עם Selenium, Jira ו-CI/CD (כ-40% אוטומציה)."
    cv.jobs = [Job(role: "ראש צוות QA", company: "Example Ltd.", from: "03/2020", to: "היום",
                   details: "הובלתי 5 בודקים.\nReduced release time by 30%.\nכתבתי 200+ בדיקות ב-Python 3.11.")]
    cv.studies = [Study(degree: "B.A. בניהול", school: "Open University", from: "2012", to: "2015", details: "ציון 92.")]
    cv.skills = "Selenium, בדיקות עומס, SQL, ניהול צוות"
    cv.languages = [Language(name: "עברית", level: "שפת אם"), Language(name: "English", level: "Fluent")]
    cv.service = Service(kind: .army, role: "מש\"קית ת\"ש", unit: "חיל האוויר", from: "2008", to: "2010", details: "קורס מפקדים.")
    return cv
}()

/// הרבה מאוד תוכן, מילים בלי רווחים ושורות ארוכות
private var huge: CV {
    var cv = mixed
    cv.name = String(repeating: "שם ארוך מאוד ", count: 6)
    cv.email = String(repeating: "verylongaddress", count: 6) + "@example.com"
    cv.link = "example.com/" + String(repeating: "abcdefgh", count: 20)
    cv.skills = (1...90).map { "כישור מספר \($0)" }.joined(separator: ", ")
    cv.languages = (1...20).map { Language(name: "שפה \($0)", level: "גבוהה") }
    cv.jobs = (1...12).map { Job(role: "תפקיד \($0)", company: "חברה \($0)", from: "ספטמבר 2019", to: "אוקטובר 2022", details: cv.summary + "\n" + cv.summary) }
    cv.summary = String(repeating: cv.summary + " ", count: 40)
    return cv
}

final class KorotTests: XCTestCase {
    func testStoreRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertFalse((info["CFBundleDisplayName"] as? String ?? "").isEmpty)
        // אפל דוחה העלאה בלי ארבעת הכיוונים
        XCTAssertEqual((info["UISupportedInterfaceOrientations"] as? [String])?.count, 4)
    }

    func testModel() throws {
        XCTAssertTrue(CV().isBlank)
        var cv = CV()
        cv.template = .side
        XCTAssertTrue(cv.isBlank)
        cv.name = "א"
        XCTAssertFalse(cv.isBlank)
        cv.skills = " Excel,  רישיון נהיגה \n\n,SQL ,"
        XCTAssertEqual(cv.skillList, ["Excel", "רישיון נהיגה", "SQL"])
        XCTAssertTrue(Job().isEmpty)
        XCTAssertFalse(Job(details: "x").isEmpty)
        let saved = try JSONDecoder().decode(CV.self, from: JSONEncoder().encode(mixed))
        XCTAssertEqual(saved, mixed)
    }

    func testDirection() {
        func direction(_ s: String) -> NSWritingDirection {
            (styled(s, size: 10).attribute(.paragraphStyle, at: 0, effectiveRange: nil) as! NSParagraphStyle).baseWritingDirection
        }
        XCTAssertEqual(direction("שלום World"), .rightToLeft)
        XCTAssertEqual(direction("Reduced release time by 30%."), .leftToRight)
        XCTAssertEqual(direction("2019 – 2022"), .rightToLeft)
    }

    func testStoreSavesAndLoads() {
        let store = Store()
        store.cv = mixed
        store.save()
        XCTAssertEqual(Store().cv, mixed)
        store.cv = CV()
        store.save()
        XCTAssertEqual(Store().cv, CV())
    }

    func testAllTemplatesKeepEverythingInsideThePage() {
        for template in TemplateKind.allCases {
            for (label, base) in [("blank", CV()), ("mixed", mixed), ("huge", huge)] {
                var cv = base
                cv.template = template
                let document = makeDocument(cv)
                for (i, page) in document.pages.enumerated() {
                    for op in page {
                        XCTAssertTrue(op.rect.minX >= -0.5 && op.rect.maxX <= pageSize.width + 0.5 && op.rect.minY >= -0.5 && op.rect.maxY <= pageSize.height + 1,
                                      "\(label) \(template) page \(i): \(op.rect)")
                    }
                }
                XCTAssertLessThan(document.pages.count, 25, "\(label) \(template)")
                print("PAGES \(label) \(template) = \(document.pages.count)")
                // כל תפקיד מופיע
                let drawn = document.pages.flatMap { $0 }.compactMap { op -> String? in
                    if case .text(let s) = op.kind { return plain(s.string) } else { return nil }
                }.joined(separator: "\n")
                for job in cv.jobs { XCTAssertTrue(drawn.contains(job.role), "\(label) \(template) lost \(job.role)") }
                if label == "huge" { XCTAssertTrue(drawn.contains("כישור מספר 90"), "\(template) lost skills") }
                if label != "blank" {
                    for i in 0..<min(document.pages.count, label == "mixed" ? 2 : 3) {
                        let a = XCTAttachment(image: document.image(page: i, scale: 1.5))
                        a.name = "pdf-\(label)-\(template.rawValue)-p\(i + 1)"
                        a.lifetime = .keepAlways
                        add(a)
                    }
                }
            }
        }
    }

    func testPDFFile() throws {
        var cv = mixed
        cv.name = "דנה / Cohen: \"QA\"?"
        let url = try XCTUnwrap(writePDF(cv))
        XCTAssertEqual(url.pathExtension, "pdf")
        XCTAssertFalse(url.lastPathComponent.contains(":"))
        let pdf = try XCTUnwrap(PDFDocument(url: url))
        XCTAssertGreaterThanOrEqual(pdf.pageCount, 1)
        let text = plain(pdf.string ?? "")
        print("PDFTEXT \(text.replacingOccurrences(of: "\n", with: " / "))")
        for part in ["dana.cohen@example.com", "+972-52-123-4567", "linkedin.com/in/dana-cohen", "Reduced release time by 30%", "Open University", "Selenium"] {
            XCTAssertTrue(text.contains(part), "missing \(part)")
        }
        XCTAssertNotNil(writePDF(CV()))
        var long = CV()
        long.name = String(repeating: "שם ארוך ", count: 60)
        XCTAssertNotNil(writePDF(long), "שם ארוך מאוד לא מפיק קובץ")
    }
}
