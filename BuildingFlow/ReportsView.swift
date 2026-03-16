import SwiftUI

struct ReportsView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @EnvironmentObject var appState: AppState

    var project: Project? { viewModel.selectedProject }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()

            if let p = project {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        overviewSection(p)
                        taskProgressSection(p)
                        budgetSection(p)
                        roomProgressSection(p)
                        categorySpendingSection(p)
                        Spacer(minLength: 80)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                }
            } else {
                Text("No active project selected.").foregroundColor(.textSecondary)
            }
        }
        .navigationTitle("Reports")
        .navigationBarTitleDisplayMode(.large)
    }

    // MARK: - Overview
    @ViewBuilder
    func overviewSection(_ p: Project) -> some View {
        let tasks = viewModel.tasks(for: p)
        let done = tasks.filter { $0.status == .done }.count
        let spent = viewModel.totalSpent(for: p)
        let rooms = viewModel.rooms(for: p)

        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Project Overview")

            // Big progress ring
            HStack(spacing: 20) {
                ZStack {
                    Circle()
                        .stroke(Color.bgCard, lineWidth: 16)
                        .frame(width: 110, height: 110)
                    Circle()
                        .trim(from: 0, to: viewModel.completionPercentage(for: p))
                        .stroke(
                            LinearGradient(colors: [.accentGreen, .accentCyan], startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: 16, lineCap: .round)
                        )
                        .frame(width: 110, height: 110)
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 2) {
                        Text("\(Int(viewModel.completionPercentage(for: p) * 100))%")
                            .font(.system(size: 22, weight: .bold)).foregroundColor(.textPrimary)
                        Text("Done").font(.system(size: 11)).foregroundColor(.textSecondary)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    reportStat(label: "Total Tasks", value: "\(tasks.count)", color: .accentCyan)
                    reportStat(label: "Completed", value: "\(done)", color: .accentGreen)
                    reportStat(label: "Rooms", value: "\(rooms.count)", color: .accentYellow)
                    reportStat(label: "Contractors", value: "\(viewModel.contractors(for: p).count)", color: Color(hex: "A78BFA"))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(20).cardStyle()
        }
    }

    // MARK: - Task Progress
    @ViewBuilder
    func taskProgressSection(_ p: Project) -> some View {
        let tasks = viewModel.tasks(for: p)
        if !tasks.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Task Status")

                VStack(spacing: 8) {
                    ForEach(TaskStatus.allCases, id: \.self) { status in
                        let count = tasks.filter { $0.status == status }.count
                        let ratio = Double(count) / Double(tasks.count)
                        HStack(spacing: 12) {
                            HStack(spacing: 6) {
                                Image(systemName: status.icon).font(.system(size: 12)).foregroundColor(status.color)
                                Text(status.rawValue).font(.system(size: 13, weight: .medium)).foregroundColor(.textSecondary)
                            }
                            .frame(width: 100, alignment: .leading)
                            BFProgressBar(progress: ratio, color: status.color, height: 8)
                            Text("\(count)").font(.system(size: 13, weight: .bold)).foregroundColor(.textPrimary).frame(width: 24)
                        }
                    }
                }
                .padding(16).cardStyle()
            }
        }
    }

    // MARK: - Budget
    @ViewBuilder
    func budgetSection(_ p: Project) -> some View {
        let spent = viewModel.totalSpent(for: p)
        let remaining = p.budgetLimit - spent

        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Budget Report")

            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    budgetReportItem("Budget", val: "\(appState.currencySymbol)\(Int(p.budgetLimit))", color: .textPrimary)
                    budgetReportItem("Spent", val: "\(appState.currencySymbol)\(Int(spent))", color: .accentOrange)
                    budgetReportItem("Left", val: "\(appState.currencySymbol)\(Int(max(0, remaining)))", color: remaining < 0 ? Color(hex: "EF4444") : .accentGreen)
                }

                if p.budgetLimit > 0 {
                    BFProgressBar(
                        progress: min(spent / p.budgetLimit, 1.0),
                        color: spent > p.budgetLimit ? Color(hex: "EF4444") : .accentGreen,
                        height: 12
                    )
                }

                // Unexpected costs
                let unexpected = viewModel.budgetEntries(for: p).filter { $0.isUnexpected }.reduce(0) { $0 + $1.amount }
                if unexpected > 0 {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.accentYellow)
                        Text("Unexpected costs: \(appState.currencySymbol)\(Int(unexpected))")
                            .font(.system(size: 13, weight: .medium)).foregroundColor(.accentYellow)
                        Spacer()
                    }
                }
            }
            .padding(16).cardStyle()
        }
    }

    // MARK: - Room Progress
    @ViewBuilder
    func roomProgressSection(_ p: Project) -> some View {
        let rooms = viewModel.rooms(for: p)
        if !rooms.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Room Progress")

                VStack(spacing: 10) {
                    ForEach(rooms) { room in
                        let roomTasks = viewModel.tasks.filter { $0.roomId == room.id }
                        let doneTasks = roomTasks.filter { $0.status == .done }
                        let progress = roomTasks.isEmpty ? room.stage.progress : Double(doneTasks.count) / Double(roomTasks.count)
                        let roomCost = viewModel.budgetEntries.filter { $0.roomId == room.id }.reduce(0) { $0 + $1.amount }

                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(room.name).font(.system(size: 14, weight: .semibold)).foregroundColor(.textPrimary)
                                    Spacer()
                                    if roomCost > 0 {
                                        Text("\(appState.currencySymbol)\(Int(roomCost))")
                                            .font(.system(size: 12)).foregroundColor(.textSecondary)
                                    }
                                }
                                BFProgressBar(progress: progress, color: room.stage.color)
                            }
                            Text("\(Int(progress * 100))%")
                                .font(.system(size: 12, weight: .bold)).foregroundColor(room.stage.color)
                                .frame(width: 36)
                        }
                        .padding(12)
                        .background(Color.bgSecondary)
                        .cornerRadius(12)
                    }
                }
                .padding(16).cardStyle()
            }
        }
    }

    // MARK: - Category Spending
    @ViewBuilder
    func categorySpendingSection(_ p: Project) -> some View {
        let entries = viewModel.budgetEntries(for: p)
        let totals: [(BudgetCategory, Double)] = BudgetCategory.allCases.compactMap { cat in
            let sum = entries.filter { $0.category == cat }.reduce(0) { $0 + $1.amount }
            return sum > 0 ? (cat, sum) : nil
        }.sorted { $0.1 > $1.1 }

        if !totals.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Spending by Category")

                VStack(spacing: 0) {
                    // Pie-like bar
                    let total = totals.reduce(0) { $0 + $1.1 }
                    GeometryReader { g in
                        HStack(spacing: 2) {
                            ForEach(totals.prefix(6), id: \.0) { cat, amount in
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(cat.color)
                                    .frame(width: max(4, g.size.width * (amount / total) - 2))
                            }
                        }
                    }
                    .frame(height: 16)
                    .padding(.bottom, 14)

                    ForEach(totals, id: \.0) { cat, amount in
                        HStack(spacing: 10) {
                            Circle().fill(cat.color).frame(width: 10, height: 10)
                            Image(systemName: cat.icon).font(.system(size: 12)).foregroundColor(cat.color)
                            Text(cat.rawValue).font(.system(size: 13, weight: .medium)).foregroundColor(.textSecondary)
                            Spacer()
                            Text("\(appState.currencySymbol)\(Int(amount))").font(.system(size: 13, weight: .bold)).foregroundColor(.textPrimary)
                            if total > 0 {
                                Text("(\(Int(amount / total * 100))%)")
                                    .font(.system(size: 11)).foregroundColor(.textMuted)
                            }
                        }
                        .padding(.vertical, 6)
                        Divider().background(Color.borderColor)
                    }
                }
                .padding(16).cardStyle()
            }
        }
    }

    func reportStat(label: String, value: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Text(value).font(.system(size: 16, weight: .bold)).foregroundColor(color)
            Text(label).font(.system(size: 12)).foregroundColor(.textSecondary)
        }
    }

    func budgetReportItem(_ title: String, val: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(val).font(.system(size: 15, weight: .bold)).foregroundColor(color).lineLimit(1).minimumScaleFactor(0.7)
            Text(title).font(.system(size: 11)).foregroundColor(.textSecondary)
        }.frame(maxWidth: .infinity)
    }
}
