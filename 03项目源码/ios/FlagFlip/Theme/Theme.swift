import SwiftUI

/// 设计令牌。
enum FFTheme {
    static let primary = Color(red: 1.0, green: 0.353, blue: 0.235)       // #FF5A3C
    static let success = Color(red: 0.235, green: 0.722, blue: 0.471)     // #3CB878
    static let fail = Color(red: 0.898, green: 0.282, blue: 0.302)        // #E5484D
    static let pending = Color(red: 0.541, green: 0.580, blue: 0.651)     // #8A94A6
    static let accent = Color(red: 0.961, green: 0.722, blue: 0.255)      // #F5B841
    static let bg = Color.white
    static let surface = Color(red: 0.965, green: 0.969, blue: 0.976)     // #F6F7F9
    static let text = Color(red: 0.106, green: 0.122, blue: 0.153)        // #1B1F27
    static let subText = Color(red: 0.420, green: 0.447, blue: 0.502)     // #6B7280
    static let faint = Color(red: 0.604, green: 0.639, blue: 0.686)       // #9AA3AF
    static let line = Color(red: 0.925, green: 0.933, blue: 0.949)        // #ECEEF2
    static let lineStrong = Color(red: 0.886, green: 0.898, blue: 0.918)  // #E2E5EA
    static let radiusCard: CGFloat = 16
    static let radiusField: CGFloat = 10

    static func categoryColor(_ c: FlagCategory) -> Color {
        switch c {
        case .fitness: return fail
        case .study: return Color(red: 0.231, green: 0.510, blue: 0.965)
        case .work: return Color(red: 0.545, green: 0.361, blue: 0.965)
        case .finance: return success
        case .life: return accent
        case .other: return pending
        }
    }
}

extension View {
    /// 白底描边卡片。
    func ffCard(padding: CGFloat = 14, radius: CGFloat = FFTheme.radiusCard, stroke: Color = FFTheme.line) -> some View {
        self
            .padding(padding)
            .background(Color.white)
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(stroke, lineWidth: 1))
            .cornerRadius(radius)
    }

    /// 主 CTA 按钮底
    func ffPrimaryButton(enabled: Bool = true, color: Color = FFTheme.primary) -> some View {
        self
            .font(.system(size: 15, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(enabled ? color : FFTheme.subText.opacity(0.4))
            .cornerRadius(FFTheme.radiusField)
    }

    /// 居中弹层：白底、圆角、描边，和首页卡片同一套。
    func ffPopupCard() -> some View {
        self
            .padding(.top, 4)
            .background(alignment: .top) {
                Rectangle().fill(FFTheme.primary).frame(maxWidth: .infinity).frame(height: 4)
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(FFTheme.lineStrong, lineWidth: 1)
            )
    }

    /// Sheet 内容区：浅灰底 + 安全区
    func ffSheetCanvas() -> some View {
        self
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(FFTheme.surface.ignoresSafeArea())
            .environment(\.colorScheme, .light)
    }

    /// iOS 16+ 半高 sheet；iOS 15 退化为全高
    @ViewBuilder
    func ffSheetDetentsMediumLarge() -> some View {
        if #available(iOS 16.0, *) {
            self.presentationDetents([.medium, .large])
        } else {
            self
        }
    }
}
