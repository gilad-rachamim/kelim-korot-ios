import SwiftUI
import PhotosUI

/// שדה עם כותרת. לכל שדה מזהה משלו, שגם מכוון את הדף החי
struct Field: View {
    let label: String
    let hint: String
    @Binding var text: String
    let id: String
    var focus: FocusState<String?>.Binding
    var keyboard: UIKeyboardType = .default
    var multiline = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
            TextField(hint, text: $text, axis: multiline ? .vertical : .horizontal)
                .lineLimit(multiline ? 3...10 : 1...1)
                .keyboardType(keyboard)
                .textInputAutocapitalization(keyboard == .default ? .sentences : .never)
                .autocorrectionDisabled(keyboard != .default)
                .focused(focus, equals: id)
                .padding(10)
                .background(.white, in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(focus.wrappedValue == id ? Color("AccentColor") : Color(.systemGray4)))
                .accessibilityLabel(label)
        }
    }
}

private struct Card<Content: View>: View {
    let title: String
    var canMoveUp = false
    var up: () -> Void = {}
    let delete: () -> Void
    @ViewBuilder var content: Content
    @State private var confirm = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                if canMoveUp {
                    Button(action: up) { Image(systemName: "arrow.up").frame(width: 36, height: 36) }
                        .accessibilityLabel("להעלות למעלה")
                }
                Button { confirm = true } label: { Image(systemName: "trash").frame(width: 36, height: 36) }
                    .accessibilityLabel("מחיקה")
            }
            content
        }
        .padding(12)
        .background(Color.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 14))
        .alert("למחוק את \(title)?", isPresented: $confirm) {
            Button("מחיקה", role: .destructive, action: delete)
            Button("ביטול", role: .cancel) {}
        }
    }
}

private struct AddButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label(title, systemImage: "plus.circle.fill").frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
    }
}

struct StepContent: View {
    let step: Step
    var focus: FocusState<String?>.Binding
    @EnvironmentObject var store: Store

    var body: some View {
        switch step {
        case .details: details
        case .experience: experience
        case .education: education
        case .skills: skills
        case .languages: languages
        case .service: service
        case .photo: PhotoStep()
        case .finish: FinishStep()
        }
    }

    private func field(_ label: String, _ hint: String, _ text: Binding<String>, _ id: String,
                       keyboard: UIKeyboardType = .default, multiline: Bool = false) -> Field {
        Field(label: label, hint: hint, text: text, id: id, focus: focus, keyboard: keyboard, multiline: multiline)
    }

    @ViewBuilder private var details: some View {
        field("שם מלא", "ישראל ישראלי", $store.cv.name, "details.name")
        field("כותרת מקצועית", "למשל: מנהלת חשבונות", $store.cv.headline, "details.headline")
        field("טלפון", "050-000-0000", $store.cv.phone, "details.phone", keyboard: .phonePad)
        field("מייל", "name@example.com", $store.cv.email, "details.email", keyboard: .emailAddress)
        field("עיר", "ירושלים", $store.cv.city, "details.city")
        field("קישור (לא חובה)", "linkedin.com/in/...", $store.cv.link, "details.link", keyboard: .URL)
        field("תקציר", "2-3 משפטים: מה אתם יודעים לעשות ומה אתם מחפשים", $store.cv.summary, "details.summary", multiline: true)
    }

    @ViewBuilder private var experience: some View {
        Text("מתחילים מהעבודה האחרונה. בתיאור: כל שורה הופכת לנקודה.").font(.footnote).foregroundStyle(.secondary)
        ForEach($store.cv.jobs) { $job in
            let i = store.cv.jobs.firstIndex { $0.id == job.id } ?? 0
            let p = "job.\(job.id)."
            Card(title: "עבודה \(i + 1)", canMoveUp: i > 0,
                 up: { store.cv.jobs.swapAt(i, i - 1) },
                 delete: { let id = job.id; store.cv.jobs.removeAll { $0.id == id } }) {
                field("תפקיד", "מה עשיתם", $job.role, p + "role")
                field("מקום עבודה", "שם החברה או הארגון", $job.company, p + "company")
                HStack {
                    field("מ-", "2020", $job.from, p + "from", keyboard: .numbersAndPunctuation)
                    field("עד", "היום", $job.to, p + "to")
                }
                field("תיאור", "הישגים ואחריות, כל אחד בשורה", $job.details, p + "details", multiline: true)
            }
        }
        AddButton(title: "הוספת עבודה") { store.cv.jobs.append(Job()) }
    }

