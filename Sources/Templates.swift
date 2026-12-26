import UIKit

/// בונה את העמודים. placeholders=true בתצוגה החיה בלבד, לא ב-PDF
func makeDocument(_ cv: CV, placeholders: Bool = false) -> Document {
    switch cv.template {
    case .classic: return classic(cv, placeholders)
    case .side: return side(cv, placeholders)
    case .columns: return columns(cv, placeholders)
    }
}

private func photo(_ cv: CV) -> UIImage? { cv.photo.flatMap(UIImage.init(data:)) }

private func dates(_ from: String, _ to: String) -> String {
    [from.trimmed, to.trimmed].filter { !$0.isEmpty }.map(isolate).joined(separator: " – ")
}

private func contacts(_ cv: CV) -> [(String, String)] {
    var list: [(String, String)] = []
    if !cv.phone.trimmed.isEmpty { list.append((ltr(cv.phone.trimmed), "details.phone")) }
    if !cv.email.trimmed.isEmpty { list.append((ltr(cv.email.trimmed), "details.email")) }
    if !cv.city.trimmed.isEmpty { list.append((isolate(cv.city.trimmed), "details.city")) }
    if !cv.link.trimmed.isEmpty { list.append((ltr(cv.link.trimmed), "details.link")) }
    return list
}

private struct Entry {
    var title: String
    var dates: String
    var details: String
    var headTags: Set<String>
    var dateTags: Set<String>
    var detailTag: String
}

private func jobEntries(_ cv: CV) -> [Entry] {
    cv.jobs.filter { !$0.isEmpty }.map { j in
        let p = "job.\(j.id)."
        return Entry(title: [j.role, j.company].map(\.trimmed).filter { !$0.isEmpty }.map(isolate).joined(separator: " | "),
                     dates: dates(j.from, j.to), details: j.details,
                     headTags: [p + "role", p + "company"], dateTags: [p + "from", p + "to"], detailTag: p + "details")
    }
}

private func studyEntries(_ cv: CV) -> [Entry] {
    cv.studies.filter { !$0.isEmpty }.map { s in
        let p = "study.\(s.id)."
        return Entry(title: [s.degree, s.school].map(\.trimmed).filter { !$0.isEmpty }.map(isolate).joined(separator: " | "),
                     dates: dates(s.from, s.to), details: s.details,
                     headTags: [p + "degree", p + "school"], dateTags: [p + "from", p + "to"], detailTag: p + "details")
    }
}

private func serviceEntries(_ cv: CV) -> [Entry] {
    let s = cv.service
    guard s.kind != .none else { return [] }
    let title = [s.role, s.unit].map(\.trimmed).filter { !$0.isEmpty }.map(isolate).joined(separator: " | ")
    if title.isEmpty && s.details.trimmed.isEmpty && dates(s.from, s.to).isEmpty { return [] }
    return [Entry(title: title, dates: dates(s.from, s.to), details: s.details,
                  headTags: ["service.role", "service.unit"], dateTags: ["service.from", "service.to"], detailTag: "service.details")]
}

private func bullets(_ text: String, tag: String, flow: Flow, inset: CGFloat = 0) {
    for line in text.components(separatedBy: "\n").map(\.trimmed) where !line.isEmpty {
        flow.text(styled(line, size: 10.5), tags: [tag], inset: inset + 11, bullet: true, after: 1.5)
    }
}

/// כישור של כמה מילים לא נשבר באמצע
private func unbroken(_ s: String) -> String { isolate(s.replacingOccurrences(of: " ", with: "\u{00A0}")) }

private func languageLine(_ l: Language) -> String {
    [l.name, l.level].map(\.trimmed).filter { !$0.isEmpty }.map(isolate).joined(separator: " – ")
}

private func heading(_ title: String, _ flow: Flow, ruled: Bool = true) {
    flow.space(10)
    flow.keep(64)
    flow.text(styled(title, size: 13, weight: .bold, color: burgundy), after: 2)
    if ruled { flow.rule(color: burgundy.withAlphaComponent(0.35), after: 5) }
}

