import SwiftUI

struct FlagDetailSheet: View {
    let flag: Flag
    var onAccept: () -> Void
    var onAbandon: () -> Void
    var onDismiss: () -> Void

    private var today: Int { DayHelper.epochDay() }
    private var due: Bool { flag.dueEpochDay <= today }
    private var remain: Int { flag.dueEpochDay - today }

    private var metaLine: String {
        var s = ""
        if flag.isMustDo { s += L10n.t("detail_must_do") }
        s += L10n.t(flag.category.l10nKey)
        let d = DayHelper.date(fromEpochDay: flag.dueEpochDay)
        let c = Calendar.current.dateComponents([.month, .day], from: d)
        s += L10n.tf("detail_due", c.month ?? 0, c.day ?? 0)
        if due {
            s += L10n.t("detail_settle_now")
        } else if remain == 1 {
            s += L10n.t("detail_remain_one")
        } else {
            s += L10n.tf("detail_remain", remain)
        }
        return s
    }

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(FFTheme.primary)
                .frame(height: 4)
                .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.t("detail_title"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(FFTheme.subText)
                Text(flag.title)
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundColor(FFTheme.text)

                Text(metaLine)
                    .font(.system(size: 13))
                    .foregroundColor(FFTheme.subText)

                Text(
                    (flag.reason?.isEmpty == false)
                        ? L10n.tf("detail_why", flag.reason!)
                        : L10n.t("detail_no_reason")
                )
                .font(.system(size: 13))
                .foregroundColor(FFTheme.text)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(FFTheme.surface)
                .cornerRadius(10)

                if due {
                    Button(action: onAccept) {
                        Text(L10n.t("detail_go_settle"))
                            .ffPrimaryButton(enabled: true)
                    }
                    .buttonStyle(.plain)
                }

                Button(action: onAbandon) {
                    Text(L10n.t("detail_abandon"))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(FFTheme.fail)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(FFTheme.fail.opacity(0.08))
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)

                Button(L10n.t("detail_close"), action: onDismiss)
                    .font(.system(size: 13))
                    .foregroundColor(FFTheme.subText)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.white.ignoresSafeArea())
        .environment(\.colorScheme, .light)
    }
}
