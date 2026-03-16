import SwiftUI

struct BudgetView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @EnvironmentObject var appState: AppState
    @State private var showAdd = false
    @State private var editEntry: BudgetEntry? = nil
    @State private var selectedCategory: BudgetCategory? = nil

    var project: Project? { viewModel.selectedProject }

    var entries: [BudgetEntry] {
        guard let p = project else { return [] }
        var list = viewModel.budgetEntries(for: p)
        if let cat = selectedCategory { list = list.filter { $0.category == cat } }
        return list.sorted { $0.date > $1.date }
    }

    var totalSpent: Double { entries.reduce(0) { $0 + $1.amount } }

    var categoryTotals: [(BudgetCategory, Double)] {
        guard let p = project else { return [] }
        let all = viewModel.budgetEntries(for: p)
        return BudgetCategory.allCases.compactMap { cat in
            let sum = all.filter { $0.category == cat }.reduce(0) { $0 + $1.amount }
            return sum > 0 ? (cat, sum) : nil
        }.sorted { $0.1 > $1.1 }
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                if let p = project {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 20) {
                            budgetOverview(p)
                            categoryBreakdown(p)

                            // Category filter
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    filterChip(label: "All", color: .textSecondary, isSelected: selectedCategory == nil) {
                                        selectedCategory = nil
                                    }
                                    ForEach(BudgetCategory.allCases, id: \.self) { cat in
                                        filterChip(label: cat.rawValue, color: cat.color, isSelected: selectedCategory == cat) {
                                            selectedCategory = selectedCategory == cat ? nil : cat
                                        }
                                    }
                                }
                                .padding(.horizontal, 20)
                            }

                            // Entries
                            if entries.isEmpty {
                                VStack(spacing: 12) {
                                    Image(systemName: "creditcard").font(.system(size: 36, weight: .light)).foregroundColor(.textMuted)
                                    Text("No expenses yet").font(.system(size: 16, weight: .semibold)).foregroundColor(.textPrimary)
                                }
                                .frame(maxWidth: .infinity).padding(40)
                            } else {
                                VStack(spacing: 10) {
                                    ForEach(entries) { entry in
                                        BudgetEntryCard(entry: entry, appState: appState)
                                            .onTapGesture { editEntry = entry }
                                            .swipeActions(edge: .trailing) {
                                                Button(role: .destructive) {
                                                    viewModel.deleteBudgetEntry(entry)
                                                } label: {
                                                    Label("Delete", systemImage: "trash")
                                                }
                                            }
                                    }
                                }
                                .padding(.horizontal, 20)
                            }

                            Spacer(minLength: 80)
                        }
                        .padding(.top, 16)
                    }
                } else {
                    Text("No active project selected.").foregroundColor(.textSecondary)
                }
            }
            .navigationTitle("Budget")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showAdd = true } label: {
                        Image(systemName: "plus.circle.fill").font(.system(size: 22)).foregroundColor(.accentOrange)
                    }
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            if let p = project {
                NavigationView { AddExpenseView(project: p) }
            }
        }
        .sheet(item: $editEntry) { entry in
            if let p = project {
                NavigationView { AddExpenseView(project: p, existing: entry) }
            }
        }
    }

    @ViewBuilder
    func budgetOverview(_ project: Project) -> some View {
        let spent = viewModel.totalSpent(for: project)
        let remaining = project.budgetLimit - spent
        let ratio = project.budgetLimit > 0 ? min(spent / project.budgetLimit, 1.0) : 0
        let isOver = remaining < 0
        let unexpected = viewModel.budgetEntries(for: project).filter { $0.isUnexpected }.reduce(0) { $0 + $1.amount }

        VStack(spacing: 16) {
            HStack(spacing: 12) {
                budgetStatItem("Total Budget", value: "\(appState.currencySymbol)\(Int(project.budgetLimit))", color: .textPrimary)
                budgetStatItem("Spent", value: "\(appState.currencySymbol)\(Int(spent))", color: .accentOrange)
                budgetStatItem("Remaining", value: "\(appState.currencySymbol)\(Int(abs(remaining)))", color: isOver ? Color(hex: "EF4444") : .accentGreen)
            }

            BFProgressBar(
                progress: ratio,
                color: ratio > 0.9 ? Color(hex: "EF4444") : ratio > 0.7 ? .accentYellow : .accentGreen,
                height: 12
            )

            HStack {
                Text("\(Int(ratio * 100))% used")
                    .font(.system(size: 12)).foregroundColor(.textSecondary)
                Spacer()
                if unexpected > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 11)).foregroundColor(.accentYellow)
                        Text("Unexpected: \(appState.currencySymbol)\(Int(unexpected))")
                            .font(.system(size: 12, weight: .medium)).foregroundColor(.accentYellow)
                    }
                }
            }

            if isOver {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundColor(Color(hex: "EF4444"))
                    Text("Over budget by \(appState.currencySymbol)\(Int(abs(remaining)))")
                        .font(.system(size: 14, weight: .semibold)).foregroundColor(Color(hex: "EF4444"))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(18)
        .cardStyle()
        .padding(.horizontal, 20)
    }

    @ViewBuilder
    func categoryBreakdown(_ project: Project) -> some View {
        let totals = categoryTotals
        if !totals.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Spending by Category")
                    .font(.system(size: 16, weight: .bold)).foregroundColor(.textPrimary)
                    .padding(.horizontal, 20)

                VStack(spacing: 8) {
                    ForEach(totals.prefix(5), id: \.0) { cat, amount in
                        let maxAmount = totals.first?.1 ?? 1
                        HStack(spacing: 12) {
                            HStack(spacing: 6) {
                                Image(systemName: cat.icon).font(.system(size: 12)).foregroundColor(cat.color)
                                Text(cat.rawValue).font(.system(size: 13, weight: .medium)).foregroundColor(.textSecondary)
                            }
                            .frame(width: 120, alignment: .leading)
                            BFProgressBar(progress: amount / maxAmount, color: cat.color, height: 8)
                            Text("\(appState.currencySymbol)\(Int(amount))")
                                .font(.system(size: 12, weight: .bold)).foregroundColor(.textPrimary)
                                .frame(width: 60, alignment: .trailing)
                        }
                    }
                }
                .padding(16).cardStyle().padding(.horizontal, 20)
            }
        }
    }

    func budgetStatItem(_ title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 16, weight: .bold)).foregroundColor(color).lineLimit(1).minimumScaleFactor(0.7)
            Text(title).font(.system(size: 11)).foregroundColor(.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    func filterChip(label: String, color: Color, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(isSelected ? .white : color)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(isSelected ? color : color.opacity(0.15))
                .cornerRadius(20)
        }
    }
}