    @ViewBuilder private var education: some View {
        ForEach($store.cv.studies) { $study in
            let i = store.cv.studies.firstIndex { $0.id == study.id } ?? 0
            let p = "study.\(study.id)."
            Card(title: "לימודים \(i + 1)", canMoveUp: i > 0,
                 up: { store.cv.studies.swapAt(i, i - 1) },
                 delete: { let id = study.id; store.cv.studies.removeAll { $0.id == id } }) {
                field("תואר, תעודה או קורס", "B.A. בכלכלה", $study.degree, p + "degree")
                field("מוסד", "אוניברסיטה, מכללה, ישיבה, אולפנה", $study.school, p + "school")
                HStack {
                    field("מ-", "2017", $study.from, p + "from", keyboard: .numbersAndPunctuation)
                    field("עד", "2020", $study.to, p + "to")
                }
                field("הערות (לא חובה)", "ציונים, הצטיינות, פרויקט", $study.details, p + "details", multiline: true)
            }
        }
        AddButton(title: "הוספת לימודים") { store.cv.studies.append(Study()) }
    }

    @ViewBuilder private var skills: some View {
        field("כישורים", "Excel, שירות לקוחות, רישיון נהיגה", $store.cv.skills, "skills", multiline: true)
        Text("מפרידים בפסיק או בשורה חדשה.").font(.footnote).foregroundStyle(.secondary)
    }

    @ViewBuilder private var languages: some View {
        ForEach($store.cv.languages) { $language in
            let i = store.cv.languages.firstIndex { $0.id == language.id } ?? 0
            let p = "lang.\(language.id)."
            Card(title: "שפה \(i + 1)", delete: { let id = language.id; store.cv.languages.removeAll { $0.id == id } }) {
                field("שפה", "אנגלית", $language.name, p + "name")
                field("רמה", "שפת אם, גבוהה, בינונית...", $language.level, p + "level")
                HStack {
                    ForEach(["שפת אם", "גבוהה", "בינונית", "בסיסית"], id: \.self) { level in
                        Button(level) { language.level = level }
                            .buttonStyle(.bordered)
                            .font(.footnote)
                    }
                }
            }
        }
        AddButton(title: "הוספת שפה") { store.cv.languages.append(Language()) }
    }

    @ViewBuilder private var service: some View {
        Picker("סוג שירות", selection: $store.cv.service.kind) {
            ForEach(ServiceKind.allCases, id: \.self) { Text($0.title).tag($0) }
        }
        .pickerStyle(.segmented)
        if store.cv.service.kind != .none {
            field("תפקיד", "מה עשיתם בשירות", $store.cv.service.role, "service.role")
            field("יחידה או מקום", "חיל, בית ספר, עמותה", $store.cv.service.unit, "service.unit")
            HStack {
                field("מ-", "2015", $store.cv.service.from, "service.from", keyboard: .numbersAndPunctuation)
                field("עד", "2018", $store.cv.service.to, "service.to", keyboard: .numbersAndPunctuation)
            }
            field("פירוט (לא חובה)", "דרגה, קורסים, הישגים", $store.cv.service.details, "service.details", multiline: true)
        } else {
            Text("אם לא שירתם, או שלא רוצים לציין, משאירים \"ללא\".").font(.footnote).foregroundStyle(.secondary)
        }
    }
}

struct PhotoStep: View {
    @EnvironmentObject var store: Store
    @State private var item: PhotosPickerItem?
    @State private var failed = false

    var body: some View {
        Text("תמונה היא לא חובה. בוחרים מהאלבום, והיא נשמרת רק במכשיר.").font(.footnote).foregroundStyle(.secondary)
        if let data = store.cv.photo, let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 120, height: 120)
                .clipShape(Circle())
                .frame(maxWidth: .infinity)
                .accessibilityLabel("התמונה שנבחרה")
        }
        PhotosPicker(selection: $item, matching: .images) {
            Label(store.cv.photo == nil ? "בחירת תמונה" : "החלפת תמונה", systemImage: "photo").frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .onChange(of: item) { _, new in
            guard let new else { return }
            Task { @MainActor in
                if let data = try? await new.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    store.cv.photo = shrink(image)
                } else {
                    failed = true
                }
                item = nil
            }
        }
        .alert("לא הצלחנו לקרוא את התמונה", isPresented: $failed) { Button("אישור", role: .cancel) {} }
        if store.cv.photo != nil {
            Button("הסרת התמונה", role: .destructive) { store.cv.photo = nil }
                .frame(maxWidth: .infinity)
        }
    }

    private func shrink(_ image: UIImage) -> Data? {
        let k = min(1, 700 / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * k, height: image.size.height * k)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.85) { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
