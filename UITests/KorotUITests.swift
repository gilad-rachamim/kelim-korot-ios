import XCTest

final class KorotUITests: XCTestCase {
    private var app = XCUIApplication()
    private let preview = "תצוגה מקדימה של קורות החיים. הקשה להגדלה"

    override func setUp() { continueAfterFailure = true }
    override func tearDown() { XCUIDevice.shared.orientation = .portrait }

    private func launch(_ args: [String] = ["-seenGuide", "YES"], reset: Bool = true) {
        app.launchEnvironment = reset ? ["UITEST_RESET": "1"] : [:]
        app.launchArguments = args
        app.launch()
    }

    private func shot(_ name: String) {
        sleep(1)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func audit(_ name: String) {
        shot(name)
        do {
            try app.performAccessibilityAudit { issue in
                print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")")
                return true // מדווחים, לא מפילים
            }
        } catch { print("AUDIT \(name): failed to run \(error)") }
    }

    private func clean(_ s: String) -> String {
        String(String.UnicodeScalarView(s.unicodeScalars.filter { !(0x2066...0x2069).contains($0.value) && $0.value != 0x200E && $0.value != 0x200F }))
    }

    private var keyboardOpen: Bool { app.keyboards.firstMatch.exists }

    private func closeKeyboard() {
        let button = app.buttons["סגירת המקלדת"]
        if button.exists && button.isHittable { button.tap(); sleep(1) }
    }

