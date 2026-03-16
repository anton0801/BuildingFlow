import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @EnvironmentObject var appState: AppState
    @State private var showAddTask = false
    @State private var showAddMaterial = false
    @State private var showAddExpense = false
    @State private var showAddMeasurement = false
    @State private var appeared = false

    var project: Project? { viewModel.selectedProject }

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                if let project = project {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 24) {
                            // Header
                            projectHeader(project)
                                .padding(.horizontal, 20)

                            // Stats Row
                            statsRow(project)
                                .padding(.horizontal, 20)

                            // Today's Tasks
                            todayTasksSection(project)
                                .padding(.horizontal, 20)

                            // Quick Actions
                            quickActionsSection()
                                .padding(.horizontal, 20)

                            // Budget Snapshot
                            budgetSnapshot(project)
                                .padding(.horizontal, 20)

                            Spacer(minLength: 80)
                        }
                        .padding(.top, 16)
                    }
                } else {
                    EmptyStateView(
                        icon: "folder.badge.plus",
                        title: "No Projects Yet",
                        subtitle: "Create your first renovation project to get started.",
                        buttonTitle: "Create Project"
                    ) {}
                }
            }
            .navigationTitle("Dashboard")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if let project = project {
                        Menu {
                            ForEach(viewModel.projects) { p in
                                Button {
                                    withAnimation { viewModel.selectedProjectId = p.id }
                                } label: {
                                    Label(p.name, systemImage: p.id == viewModel.selectedProjectId ? "checkmark.circle.fill" : "circle")
                                }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Text(project.type.rawValue)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(.textSecondary)
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 11))
                                    .foregroundColor(.textSecondary)
                            }
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showAddTask) {
            CreateTaskView(projectId: project?.id ?? UUID(), onSave: { t in viewModel.addTask(t) })
        }
        .sheet(isPresented: $showAddMaterial) {
            AddMaterialView(projectId: project?.id ?? UUID(), onSave: { m in viewModel.addMaterial(m) })
        }
        .sheet(isPresented: $showAddExpense) {
            if let p = project {
                AddExpenseView(project: p)
            }
        }
        .sheet(isPresented: $showAddMeasurement) {
            if let p = project {
                AddMeasurementView(project: p)
            }
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    func projectHeader(_ project: Project) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(project.name)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.textPrimary)
                    HStack(spacing: 6) {
                        Image(systemName: project.type.icon)
                            .font(.system(size: 12))
                            .foregroundColor(.accentOrange)
                        Text(project.type.rawValue)
                            .font(.system(size: 13))
                            .foregroundColor(.textSecondary)
                        Text("•").foregroundColor(.textMuted)
                        Text("\(viewModel.rooms(for: project).count) rooms")
                            .font(.system(size: 13))
                            .foregroundColor(.textSecondary)
                    }
                }
                Spacer()
                ZStack {
                    Circle()
                        .stroke(Color.accentGreen.opacity(0.3), lineWidth: 4)
                        .frame(width: 56, height: 56)
                    Circle()
                        .trim(from: 0, to: viewModel.completionPercentage(for: project))
                        .stroke(Color.accentGreen, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .frame(width: 56, height: 56)
                        .rotationEffect(.degrees(-90))
                    Text("\(Int(viewModel.completionPercentage(for: project) * 100))%")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.accentGreen)
                }
            }

            BFProgressBar(progress: viewModel.completionPercentage(for: project), color: .accentGreen, height: 8)

            HStack {
                Label(project.startDate.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar")
                    .font(.system(size: 12)).foregroundColor(.textSecondary)
                Spacer()
                Label(project.plannedFinishDate.formatted(date: .abbreviated, time: .omitted), systemImage: "flag")
                    .font(.system(size: 12)).foregroundColor(.accentOrange)
            }
        }
        .padding(18)
        .cardStyle()
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 20)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.1)) { appeared = true }
        }
    }

    @ViewBuilder
    func statsRow(_ project: Project) -> some View {
        let tasks = viewModel.tasks(for: project)
        let doneTasks = tasks.filter { $0.status == .done }
        let spent = viewModel.totalSpent(for: project)

        HStack(spacing: 12) {
            StatCard(title: "Tasks Done", value: "\(doneTasks.count)/\(tasks.count)", icon: "checkmark.square", color: .accentGreen)
            StatCard(title: "Spent", value: "\(appState.currencySymbol)\(Int(spent))", icon: "creditcard", color: .accentOrange)
            StatCard(title: "Rooms", value: "\(viewModel.rooms(for: project).count)", icon: "square.grid.2x2", color: .accentCyan)
        }
    }

    @ViewBuilder
    func todayTasksSection(_ project: Project) -> some View {
        let today = viewModel.todayTasks(for: project)
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Today's Tasks", actionLabel: "All Tasks")

            if today.isEmpty {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.accentGreen)
                    Text("No tasks due today")
                        .font(.system(size: 14))
                        .foregroundColor(.textSecondary)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()
            } else {
                ForEach(today.prefix(4)) { task in
                    DashboardTaskRow(task: task, currencySymbol: appState.currencySymbol) { updated in
                        viewModel.updateTask(updated)
                    }
                }
            }
        }
    }

    @ViewBuilder
    func quickActionsSection() -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Quick Actions")

            let actions: [(String, String, Color, () -> Void)] = [
                ("plus.square.fill", "Add Task", .accentCyan, { showAddTask = true }),
                ("cube.box.fill", "Add Material", .accentOrange, { showAddMaterial = true }),
                ("ruler.fill", "Measurement", .accentGreen, { showAddMeasurement = true }),
                ("dollarsign.circle.fill", "Add Expense", .accentYellow, { showAddExpense = true })
            ]

            HStack(spacing: 12) {
                ForEach(Array(actions.enumerated()), id: \.offset) { _, action in
                    Button { action.3() } label: {
                        VStack(spacing: 8) {
                            Image(systemName: action.0)
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundColor(action.2)
                            Text(action.1)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(action.2.opacity(0.1))
                        .cornerRadius(14)
                    }
                }
            }
        }
    }

    @ViewBuilder
    func budgetSnapshot(_ project: Project) -> some View {
        let spent = viewModel.totalSpent(for: project)
        let remaining = project.budgetLimit - spent
        let ratio = project.budgetLimit > 0 ? min(spent / project.budgetLimit, 1.0) : 0

        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Budget Snapshot")

            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    budgetStatItem(title: "Total Budget", value: "\(appState.currencySymbol)\(Int(project.budgetLimit))", color: .textPrimary)
                    Divider().frame(width: 1).background(Color.borderColor)
                    budgetStatItem(title: "Spent", value: "\(appState.currencySymbol)\(Int(spent))", color: .accentOrange)
                    Divider().frame(width: 1).background(Color.borderColor)
                    budgetStatItem(title: "Remaining", value: "\(appState.currencySymbol)\(Int(max(0, remaining)))", color: remaining < 0 ? Color(hex: "EF4444") : .accentGreen)
                }

                BFProgressBar(progress: ratio, color: ratio > 0.9 ? Color(hex: "EF4444") : ratio > 0.7 ? .accentYellow : .accentGreen, height: 10)

                if remaining < 0 {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundColor(Color(hex: "EF4444"))
                        Text("Over budget by \(appState.currencySymbol)\(Int(abs(remaining)))")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Color(hex: "EF4444"))
                    }
                }
            }
            .padding(16)
            .cardStyle()
        }
    }

    func budgetStatItem(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.system(size: 11))
                .foregroundColor(.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct DashboardTaskRow: View {
    var task: RenovationTask
    var currencySymbol: String
    var onToggle: (RenovationTask) -> Void
    @State private var isAnimating = false

    var body: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { isAnimating = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { isAnimating = false }
                var updated = task
                updated.status = task.status == .done ? .todo : .done
                onToggle(updated)
            } label: {
                Image(systemName: task.status == .done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundColor(task.status == .done ? .accentGreen : .textMuted)
                    .scaleEffect(isAnimating ? 1.3 : 1.0)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(task.title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(task.status == .done ? .textMuted : .textPrimary)
                    .strikethrough(task.status == .done)
                HStack(spacing: 8) {
                    StatusBadge(text: task.status.rawValue, color: task.status.color)
                    if task.estimatedCost > 0 {
                        Text("\(currencySymbol)\(Int(task.estimatedCost))")
                            .font(.system(size: 12))
                            .foregroundColor(.textSecondary)
                    }
                }
            }
            Spacer()
            StatusBadge(text: task.priority.rawValue, color: task.priority.color)
        }
        .padding(14)
        .cardStyle()
    }
}
