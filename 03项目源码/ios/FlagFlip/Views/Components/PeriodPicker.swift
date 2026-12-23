import SwiftUI

/// 年月选择器。
struct PeriodPickerSheet: View {
    let current: Period
    let minYear: Int
    let maxYear: Int
    var onPick: (Period) -> Void
    var onDismiss: () -> Void

    @State private var year: Int = Calendar.current.component(.year, from: Date())

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(FFTheme.primary)
                .frame(height: 4)
                .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 14) {
                Text(L10n.t("period_picker_title"))
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundColor(FFTheme.text)

                HStack {
                    Button { year = max(minYear, year - 1) } label: {
                        Text("‹")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(FFTheme.primary)
                            .frame(width: 40, height: 40)
                            .background(FFTheme.primary.opacity(0.1))
                            .clipShape(Circle())
                    }
                    Spacer()
                    Text(L10n.tf("period_year_n", year))
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(FFTheme.text)
                    Spacer()
                    Button { year = min(maxYear, year + 1) } label: {
                        Text("›")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(FFTheme.primary)
                            .frame(width: 40, height: 40)
                            .background(FFTheme.primary.opacity(0.1))
                            .clipShape(Circle())
                    }
                }

                Button {
                    onPick(.yearOf(year))
                    onDismiss()
                } label: {
                    Text(L10n.t("period_whole_year"))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(isWholeYear ? .white : FFTheme.text)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(isWholeYear ? FFTheme.text : FFTheme.line)
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                    ForEach(1...12, id: \.self) { m in
                        Button {
                            onPick(.monthOf(year: year, month: m))
                            onDismiss()
                        } label: {
                            Text(L10n.tf("period_month_n", m))
                                .font(.system(size: 13, weight: isMonth(m) ? .bold : .medium))
                                .foregroundColor(isMonth(m) ? .white : FFTheme.text)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(isMonth(m) ? FFTheme.primary : FFTheme.line)
                                .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button(L10n.t("action_cancel"), action: onDismiss)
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
        .onAppear {
            switch current {
            case .yearOf(let y): year = y
            case .monthOf(let y, _): year = y
            case .all: year = Calendar.current.component(.year, from: Date())
            }
            year = min(max(year, minYear), maxYear)
        }
    }

    private var isWholeYear: Bool {
        if case .yearOf(let y) = current { return y == year }
        return false
    }

    private func isMonth(_ m: Int) -> Bool {
        if case .monthOf(let y, let mm) = current { return y == year && mm == m }
        return false
    }
}
