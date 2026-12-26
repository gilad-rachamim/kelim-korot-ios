import UIKit
import CoreText

let pageSize = CGSize(width: 595, height: 842) // A4 בנקודות
let burgundy = UIColor(red: 0x7A / 255, green: 0x1F / 255, blue: 0x35 / 255, alpha: 1)
let ink = UIColor(white: 0.13, alpha: 1)
let faded = UIColor(white: 0.42, alpha: 1)

struct Op {
    enum Kind {
        case text(NSAttributedString)
        case fill(UIColor)
        case image(UIImage)
    }
    var kind: Kind
    var rect: CGRect
    var tags: Set<String> = []
}

struct Document {
    var pages: [[Op]]

    func draw(page: Int) {
        for op in pages[page] {
            switch op.kind {
            case .text(let s):
                s.draw(with: op.rect, options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
            case .fill(let color):
                color.setFill()
                UIRectFill(op.rect)
            case .image(let image):
                guard let context = UIGraphicsGetCurrentContext() else { continue }
                context.saveGState()
                UIBezierPath(ovalIn: op.rect).addClip()
                let scale = max(op.rect.width / image.size.width, op.rect.height / image.size.height)
                let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                image.draw(in: CGRect(x: op.rect.midX - size.width / 2, y: op.rect.midY - size.height / 2, width: size.width, height: size.height))
                context.restoreGState()
            }
        }
    }

    func pdf(title: String) -> Data {
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [kCGPDFContextTitle as String: title]
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: pageSize), format: format)
        return renderer.pdfData { context in
            for i in pages.indices {
                context.beginPage()
                draw(page: i)
            }
        }
    }

    func image(page: Int, scale: CGFloat = 2.5) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = true
        return UIGraphicsImageRenderer(size: pageSize, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: pageSize))
            draw(page: page)
        }
    }
}

func hasHebrewLetters(_ s: String) -> Bool {
    s.unicodeScalars.contains { (0x05D0...0x05EA).contains($0.value) }
}

/// טקסט עם כיוון נכון: שורה שיש בה עברית נכתבת מימין לשמאל, שורה לועזית משמאל לימין, ושתיהן מיושרות לימין.
func styled(_ text: String, size: CGFloat, weight: UIFont.Weight = .regular, color: UIColor = ink,
            alignment: NSTextAlignment = .right) -> NSAttributedString {
    let hasHebrew = hasHebrewLetters(text)
    // קיצור כמו B.Sc. נשאר שלם גם בתוך משפט עברי
    let text = hasHebrew ? text.replacingOccurrences(of: #"([A-Za-z]\.[A-Za-z]+\.)(?= )"#, with: "$1\u{200E}", options: .regularExpression) : text
    let hasLatin = text.unicodeScalars.contains { $0.properties.isAlphabetic && $0.value < 0x0250 }
    let style = NSMutableParagraphStyle()
    style.baseWritingDirection = (!hasHebrew && hasLatin) ? .leftToRight : .rightToLeft
    style.alignment = alignment
    style.lineSpacing = 1.5
    style.lineBreakMode = .byWordWrapping
    return NSAttributedString(string: text, attributes: [
        .font: UIFont.systemFont(ofSize: size, weight: weight),
        .foregroundColor: color,
        .paragraphStyle: style
    ])
}

/// מבודד ערך (טלפון, מייל, קישור) כדי שלא יתהפך בתוך שורה עברית
func isolate(_ s: String) -> String { "\(hasHebrewLetters(s) ? "\u{2067}" : "\u{2066}")\(s)\u{2069}" }
func ltr(_ s: String) -> String { "\u{2066}\(s)\u{2069}" }

func height(of s: NSAttributedString, width: CGFloat) -> CGFloat {
    ceil(s.boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude),
                        options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil).height)
}

/// טור אחד שזורם מעמוד לעמוד
final class Flow {
    var pages: [[Op]] = [[]]
    var page = 0
    var x: CGFloat
    var width: CGFloat
    var y: CGFloat
    let top: CGFloat = 40
    let bottom: CGFloat = pageSize.height - 40

    init(x: CGFloat, width: CGFloat, y: CGFloat = 40) {
        self.x = x
        self.width = width
        self.y = y
    }

    func newPage() {
        page += 1
        if page == pages.count { pages.append([]) }
        y = top
    }

    /// מוודא שיש מקום, כדי שכותרת לא תישאר לבדה בתחתית עמוד
    func keep(_ needed: CGFloat) {
        if y + needed > bottom && y > top { newPage() }
    }

    func space(_ h: CGFloat) {
        if y > top { y += h }
    }

    func add(_ kind: Op.Kind, _ rect: CGRect, _ tags: Set<String> = []) {
        pages[page].append(Op(kind: kind, rect: rect, tags: tags))
    }

    /// inset: מקום שנשמר מימין (לתבליט או לטור תאריכים)
    func text(_ s: NSAttributedString, tags: Set<String> = [], inset: CGFloat = 0, bullet: Bool = false, after: CGFloat = 2) {
        guard s.length > 0 else { return }
        let w = width - inset
        var rest = s
        var first = true
        while rest.length > 0 {
            let available = bottom - y
            var h = height(of: rest, width: w)
            var chunk = rest
            var taken = rest.length
            if h > available {
                let setter = CTFramesetterCreateWithAttributedString(rest)
                var fit = CFRange()
                _ = CTFramesetterSuggestFrameSizeWithConstraints(setter, CFRange(location: 0, length: 0), nil,
                                                                 CGSize(width: w, height: max(0, available - 4)), &fit)
                if fit.length <= 0 {
                    if y > top { newPage(); continue }
                } else {
                    taken = fit.length
                    chunk = rest.attributedSubstring(from: NSRange(location: 0, length: taken))
                    h = min(height(of: chunk, width: w), available)
                }
            }
            if bullet && first {
                add(.text(styled("•", size: 11, weight: .bold, color: burgundy)), CGRect(x: x + w, y: y, width: 9, height: 16), tags)
            }
            add(.text(chunk), CGRect(x: x, y: y, width: w, height: h), tags)
            y += h
            first = false
            rest = rest.attributedSubstring(from: NSRange(location: taken, length: rest.length - taken))
            if rest.length > 0 { newPage() }
        }
        y += after
    }

    func rule(color: UIColor, thickness: CGFloat = 1, after: CGFloat = 6) {
        add(.fill(color), CGRect(x: x, y: y, width: width, height: thickness))
        y += thickness + after
    }
}
