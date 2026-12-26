import SwiftUI

/// הדף החי: מתקרב לשורה שכותבים עכשיו
struct LivePage: View {
    let cv: CV
    let focus: String?

    @State private var document = Document(pages: [[]])
    @State private var images: [UIImage] = []

    private var target: (page: Int, rect: CGRect)? {
        guard let focus else { return nil }
        for (i, ops) in document.pages.enumerated() {
            let rects = ops.filter { $0.tags.contains(focus) }.map(\.rect)
            if let first = rects.first { return (i, rects.dropFirst().reduce(first) { $0.union($1) }) }
        }
        return nil
    }

    var body: some View {
        GeometryReader { geo in
            let spot = target
            let page = min(spot?.page ?? 0, max(images.count - 1, 0))
            let frame = placement(spot?.rect, in: geo.size)
            ZStack(alignment: .topLeading) {
                if images.indices.contains(page) {
                    Image(uiImage: images[page])
                        .resizable()
                        .frame(width: frame.width, height: frame.height)
                        .overlay(alignment: .topLeading) {
                            if let rect = spot?.rect {
                                let k = frame.width / pageSize.width
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color("AccentColor").opacity(0.13))
                                    .frame(width: (rect.width + 8) * k, height: (rect.height + 4) * k)
                                    .offset(x: (rect.minX - 4) * k, y: (rect.minY - 2) * k)
                            }
                        }
                        .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
                        .offset(x: frame.minX, y: frame.minY)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            .clipped()
            .animation(.easeInOut(duration: 0.35), value: frame)
            .overlay(alignment: .bottomLeading) {
                Label(images.count > 1 ? "\(page + 1) מתוך \(images.count)" : "הגדלה", systemImage: "arrow.up.left.and.arrow.down.right")
                    .font(.caption2)
                    .padding(6)
                    .background(.thinMaterial, in: Capsule())
                    .padding(6)
            }
        }
        // החישוב נעשה בקואורדינטות של הדף, משמאל
        .environment(\.layoutDirection, .leftToRight)
        .task(id: cv) {
            try? await Task.sleep(for: .milliseconds(images.isEmpty ? 0 : 150))
            if Task.isCancelled { return }
            document = makeDocument(cv, placeholders: true)
            images = document.pages.indices.map { document.image(page: $0) }
        }
        .accessibilityElement()
        .accessibilityLabel("תצוגה מקדימה של קורות החיים. הקשה להגדלה")
        .accessibilityAddTraits(.isButton)
    }

    private func placement(_ rect: CGRect?, in size: CGSize) -> CGRect {
        guard let rect else {
            let k = min((size.height - 16) / pageSize.height, (size.width - 16) / pageSize.width)
            let w = pageSize.width * k, h = pageSize.height * k
            return CGRect(x: (size.width - w) / 2, y: (size.height - h) / 2, width: w, height: h)
        }
        let k = size.width / pageSize.width * 1.6
        let w = pageSize.width * k, h = pageSize.height * k
        // נצמדים לקצה הימני של השורה, שם מתחילים לקרוא
        let x = min(0, max(size.width - w, size.width - (rect.maxX + 24) * k))
        let y = min(8, max(size.height - h - 8, size.height / 2 - rect.midY * k))
        return CGRect(x: x, y: y, width: w, height: h)
    }
}

/// כל העמודים, בגלילה
struct PagesView: View {
    let cv: CV
    @Environment(\.dismiss) private var dismiss
    @State private var images: [UIImage] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    ForEach(images.indices, id: \.self) { i in
                        Image(uiImage: images[i])
                            .resizable()
                            .scaledToFit()
                            .shadow(radius: 4)
                            .accessibilityLabel("עמוד \(i + 1)")
                    }
                }
                .padding(12)
            }
            .background(Color(.systemGray5))
            .navigationTitle(images.count > 1 ? "\(images.count) עמודים" : "עמוד אחד")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("סגור") { dismiss() } } }
        }
        .onAppear {
            let document = makeDocument(cv)
            images = document.pages.indices.map { document.image(page: $0) }
        }
    }
}