private func summary(_ cv: CV, _ flow: Flow, ruled: Bool = true) {
    guard !cv.summary.trimmed.isEmpty else { return }
    heading("תקציר", flow, ruled: ruled)
    for line in cv.summary.components(separatedBy: "\n").map(\.trimmed) where !line.isEmpty {
        flow.text(styled(line, size: 10.5), tags: ["details.summary"])
    }
}

private func stackedSections(_ cv: CV, _ flow: Flow) {
    for (title, list) in [("ניסיון תעסוקתי", jobEntries(cv)), ("השכלה", studyEntries(cv)), (cv.service.kind.title, serviceEntries(cv))] where !list.isEmpty {
        heading(title, flow)
        for e in list {
            flow.space(7)
            flow.keep(48)
            flow.text(styled(e.title, size: 11.5, weight: .semibold), tags: e.headTags, after: 1)
            flow.text(styled(e.dates, size: 9.5, color: faded), tags: e.dateTags, after: 2)
            bullets(e.details, tag: e.detailTag, flow: flow)
        }
    }
}

private func classic(_ cv: CV, _ placeholders: Bool) -> Document {
    let flow = Flow(x: 46, width: pageSize.width - 92)
    let image = photo(cv)
    var alignment = NSTextAlignment.center
    let full = flow.width
    if let image {
        flow.add(.image(image), CGRect(x: flow.x, y: flow.y, width: 84, height: 84), ["photo"])
        flow.x += 100
        flow.width -= 100
        alignment = .right
    }
    let name = cv.name.trimmed.isEmpty && placeholders ? "השם המלא" : cv.name.trimmed
    flow.text(styled(name, size: 26, weight: .bold, color: cv.name.trimmed.isEmpty ? .lightGray : ink, alignment: alignment), tags: ["details.name"], after: 1)
    flow.text(styled(cv.headline.trimmed, size: 13, color: burgundy, alignment: alignment), tags: ["details.headline"], after: 3)
    let line = contacts(cv)
    flow.text(styled(line.map(\.0).joined(separator: "  •  "), size: 9.5, color: faded, alignment: alignment), tags: Set(line.map(\.1)))
    if image != nil {
        flow.x -= 100
        flow.width = full
        flow.y = max(flow.y, 40 + 88)
    }
    flow.y += 6
    flow.rule(color: burgundy, thickness: 2, after: 2)
    summary(cv, flow)
    stackedSections(cv, flow)
    if !cv.skillList.isEmpty {
        heading("כישורים", flow)
        flow.text(styled(cv.skillList.map(unbroken).joined(separator: "  •  "), size: 10.5), tags: ["skills"])
    }
    let languages = cv.languages.map(languageLine).filter { !$0.isEmpty }
    if !languages.isEmpty {
        heading("שפות", flow)
        flow.text(styled(languages.joined(separator: "  •  "), size: 10.5),
                  tags: Set(cv.languages.flatMap { ["lang.\($0.id).name", "lang.\($0.id).level"] }))
    }
    return Document(pages: flow.pages)
}

private func side(_ cv: CV, _ placeholders: Bool) -> Document {
    let band: CGFloat = 184
    let aside = Flow(x: pageSize.width - band + 16, width: band - 32)
    if let image = photo(cv) {
        aside.add(.image(image), CGRect(x: aside.x + (aside.width - 100) / 2, y: aside.y, width: 100, height: 100), ["photo"])
        aside.y += 112
    }
    let details = contacts(cv)
    if !details.isEmpty {
        heading("פרטים", aside)
        for (value, tag) in details {
            let small = value.count > 24
            aside.text(styled(value, size: small ? 8.5 : 9.5), tags: [tag], after: 3)
        }
    }
    if !cv.skillList.isEmpty {
        heading("כישורים", aside)
        for skill in cv.skillList { aside.text(styled(skill, size: 10), tags: ["skills"], inset: 11, bullet: true) }
    }
    if cv.languages.contains(where: { !languageLine($0).isEmpty }) {
        heading("שפות", aside)
        for l in cv.languages where !languageLine(l).isEmpty {
            aside.text(styled(languageLine(l), size: 10), tags: ["lang.\(l.id).name", "lang.\(l.id).level"])
        }
    }

    let main = Flow(x: 36, width: pageSize.width - band - 58)
    let name = cv.name.trimmed.isEmpty && placeholders ? "השם המלא" : cv.name.trimmed
    main.text(styled(name, size: 28, weight: .heavy, color: cv.name.trimmed.isEmpty ? .lightGray : burgundy), tags: ["details.name"], after: 1)
    main.text(styled(cv.headline.trimmed, size: 13, color: faded), tags: ["details.headline"], after: 4)
    summary(cv, main)
    stackedSections(cv, main)

    let count = max(main.pages.count, aside.pages.count)
    var pages: [[Op]] = []
    for i in 0..<count {
        var ops = [Op(kind: .fill(UIColor(red: 0.965, green: 0.93, blue: 0.92, alpha: 1)),
                      rect: CGRect(x: pageSize.width - band, y: 0, width: band, height: pageSize.height))]
        if i < aside.pages.count { ops += aside.pages[i] }
        if i < main.pages.count { ops += main.pages[i] }
        pages.append(ops)
    }
    return Document(pages: pages)
}