struct BudgetEntryCard: View {
    var entry: BudgetEntry
    var appState: AppState

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(entry.category.color.opacity(0.15))
                    .frame(width: 42, height: 42)
                Image(systemName: entry.category.icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(entry.category.color)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(entry.title)
                        .font(.system(size: 15, weight: .semibold)).foregroundColor(.textPrimary)
                    Spacer()
                    Text("\(appState.currencySymbol)\(String(format: "%.0f", entry.amount))")
                        .font(.system(size: 16, weight: .bold)).foregroundColor(.accentOrange)
                }
                HStack(spacing: 8) {
                    StatusBadge(text: entry.category.rawValue, color: entry.category.color)
                    Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                        .font(.system(size: 11)).foregroundColor(.textSecondary)
                    if entry.isUnexpected {
                        StatusBadge(text: "Unexpected", color: .accentYellow)
                    }
                }
            }
        }
        .padding(14)
        .cardStyle()
    }
}

// MARK: - Add Expense
struct AddExpenseView: View {
    var project: Project
    var existing: BudgetEntry? = nil
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.presentationMode) var dismiss

    @State private var title = ""
    @State private var amount = ""
    @State private var category: BudgetCategory = .other
    @State private var date = Date()
    @State private var notes = ""
    @State private var isUnexpected = false
    @State private var selectedRoomId: UUID? = nil
    @State private var showError = false

    var rooms: [Room] { viewModel.rooms.filter { $0.projectId == project.id } }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    BFTextField(placeholder: "Expense Title", text: $title, icon: "creditcard")
                    BFTextField(placeholder: "Amount", text: $amount, icon: "dollarsign.circle", keyboardType: .decimalPad)

                    // Category grid
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Category").font(.system(size: 13, weight: .semibold)).foregroundColor(.textSecondary)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                            ForEach(BudgetCategory.allCases, id: \.self) { cat in
                                Button { category = cat } label: {
                                    VStack(spacing: 4) {
                                        Image(systemName: cat.icon).font(.system(size: 16))
                                        Text(cat.rawValue).font(.system(size: 10, weight: .medium)).lineLimit(1)
                                    }
                                    .foregroundColor(category == cat ? .white : cat.color)
                                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                                    .background(category == cat ? cat.color : cat.color.opacity(0.12))
                                    .cornerRadius(10)
                                }
                            }
                        }
                    }

                    // Date
                    HStack {
                        Text("Date").font(.system(size: 14, weight: .medium)).foregroundColor(.textSecondary)
                        Spacer()
                        DatePicker("", selection: $date, displayedComponents: .date)
                            .labelsHidden().colorScheme(.dark).accentColor(.accentOrange)
                    }
                    .padding(14).background(Color.bgSecondary).cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.borderColor, lineWidth: 1))

                    Toggle(isOn: $isUnexpected) {
                        Label("Unexpected/Extra Cost", systemImage: "exclamationmark.triangle")
                            .font(.system(size: 14, weight: .medium)).foregroundColor(.textPrimary)
                    }
                    .tint(.accentYellow)
                    .padding(14).background(Color.bgSecondary).cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.borderColor, lineWidth: 1))

                    BFTextEditor(placeholder: "Notes...", text: $notes)

                    Button(existing == nil ? "Add Expense" : "Save Changes") {
                        guard !title.trimmingCharacters(in: .whitespaces).isEmpty, let amt = Double(amount), amt > 0 else { showError = true; return }
                        var entry = existing ?? BudgetEntry(projectId: project.id, title: title, amount: amt)
                        entry.title = title; entry.amount = amt; entry.category = category
                        entry.date = date; entry.notes = notes; entry.isUnexpected = isUnexpected
                        entry.roomId = selectedRoomId
                        if existing == nil { viewModel.addBudgetEntry(entry) } else { viewModel.updateBudgetEntry(entry) }
                        dismiss.wrappedValue.dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle(color: .accentOrange))
                    .alert("Please enter a title and valid amount.", isPresented: $showError) {
                        Button("OK", role: .cancel) {}
                    }

                    Spacer(minLength: 40)
                }
                .padding(20)
            }
        }
        .navigationTitle(existing == nil ? "Add Expense" : "Edit Expense")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") { dismiss.wrappedValue.dismiss() }.foregroundColor(.textSecondary)
            }
        }
        .onAppear {
            if let e = existing {
                title = e.title; amount = String(format: "%.2f", e.amount); category = e.category
                date = e.date; notes = e.notes; isUnexpected = e.isUnexpected
            }
        }
    }
}