    private func scroll(up: Bool = true) {
        let low = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.82))
        let high = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.64))
        (up ? low : high).press(forDuration: 0.05, thenDragTo: up ? high : low)
        sleep(1)
    }

    /// גולל עד שהאלמנט באמת לחיץ
    private func reach(_ element: XCUIElement, _ what: String) {
        _ = element.waitForExistence(timeout: 10)
        for _ in 0..<8 where !(element.exists && element.isHittable) { closeKeyboard(); scroll() }
        for _ in 0..<12 where !(element.exists && element.isHittable) { scroll(up: false) }
        XCTAssertTrue(element.exists && element.isHittable, "לא ניתן להגיע אל \(what)")
    }

    private func tap(_ label: String) {
        let button = app.buttons[label].firstMatch
        reach(button, label)
        button.tap()
    }

    private func field(_ label: String) -> XCUIElement {
        let single = app.textFields[label].firstMatch
        return single.waitForExistence(timeout: 3) ? single : app.textViews[label].firstMatch
    }

    private func type(_ label: String, _ text: String, check: Bool = true) {
        closeKeyboard()
        let target = field(label)
        reach(target, label)
        target.tap()
        // שדה שגלל אל מתחת לשורת השלבים מדווח כלחיץ, אבל ההקשה לא מגיעה אליו: גוללים חזרה ומקישים שוב
        for _ in 0..<2 where !app.keyboards.firstMatch.waitForExistence(timeout: 5) {
            scroll(up: false)
            target.tap()
        }
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10), "אין מקלדת בשדה \(label)")
        target.typeText(text)
        if check {
            // הערך מתעדכן אות אחרי אות, ולכן ממתינים לו
            for _ in 0..<10 where clean(target.value as? String ?? "") != text { sleep(1) }
            XCTAssertEqual(clean(target.value as? String ?? ""), text, "שדה \(label)")
        }
    }

    private func next() {
        closeKeyboard()
        let button = app.buttons["הבא"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10) && button.isHittable, "כפתור הבא לא לחיץ")
        button.tap()
    }

    private func openPages(_ name: String) {
        app.buttons[preview].firstMatch.tap()
        XCTAssertTrue(app.buttons["סגור"].waitForExistence(timeout: 10))
        shot(name)
        app.buttons["סגור"].tap()
        sleep(1)
    }

    func testFirstRunGuide() {
        launch([])
        audit("0-guide-1")
        tap("הבא"); shot("0-guide-2")
        tap("הבא"); audit("0-guide-3")
        tap("מתחילים מדף ריק")
        XCTAssertTrue(field("שם מלא").waitForExistence(timeout: 10))
        audit("1-empty")
        app.buttons["הדרכה"].tap()
        tap("דלג")
        XCTAssertTrue(field("שם מלא").waitForExistence(timeout: 10))
    }

    func testFullWizard() {
        launch()
        type("שם מלא", "דנה Cohen")
        shot("2-keyboard-name")
        // כשהמקלדת פתוחה צריך להיות אפשר להמשיך
        let forward = app.buttons["לשלב הבא"]
        XCTAssertTrue(keyboardOpen && forward.waitForExistence(timeout: 5) && forward.isHittable, "אין כפתור המשך כשהמקלדת פתוחה")
        type("כותרת מקצועית", "מנהלת QA ו-Automation")
        type("טלפון", "+972-52-123-4567")
        type("מייל", "dana.cohen@example.com")
        shot("2-keyboard-email")
        type("עיר", "תל אביב")
        type("קישור (לא חובה)", "linkedin.com/in/dana")
        type("תקציר", "8 שנים ב-QA עם Selenium ו-Jira (40% אוטומציה).")
        shot("2-keyboard-summary")
        closeKeyboard()
        audit("2-details")
        next()

        tap("הוספת עבודה")
        type("תפקיד", "ראש צוות QA")
        type("מקום עבודה", "Example Ltd.")
        type("מ-", "03/2020")
        type("עד", "היום")
        type("תיאור", "הובלתי 5 בודקים.\nReduced release time by 30%.")
        shot("3-job-keyboard")
        closeKeyboard()
        audit("3-job")
        tap("הוספת עבודה")
        shot("3-job-two")
        next()

        tap("הוספת לימודים")
        type("תואר, תעודה או קורס", "B.A. בניהול")
        type("מוסד", "Open University")
        type("מ-", "2012")
        type("עד", "2015")
        closeKeyboard()
        audit("4-education")
        next()

        type("כישורים", "Selenium, בדיקות עומס, SQL")
        shot("5-skills")
        next()

        tap("הוספת שפה")
        type("שפה", "English")
        closeKeyboard()
        audit("6-language")
        tap("גבוהה")
        XCTAssertEqual(clean(field("רמה").value as? String ?? ""), "גבוהה")
        next()

        audit("7-service-none")
        app.segmentedControls.buttons["שירות לאומי"].tap()
        type("תפקיד", "הדרכה")
        type("יחידה או מקום", "בית ספר")
        closeKeyboard()
        audit("7-service")
        next()

        audit("8-photo")
        tap("בחירת תמונה")
        sleep(5)
        shot("8-picker")
        let photo = app.scrollViews.images.firstMatch
        if photo.waitForExistence(timeout: 10) {
            // התמונות בבורר (תהליך נפרד) לא מדווחות כלחיצות, ולכן לוחצים לפי מיקום
            photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            let chosen = app.buttons["החלפת תמונה"].waitForExistence(timeout: 20)
            print("AUDIT photo chosen=\(chosen)")
        } else {
            print("AUDIT photo: picker has no reachable image")
            app.swipeDown(velocity: .fast)
        }
        shot("8-photo-after")
        // מיד אחרי סגירת בורר התמונות ההקשה הראשונה לפעמים הולכת לאיבוד
        tap("לסיום ול-PDF")
        if !app.buttons["שיתוף PDF"].waitForExistence(timeout: 10) { tap("לסיום ול-PDF") }

        XCTAssertTrue(app.buttons["שיתוף PDF"].waitForExistence(timeout: 20))
        audit("9-finish-classic")
        openPages("9-pages-classic")
        tap("פס צד"); shot("9-finish-side")
        openPages("9-pages-side")
        tap("תאריכים בצד"); shot("9-finish-columns")
        openPages("9-pages-columns")
        scroll()
        shot("9-finish-bottom")
    }

    func testSaveSurvivesRelaunch() {
        launch()
        type("שם מלא", "נועה Test")
        type("טלפון", "052-7654321")
        closeKeyboard()
        next()
        tap("הוספת עבודה")
        type("תפקיד", "מורה ל-English")
        // יציאה למסך הבית מיד אחרי ההקלדה, ואז סגירה מלאה
        XCUIDevice.shared.press(.home)
        sleep(2)
        app.terminate()
        launch(["-seenGuide", "YES"], reset: false)
        XCTAssertTrue(field("שם מלא").waitForExistence(timeout: 15))
        XCTAssertEqual(clean(field("שם מלא").value as? String ?? ""), "נועה Test")
        XCTAssertEqual(clean(field("טלפון").value as? String ?? ""), "052-7654321")
        next()
        XCTAssertEqual(clean(field("תפקיד").value as? String ?? ""), "מורה ל-English")
        shot("10-after-relaunch")
    }

    func testSampleDeleteAndClear() {
        launch()
        app.buttons["אפשרויות"].tap()
        app.buttons["מילוי בדוגמה"].tap()
        XCTAssertEqual(clean(field("שם מלא").value as? String ?? ""), "נועה לוי")
        shot("11-sample")
        next()
        tap("מחיקה")
        app.alerts.buttons["מחיקה"].tap()
        shot("11-after-delete-job")
        app.buttons["אפשרויות"].tap()
        app.buttons["מחיקת כל הפרטים"].tap()
        app.alerts.buttons["מחיקה"].tap()
        XCTAssertTrue(field("שם מלא").waitForExistence(timeout: 10))
        XCTAssertNotEqual(clean(field("שם מלא").value as? String ?? ""), "נועה לוי")
    }

    func testShare() {
        launch(["-demo", "-step", "7"])
        XCTAssertTrue(app.buttons["שיתוף PDF"].waitForExistence(timeout: 20))
        tap("שיתוף PDF")
        let sheet = app.otherElements["ActivityListView"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 30), "חלון השיתוף לא נפתח")
        sleep(3)
        shot("12-share")
        XCTAssertEqual(app.state, .runningForeground)
    }

    func testPrint() {
        launch(["-demo", "-step", "7"])
        XCTAssertTrue(app.buttons["הדפסה"].waitForExistence(timeout: 20))
        tap("הדפסה")
        sleep(8)
        shot("13-print")
        XCTAssertFalse(app.buttons["הדפסה"].isHittable, "חלון ההדפסה לא נפתח")
    }

    func testLandscape() {
        launch(["-demo"])
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(3)
        shot("14-landscape-details")
        print("AUDIT landscape window=\(app.windows.firstMatch.frame)")
        let name = field("שם מלא")
        if name.exists && name.isHittable {
            name.tap()
            shot("14-landscape-keyboard")
        } else {
            XCTFail("בסיבוב לרוחב אי אפשר להגיע לשדה השם")
        }
    }
}