private func columns(_ cv: CV, _ placeholders: Bool) -> Document {
    let column: CGFloat = 104
    let flow = Flow(x: 40, width: pageSize.width - 80)
    // כותרת על רקע בורדו
    let header = Flow(x: 40, width: pageSize.width - 80, y: 26)
    let image = photo(cv)
    if image != nil {
        header.x += 92
        header.width -= 92
    }
    let name = cv.name.trimmed.isEmpty && placeholders ? "השם המלא" : cv.name.trimmed
    header.text(styled(name, size: 27, weight: .bold, color: .white), tags: ["details.name"], after: 1)
    header.text(styled(cv.headline.trimmed, size: 13, color: UIColor(white: 1, alpha: 0.9)), tags: ["details.headline"], after: 4)
    let line = contacts(cv)
    header.text(styled(line.map(\.0).joined(separator: "   "), size: 9.5, color: .white), tags: Set(line.map(\.1)))
    let bandHeight = max(header.y + 18, image == nil ? 96 : 116)
    flow.add(.fill(burgundy), CGRect(x: 0, y: 0, width: pageSize.width, height: bandHeight))
    flow.pages[0] += header.pages[0]
    if let image { flow.add(.image(image), CGRect(x: 40, y: (bandHeight - 80) / 2, width: 80, height: 80), ["photo"]) }
    flow.y = bandHeight + 8

    func row(_ label: String, tags: Set<String>, _ content: () -> Void) {
        flow.keep(48)
        flow.add(.text(styled(label, size: 9.5, weight: .medium, color: burgundy)),
                 CGRect(x: flow.x + flow.width - column + 12, y: flow.y + 1, width: column - 12, height: 30), tags)
        let start = (flow.page, flow.y)
        content()
        if flow.page == start.0 { flow.y = max(flow.y, start.1 + 30) }
    }
    func text(_ s: NSAttributedString, _ tags: Set<String>) { flow.text(s, tags: tags, inset: column) }

    if !cv.summary.trimmed.isEmpty {
        heading("תקציר", flow)
        for part in cv.summary.components(separatedBy: "\n").map(\.trimmed) where !part.isEmpty {
            text(styled(part, size: 10.5), ["details.summary"])
        }
    }
    for (title, list) in [("ניסיון תעסוקתי", jobEntries(cv)), ("השכלה", studyEntries(cv)), (cv.service.kind.title, serviceEntries(cv))] where !list.isEmpty {
        heading(title, flow)
        for e in list {
            flow.space(7)
            row(e.dates, tags: e.dateTags) {
                flow.text(styled(e.title, size: 11.5, weight: .semibold), tags: e.headTags, inset: column, after: 2)
                bullets(e.details, tag: e.detailTag, flow: flow, inset: column)
            }
        }
    }
    if !cv.skillList.isEmpty {
        heading("כישורים", flow)
        text(styled(cv.skillList.map(unbroken).joined(separator: "  •  "), size: 10.5), ["skills"])
    }
    if cv.languages.contains(where: { !languageLine($0).isEmpty }) {
        heading("שפות", flow)
        for l in cv.languages where !languageLine(l).isEmpty {
            text(styled(languageLine(l), size: 10.5), ["lang.\(l.id).name", "lang.\(l.id).level"])
        }
    }
    return Document(pages: flow.pages)
}
