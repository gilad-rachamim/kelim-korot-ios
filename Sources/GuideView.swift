import SwiftUI

let credit = "מיזם הכלים של גילעד רחמים"

struct GuideView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0

    private let pages: [(String, String, String)] = [
        ("doc.text.magnifyingglass", "הדף נכתב מולכם", "ממלאים שלב אחרי שלב, ולמעלה רואים את קורות החיים מתמלאים. הדף מתקרב לשורה שאתם כותבים."),
        ("printer", "בסוף: PDF מוכן", "בוחרים אחת משלוש תבניות, משתפים או מדפיסים. עברית, אנגלית ומספרים מסתדרים נכון, גם בכמה עמודים."),
        ("lock.iphone", "נשאר רק אצלכם", "הפרטים נשמרים במכשיר בלבד. בחינם, בלי הגבלה, בלי הרשמה, בלי פרסומות.")
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button("דלג") { dismiss() }.padding()
            }
            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { i in
                    VStack(spacing: 22) {
                        Image(systemName: pages[i].0)
                            .font(.system(size: 68, weight: .light))
                            .foregroundStyle(Color("AccentColor"))
                        Text(pages[i].1).font(.title.bold())
                        Text(pages[i].2).font(.body).multilineTextAlignment(.center).padding(.horizontal, 32)
                    }
                    .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            VStack(spacing: 10) {
                if page < pages.count - 1 {
                    Button { withAnimation { page += 1 } } label: {
                        Text("הבא").frame(maxWidth: .infinity).foregroundStyle(.white)
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button { dismiss() } label: {
                        Text(store.cv.isBlank ? "מתחילים מדף ריק" : "חזרה לקורות החיים").frame(maxWidth: .infinity).foregroundStyle(.white)
                    }
                    .buttonStyle(.borderedProminent)
                    if store.cv.isBlank {
                        Button("להציץ קודם בדוגמה מלאה") {
                            store.cv = .sample
                            dismiss()
                        }
                    }
                }
                Text(credit).font(.footnote).foregroundStyle(.secondary)
            }
            .controlSize(.large)
            .padding()
        }
        .background(Color("Paper"))
    }
}
