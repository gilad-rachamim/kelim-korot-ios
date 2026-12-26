import SwiftUI

enum Step: Int, CaseIterable {
    case details, experience, education, skills, languages, service, photo, finish
    var title: String {
        switch self {
        case .details: return "פרטים"
        case .experience: return "ניסיון"
        case .education: return "השכלה"
        case .skills: return "כישורים"
        case .languages: return "שפות"
        case .service: return "שירות"
        case .photo: return "תמונה"
        case .finish: return "סיום"
        }
    }
}

struct WizardView: View {
    @EnvironmentObject var store: Store
    @AppStorage("seenGuide") private var seenGuide = false
    @State private var step = Step(rawValue: launchValue("-step") ?? 0) ?? .details
    @State private var showGuide = false
    @State private var showPages = false
    @State private var confirmSample = false
    @State private var confirmClear = false
    @FocusState private var focus: String?
    @Environment(\.verticalSizeClass) private var heightClass

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                // בטלפון לרוחב אין גובה: הדף החי עובר לצד, והשדות מקבלים את כל הגובה
                let side = heightClass == .compact
                let layout = side ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
                layout {
                    LivePage(cv: store.cv, focus: focus ?? (ProcessInfo.processInfo.arguments.contains("-zoom") ? "details.email" : nil))
                        .frame(width: side ? geo.size.width * 0.38 : nil,
                               height: side ? nil : focus == nil ? geo.size.height * 0.4 : min(190, geo.size.height * 0.45))
                        .background(Color(.systemGray5))
                        .contentShape(Rectangle())
                        .onTapGesture { showPages = true }
                    VStack(spacing: 0) {
                        if !(side && focus != nil) { stepBar }
                        ScrollView {
                            VStack(alignment: .leading, spacing: 12) {
                                StepContent(step: step, focus: $focus)
                            }
                            .padding(16)
                        }
                        .scrollDismissesKeyboard(.interactively)
                        if focus == nil { bottomBar }
                    }
                }
            }
            .background(Color("Paper"))
            .navigationTitle("קורות חיים")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showGuide = true } label: { Image(systemName: "questionmark.circle") }
                        .accessibilityLabel("הדרכה")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("מילוי בדוגמה", systemImage: "wand.and.stars") {
                            if store.cv.isBlank { store.cv = .sample } else { confirmSample = true }
                        }
                        Button("מחיקת כל הפרטים", systemImage: "trash", role: .destructive) { confirmClear = true }
                        Text(credit)
                    } label: { Image(systemName: "ellipsis.circle") }
                        .accessibilityLabel("אפשרויות")
                }
                ToolbarItemGroup(placement: .keyboard) {
                    // הסרגל התחתון מוסתר בזמן הקלדה, ולכן ההמשך זמין כאן
                    if step != .finish {
                        Button("לשלב הבא") { go(Step(rawValue: step.rawValue + 1)!) }
                    }
                    Spacer()
                    Button("סגירת המקלדת") { focus = nil }
                }
            }
            .alert("להחליף את מה שכתבתם בדוגמה?", isPresented: $confirmSample) {
                Button("להחליף", role: .destructive) { store.cv = .sample }
                Button("ביטול", role: .cancel) {}
            }
            .alert("למחוק את כל הפרטים מהמכשיר?", isPresented: $confirmClear) {
                Button("מחיקה", role: .destructive) {
                    store.cv = CV()
                    step = .details
                }
                Button("ביטול", role: .cancel) {}
            }
            .sheet(isPresented: $showPages) { PagesView(cv: store.cv) }
            .fullScreenCover(isPresented: $showGuide, onDismiss: { seenGuide = true }) { GuideView() }
            .onAppear {
                let args = ProcessInfo.processInfo.arguments
                if let t = launchValue("-template"), let kind = TemplateKind(rawValue: t) { store.cv.template = kind }
                if args.contains("-guide") || (!seenGuide && !args.contains("-demo")) { showGuide = true }
                if args.contains("-pages") { showPages = true }
            }
        }
    }

    private var stepBar: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Step.allCases, id: \.self) { s in
                        Button { go(s) } label: {
                            Text("\(s.rawValue + 1). \(s.title)")
                                .font(.subheadline.weight(s == step ? .bold : .regular))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(s == step ? Color("AccentColor") : Color.white, in: Capsule())
                                .foregroundStyle(s == step ? Color.white : Color.primary)
                        }
                        .id(s)
                        .accessibilityAddTraits(s == step ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            .onChange(of: step) { _, new in withAnimation { proxy.scrollTo(new, anchor: .center) } }
            .onAppear { proxy.scrollTo(step, anchor: .center) }
        }
    }

    private var bottomBar: some View {
        HStack {
            if step != .details {
                Button { go(Step(rawValue: step.rawValue - 1)!) } label: {
                    Label("הקודם", systemImage: "chevron.backward")
                }
                .buttonStyle(.bordered)
            }
            Spacer()
            if step != .finish {
                Button { go(Step(rawValue: step.rawValue + 1)!) } label: {
                    Text(step == .photo ? "לסיום ול-PDF" : "הבא").frame(minWidth: 110).foregroundStyle(.white)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .controlSize(.large)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private func go(_ new: Step) {
        focus = nil
        step = new
    }
}
