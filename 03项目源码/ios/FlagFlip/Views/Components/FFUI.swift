import SwiftUI
import UIKit

// MARK: - 字段 / 芯片 / 日期

struct FFFieldLabel: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .medium))
            .foregroundColor(FFTheme.text)
    }
}

struct FFOutlinedField: View {
    let placeholder: String
    @Binding var text: String
    var maxLen: Int = 40
    var accent: Color = FFTheme.primary

    var body: some View {
        TextField("", text: $text, prompt: Text(placeholder).foregroundColor(FFTheme.subText.opacity(0.55)))
            .font(.system(size: 14))
            .foregroundColor(FFTheme.text)
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: FFTheme.radiusField)
                    .stroke(text.isEmpty ? FFTheme.lineStrong : accent, lineWidth: 1.2)
            )
            .cornerRadius(FFTheme.radiusField)
            .onChange(of: text) { v in
                if v.count > maxLen { text = String(v.prefix(maxLen)) }
            }
    }
}

struct FFCategoryChip: View {
    let category: FlagCategory
    let selected: Bool
    var onTap: () -> Void

    var body: some View {
        let color = FFTheme.categoryColor(category)
        Button(action: onTap) {
            Text(L10n.t(category.l10nKey))
                .font(.system(size: 12, weight: selected ? .bold : .regular))
                .foregroundColor(selected ? .white : FFTheme.subText)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(selected ? color : Color.white)
                .overlay(Capsule().stroke(selected ? color : FFTheme.lineStrong, lineWidth: 1))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct FFPeriodChip: View {
    let label: String
    let selected: Bool
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(label)
                .font(.system(size: 12, weight: selected ? .bold : .regular))
                .foregroundColor(selected ? .white : FFTheme.subText)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(selected ? FFTheme.text : Color.white)
                .overlay(Capsule().stroke(selected ? FFTheme.text : FFTheme.lineStrong, lineWidth: 1))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// 到期日入口行（点开日历弹层）
struct FFDueDateRow: View {
    let due: Date
    var onTap: () -> Void

    private var today: Date { Calendar.current.startOfDay(for: Date()) }
    private var tomorrow: Date { Calendar.current.date(byAdding: .day, value: 1, to: today)! }

    var body: some View {
        let day = Calendar.current.startOfDay(for: due)
        let c = Calendar.current.dateComponents([.month, .day], from: due)
        HStack(spacing: 8) {
            FFFieldLabel(text: L10n.t("create_due"))
            Button(action: onTap) {
                HStack(spacing: 6) {
                    Text("📅").font(.system(size: 14))
                    Text(L10n.tf("date_md", c.month ?? 0, c.day ?? 0))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(FFTheme.text)
                    if day == today {
                        Text(L10n.t("create_today"))
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(FFTheme.primary)
                    } else if day == tomorrow {
                        Text(L10n.t("create_tomorrow"))
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(FFTheme.primary)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(FFTheme.lineStrong)
                .cornerRadius(8)
            }
            .buttonStyle(.plain)
            Spacer()
        }
    }
}

/// 图形日历弹层（白底圆角卡）。
struct FFDatePickerSheet: View {
    @Binding var date: Date
    let minDate: Date
    var onDone: () -> Void
    var onCancel: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(FFTheme.primary)
                .frame(height: 4)
                .frame(maxWidth: .infinity)

            Text(L10n.t("create_due"))
                .font(.system(size: 16, weight: .heavy))
                .foregroundColor(FFTheme.text)
                .padding(.bottom, 8)

            DatePicker(
                "",
                selection: $date,
                in: minDate...,
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .accentColor(FFTheme.primary)
            .labelsHidden()
            .padding(.horizontal, 8)
            .environment(\.colorScheme, .light)

            HStack(spacing: 12) {
                Button(action: onCancel) {
                    Text(L10n.t("action_cancel"))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(FFTheme.subText)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(FFTheme.line)
                        .cornerRadius(10)
                }
                Button(action: onDone) {
                    Text(L10n.t("action_ok"))
                        .ffPrimaryButton(enabled: true)
                }
            }
            .padding(16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.white.ignoresSafeArea())
        .environment(\.colorScheme, .light)
    }
}

/// 弹层顶部拖条 + 标题栏
struct FFSheetHeader: View {
    let title: String
    var subtitle: String? = nil
    var onClose: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 8) {
            Capsule()
                .fill(FFTheme.lineStrong)
                .frame(width: 36, height: 4)
                .padding(.top, 8)
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundColor(FFTheme.text)
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 12))
                            .foregroundColor(FFTheme.subText)
                    }
                }
                Spacer()
                if let onClose {
                    Button(action: onClose) {
                        Text("✕")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(FFTheme.subText)
                            .frame(width: 32, height: 32)
                            .background(FFTheme.line)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 4)
        }
    }
}

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCornerShape(radius: radius, corners: corners))
    }
}

struct RoundedCornerShape: Shape {
    var radius: CGFloat
    var corners: UIRectCorner

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}
