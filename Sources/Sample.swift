import Foundation

extension CV {
    /// דוגמה בדויה ומלאה
    static var sample: CV {
        var cv = CV()
        cv.name = "נועה לוי"
        cv.headline = "מפתחת Full Stack"
        cv.phone = "050-000-0000"
        cv.email = "noa.levi@example.com"
        cv.city = "ירושלים"
        cv.link = "github.com/noa-example"
        cv.summary = "מפתחת עם 5 שנות ניסיון בבניית מערכות Web. אוהבת לפשט תהליכים, ללמוד טכנולוגיות חדשות ולעבוד בצוות."
        cv.jobs = [
            Job(role: "מפתחת בכירה", company: "חברת הדגמה בע\"מ", from: "03/2022", to: "היום",
                details: "פיתוח שירותי API ב-Node.js ו-TypeScript עבור 40,000 משתמשים.\nקיצור זמן הטעינה ב-35% (מ-4.2 ל-2.7 שניות).\nהובלת צוות של 3 מפתחים."),
            Job(role: "מפתחת Frontend", company: "Example Labs", from: "2020", to: "2022",
                details: "בניית ממשקים ב-React כולל תמיכה מלאה בעברית (RTL).\nכתיבת בדיקות אוטומטיות, כיסוי של 80%.")
        ]
        cv.studies = [
            Study(degree: "B.Sc. במדעי המחשב", school: "מכללה לדוגמה", from: "2016", to: "2019", details: "ממוצע 89. פרויקט גמר בנושא נגישות.")
        ]
        cv.skills = "JavaScript, TypeScript, React, Node.js, SQL, Git, Docker, עבודת צוות"
        cv.languages = [Language(name: "עברית", level: "שפת אם"), Language(name: "אנגלית", level: "רמה גבוהה"), Language(name: "צרפתית", level: "בסיסית")]
        cv.service = Service(kind: .national, role: "הדרכה והוראה", unit: "מרכז למידה קהילתי", from: "2014", to: "2016", details: "ליווי 25 תלמידים במתמטיקה ובאנגלית.")
        return cv
    }

    /// גרסה ארוכה לבדיקת ריבוי עמודים
    static var longSample: CV {
        var cv = CV.sample
        for i in 1...8 {
            var job = cv.jobs[0]
            job.id = UUID()
            job.role = "תפקיד קודם \(i)"
            cv.jobs.append(job)
        }
        cv.summary = String(repeating: cv.summary + " ", count: 4)
        return cv
    }
}
