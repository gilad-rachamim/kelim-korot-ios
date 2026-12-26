import Foundation

struct Job: Codable, Identifiable, Equatable {
    var id = UUID()
    var role = "", company = "", from = "", to = "", details = ""
    var isEmpty: Bool { [role, company, from, to, details].allSatisfy { $0.trimmed.isEmpty } }
}

struct Study: Codable, Identifiable, Equatable {
    var id = UUID()
    var degree = "", school = "", from = "", to = "", details = ""
    var isEmpty: Bool { [degree, school, from, to, details].allSatisfy { $0.trimmed.isEmpty } }
}

struct Language: Codable, Identifiable, Equatable {
    var id = UUID()
    var name = "", level = ""
}

enum ServiceKind: String, Codable, CaseIterable {
    case none, army, national
    var title: String {
        switch self {
        case .none: return "ללא"
        case .army: return "שירות צבאי"
        case .national: return "שירות לאומי"
        }
    }
}

struct Service: Codable, Equatable {
    var kind = ServiceKind.none
    var role = "", unit = "", from = "", to = "", details = ""
}

enum TemplateKind: Int, Codable, CaseIterable, Identifiable {
    case classic, side, columns
    var id: Int { rawValue }
    var title: String {
        switch self {
        case .classic: return "קלאסי"
        case .side: return "פס צד"
        case .columns: return "תאריכים בצד"
        }
    }
}

struct CV: Codable, Equatable {
    var name = "", headline = "", phone = "", email = "", city = "", link = "", summary = ""
    var jobs: [Job] = []
    var studies: [Study] = []
    var skills = ""
    var languages: [Language] = []
    var service = Service()
    var photo: Data?
    var template = TemplateKind.classic

    var skillList: [String] {
        skills.components(separatedBy: CharacterSet(charactersIn: ",\n")).map(\.trimmed).filter { !$0.isEmpty }
    }
    var isBlank: Bool {
        var copy = self
        copy.template = .classic
        return copy == CV()
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
