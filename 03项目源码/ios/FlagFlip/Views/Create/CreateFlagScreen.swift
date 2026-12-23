import SwiftUI

/// 立 flag 页：卡片表单（非系统 Form）。
struct CreateFlagScreen: View {
    @EnvironmentObject private var store: FlagFlipStore
    var onClose: () -> Void
    var onCreated: (String) -> Void

    @State private var title = ""
    @State private var due = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
    @State private var category: FlagCategory = .other
    @State private var mustDo = false
    @State private var reason = ""
    @State private var showDatePicker = false
    @State private var createType = "flag"
    @State private var challengeDays = 365
    @State private var daysInput = "365"
    @State private var daysErr = false
    @State private var challengeNotify = true
    @State private var formToast: String?

    private var today: Date { Calendar.current.startOfDay(for: Date()) }
    private var canSubmit: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            FFSheetHeader(
                title: L10n.t("create_title"),
                subtitle: L10n.t("create_subtitle"),
                onClose: onClose
            )

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 8) {
                        typeChip("flag", L10n.t("create_type_flag_title"))
                        typeChip("challenge", L10n.t("create_type_challenge_title"))
                    }
                    Text(createType == "challenge" ? L10n.t("create_type_challenge_hint") : L10n.t("create_type_flag_hint"))
                        .font(.system(size: 12))
                        .foregroundColor(FFTheme.subText)
                    if createType == "challenge" {
                        challengeForm
                    } else {
                    // 标题
                    VStack(alignment: .leading, spacing: 6) {
                        FFFieldLabel(text: L10n.t("create_what"))
                        FFOutlinedField(
                            placeholder: L10n.t("create_what_hint"),
                            text: $title,
                            maxLen: 40
                        )
                        HStack {
                            Spacer()
                            Text(L10n.tf("create_char_count", title.count, 40))
                                .font(.system(size: 11))
                                .foregroundColor(title.count >= 40 ? FFTheme.fail : FFTheme.subText)
                        }
                    }

                    // 到期日
                    FFDueDateRow(due: due) { showDatePicker = true }

                    // 分类芯片
                    VStack(alignment: .leading, spacing: 6) {
                        FFFieldLabel(text: L10n.t("create_category"))
                        FlowCategoryChips(selected: $category)
                    }

                    // 必做
                    Button { mustDo.toggle() } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(mustDo ? L10n.t("create_must_do_on") : L10n.t("create_must_do_off"))
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(mustDo ? FFTheme.primary : FFTheme.text)
                                Text(L10n.t("create_must_do_hint"))
                                    .font(.system(size: 11))
                                    .foregroundColor(FFTheme.subText)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                            Text(mustDo ? L10n.t("create_unmark") : L10n.t("create_mark"))
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(mustDo ? FFTheme.primary : FFTheme.subText)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(mustDo ? FFTheme.primary.opacity(0.15) : FFTheme.lineStrong)
                                .cornerRadius(8)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(mustDo ? FFTheme.primary.opacity(0.12) : Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(mustDo ? FFTheme.primary : FFTheme.lineStrong, lineWidth: 1)
                        )
                        .cornerRadius(10)
                    }
                    .buttonStyle(.plain)

                    // 原因
                    VStack(alignment: .leading, spacing: 6) {
                        FFFieldLabel(text: L10n.t("create_reason"))
                        FFOutlinedField(
                            placeholder: L10n.t("create_reason_hint"),
                            text: $reason,
                            maxLen: 30
                        )
                        HStack {
                            Spacer()
                            Text(L10n.tf("create_char_count", reason.count, 30))
                                .font(.system(size: 11))
                                .foregroundColor(reason.count >= 30 ? FFTheme.fail : FFTheme.subText)
                        }
                    }

                    Button {
                        guard canSubmit else { return }
                        let ok = store.createFlag(
                            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                            due: due,
                            category: category,
                            mustDo: mustDo,
                            reason: reason
                        )
                        if ok { onCreated("toast_flag_created") }
                    } label: {
                        Text(L10n.t("create_submit"))
                            .ffPrimaryButton(enabled: canSubmit)
                    }
                    .disabled(!canSubmit)
                    .padding(.top, 4)
                    }
                }
                .padding(16)
            }
        }
        .ffSheetCanvas()
        .onAppear {
            #if ENABLE_DEMO_SEED
            if DemoNav.openDatePicker {
                DemoNav.openDatePicker = false
                showDatePicker = true
            }
            #endif
        }
        .sheet(isPresented: $showDatePicker) {
            FFDatePickerSheet(
                date: $due,
                minDate: today,
                onDone: {
                    due = DayHelper.clampDue(due)
                    showDatePicker = false
                },
                onCancel: { showDatePicker = false }
            )
            .ffSheetDetentsMediumLarge()
            #if ENABLE_DEMO_SEED
            .demoNoChrome()
            #endif
        }
    }
}

