import SwiftUI

/// 分类占比条。
struct CategoryBarView: View {
    let counts: [FlagCategory: Int]
    let total: Int
    let selected: FlagCategory?
    var onPick: (FlagCategory) -> Void

    private var entries: [(FlagCategory, Int)] {
        FlagCategory.allCases.compactMap { c in
            let n = counts[c] ?? 0
            return n > 0 ? (c, n) : nil
        }.sorted { $0.1 > $1.1 }
    }

    var body: some View {
        if total > 0 && !entries.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                GeometryReader { geo in
                    HStack(spacing: 2) {
                        ForEach(entries, id: \.0) { cat, n in
                            let w = max(4, geo.size.width * CGFloat(n) / CGFloat(total))
                            RoundedRectangle(cornerRadius: 3)
                                .fill(FFTheme.categoryColor(cat))
                                .frame(width: w, height: 8)
                        }
                    }
                }
                .frame(height: 8)

                FlexibleChips(entries: entries, selected: selected, onPick: onPick)
            }
        }
    }
}

/// 简单流式芯片（避免复杂 Layout）。
private struct FlexibleChips: View {
    let entries: [(FlagCategory, Int)]
    let selected: FlagCategory?
    var onPick: (FlagCategory) -> Void

    var body: some View {
        WrappingHStack(spacing: 8) {
            ForEach(entries, id: \.0) { cat, n in
                Button { onPick(cat) } label: {
                    HStack(spacing: 4) {
                        Circle().fill(FFTheme.categoryColor(cat)).frame(width: 7, height: 7)
                        Text("\(L10n.t(cat.l10nKey)) \(n)")
                            .font(.system(size: 11, weight: selected == cat ? .bold : .regular))
                            .foregroundColor(selected == cat ? FFTheme.text : FFTheme.subText)
                    }
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(selected == cat ? FFTheme.lineStrong : FFTheme.line)
                    .cornerRadius(8)
                }
            }
        }
    }
}

/// 简易换行 HStack。
struct WrappingHStack<Content: View>: View {
    var spacing: CGFloat = 8
    @ViewBuilder var content: () -> Content

    var body: some View {
        // iOS 16+ 可用 Layout；这里用 LazyVGrid 兜底多列
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: spacing)], alignment: .leading, spacing: spacing) {
            content()
        }
    }
}