private extension CreateFlagScreen {
    func typeChip(_ id: String, _ label: String) -> some View {
        Button { createType = id } label: {
            Text(label)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(createType == id ? FFTheme.primary : FFTheme.text)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(createType == id ? FFTheme.primary.opacity(0.12) : Color.white)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(createType == id ? FFTheme.primary : FFTheme.lineStrong))
                .cornerRadius(10)
        }
        .buttonStyle(.plain)
    }

    var challengeForm: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.t("challenge_create_title")).font(.system(size: 20, weight: .heavy)).foregroundColor(FFTheme.text)
            Text(L10n.t("challenge_create_sub")).font(.system(size: 12)).foregroundColor(FFTheme.subText)
            Text(L10n.t("challenge_rule_hint")).font(.system(size: 12)).foregroundColor(FFTheme.text)
            FFFieldLabel(text: L10n.t("challenge_name_label"))
            FFOutlinedField(placeholder: L10n.t("challenge_create_example"), text: $title, maxLen: 20)
            HStack {
                Spacer()
                Text(L10n.tf("create_char_count", title.count, 20))
                    .font(.system(size: 11))
                    .foregroundColor(title.count >= 20 ? FFTheme.fail : FFTheme.subText)
            }
            Text(L10n.t("challenge_days_label")).font(.system(size: 13, weight: .medium)).foregroundColor(FFTheme.text)
            HStack(spacing: 8) {
                ForEach([7, 30, 100, 365], id: \.self) { n in
                    Button("\(n)") {
                        challengeDays = n
                        daysInput = "\(n)"
                        daysErr = false
                    }
                    .font(.system(size: 13, weight: challengeDays == n ? .bold : .regular))
                    .foregroundColor(challengeDays == n ? .white : FFTheme.subText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(challengeDays == n ? FFTheme.primary : Color.white)
                    .overlay(Capsule().stroke(challengeDays == n ? Color.clear : FFTheme.lineStrong))
                    .clipShape(Capsule())
                    .buttonStyle(.plain)
                }
            }
            HStack(spacing: 8) {
                Text(L10n.t("challenge_days_custom")).font(.system(size: 12)).foregroundColor(FFTheme.subText)
                TextField("", text: $daysInput)
                    .keyboardType(.numberPad)
                    .font(.system(size: 16))
                    .frame(minWidth: 96)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(daysErr ? FFTheme.fail : FFTheme.lineStrong))
                    .onChange(of: daysInput) { value in
                        let digits = String(value.filter(\.isNumber).prefix(3))
                        if digits != value { daysInput = digits }
                        guard let n = Int(digits) else {
                            daysErr = false
                            return
                        }
                        if (7...365).contains(n) {
                            challengeDays = n
                            daysErr = false
                        } else if digits.count >= 3 || (digits.count == 2 && n < 7) {
                            daysErr = true
                        } else {
                            daysErr = false
                        }
                    }
            }
            if daysErr {
                Text(L10n.t("challenge_days_range")).font(.system(size: 12, weight: .medium)).foregroundColor(FFTheme.fail)
            }
            Button { challengeNotify.toggle() } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.t("challenge_notify_title")).font(.system(size: 13, weight: .medium)).foregroundColor(FFTheme.text)
                        Text(L10n.t("challenge_notify_sub")).font(.system(size: 11)).foregroundColor(FFTheme.subText)
                    }
                    Spacer()
                    Capsule()
                        .fill(challengeNotify ? FFTheme.success : FFTheme.lineStrong)
                        .frame(width: 36, height: 20)
                        .overlay(alignment: challengeNotify ? .trailing : .leading) {
                            Circle().fill(Color.white).padding(2)
                        }
                }
            }
            .buttonStyle(.plain)
            Button {
                guard canSubmit else { return }
                guard let days = Int(daysInput.filter(\.isNumber)), (7...365).contains(days) else {
                    daysErr = true
                    return
                }
                challengeDays = days
                if store.challenges.contains(where: { $0.status == .pending }) {
                    formToast = L10n.t("challenge_limit_one")
                    return
                }
                if store.createChallenge(title: title, totalDays: days, notify: challengeNotify) != nil {
                    onCreated("toast_challenge_created")
                }
            } label: {
                Text(L10n.t("challenge_start"))
                    .ffPrimaryButton(enabled: canSubmit && !daysErr)
            }
            .disabled(!canSubmit || daysErr)
            .buttonStyle(.plain)
            if let formToast {
                Text(formToast).font(.system(size: 12, weight: .semibold)).foregroundColor(FFTheme.fail)
            }
        }
    }
}

/// 分类芯片流（自适应换行）
private struct FlowCategoryChips: View {
    @Binding var selected: FlagCategory

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 72), spacing: 6, alignment: .leading)],
            alignment: .leading,
            spacing: 6
        ) {
            ForEach(FlagCategory.allCases, id: \.self) { c in
                FFCategoryChip(category: c, selected: selected == c) { selected = c }
            }
        }
    }
}
