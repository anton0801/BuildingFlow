import SwiftUI

struct ProjectsView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @EnvironmentObject var appState: AppState
    @State private var showCreate = false
    @State private var editingProject: Project? = nil
    @State private var deleteAlert: Project? = nil

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                if viewModel.projects.isEmpty {
                    EmptyStateView(
                        icon: "folder.badge.plus",
                        title: "No Projects",
                        subtitle: "Create your first renovation project to get started.",
                        buttonTitle: "New Project"
                    ) { showCreate = true }
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 16) {
                            ForEach(viewModel.projects) { project in
                                ProjectCard(project: project, viewModel: viewModel, appState: appState) {
                                    editingProject = project
                                } onDelete: {
                                    deleteAlert = project
                                } onSelect: {
                                    viewModel.selectedProjectId = project.id
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 16)
                        .padding(.bottom, 80)
                    }
                }
            }
            .navigationTitle("Projects")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showCreate = true } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 22))
                            .foregroundColor(.accentOrange)
                    }
                }
            }
        }
        .sheet(isPresented: $showCreate) {
            CreateProjectView { project in
                viewModel.addProject(project)
            }
        }
        .sheet(item: $editingProject) { project in
            CreateProjectView(existing: project) { updated in
                viewModel.updateProject(updated)
            }
        }
        .alert("Delete Project", isPresented: Binding(
            get: { deleteAlert != nil },
            set: { if !$0 { deleteAlert = nil } }
        )) {
            Button("Delete", role: .destructive) {
                if let p = deleteAlert { viewModel.deleteProject(p) }
                deleteAlert = nil
            }
            Button("Cancel", role: .cancel) { deleteAlert = nil }
        } message: {
            Text("This will permanently delete '\(deleteAlert?.name ?? "")' and all its data.")
        }
    }
}

struct ProjectCard: View {
    var project: Project
    var viewModel: AppViewModel
    var appState: AppState
    var onEdit: () -> Void
    var onDelete: () -> Void
    var onSelect: () -> Void

    @State private var appeared = false

    var isSelected: Bool { viewModel.selectedProjectId == project.id }
    var completion: Double { viewModel.completionPercentage(for: project) }
    var spent: Double { viewModel.totalSpent(for: project) }
    var taskCount: Int { viewModel.tasks(for: project).count }
    var roomCount: Int { viewModel.rooms(for: project).count }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.accentOrange.opacity(0.15))
                            .frame(width: 40, height: 40)
                        Image(systemName: project.type.icon)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.accentOrange)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(project.name)
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.textPrimary)
                        Text(project.type.rawValue)
                            .font(.system(size: 12))
                            .foregroundColor(.textSecondary)
                    }
                }
                Spacer()
                if isSelected {
                    Text("Active")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.accentGreen)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.accentGreen.opacity(0.15))
                        .cornerRadius(8)
                }
                Menu {
                    Button { onSelect() } label: { Label("Set Active", systemImage: "checkmark.circle") }
                    Button { onEdit() } label: { Label("Edit", systemImage: "pencil") }
                    Divider()
                    Button(role: .destructive) { onDelete() } label: { Label("Delete", systemImage: "trash") }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 18))
                        .foregroundColor(.textSecondary)
                }
            }

            // Stats
            HStack(spacing: 0) {
                projectStat(title: "Rooms", value: "\(roomCount)", icon: "square.grid.2x2", color: .accentCyan)
                Divider().frame(width: 1).background(Color.borderColor).padding(.vertical, 4)
                projectStat(title: "Tasks", value: "\(taskCount)", icon: "checklist", color: .accentYellow)
                Divider().frame(width: 1).background(Color.borderColor).padding(.vertical, 4)
                projectStat(title: "Spent", value: "\(appState.currencySymbol)\(Int(spent))", icon: "creditcard", color: .accentOrange)
            }

            // Progress
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Progress")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.textSecondary)
                    Spacer()
                    Text("\(Int(completion * 100))%")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.accentGreen)
                }
                BFProgressBar(progress: completion, color: .accentGreen, height: 6)
            }

            // Deadline
            HStack {
                Image(systemName: "calendar").font(.system(size: 12)).foregroundColor(.textMuted)
                Text("Deadline: \(project.plannedFinishDate.formatted(date: .abbreviated, time: .omitted))")
                    .font(.system(size: 12)).foregroundColor(.textSecondary)
                Spacer()
                if project.budgetLimit > 0 {
                    Text("Budget: \(appState.currencySymbol)\(Int(project.budgetLimit))")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.textSecondary)
                }
            }
        }
        .padding(18)
        .cardStyle()
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isSelected ? Color.accentOrange.opacity(0.5) : Color.clear, lineWidth: 1.5)
        )
        .scaleEffect(appeared ? 1 : 0.95)
        .opacity(appeared ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8).delay(0.05)) { appeared = true }
        }
        .onTapGesture { onSelect() }
    }

    func projectStat(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(title)
                .font(.system(size: 11))
                .foregroundColor(.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Create/Edit Project
struct CreateProjectView: View {
    var existing: Project? = nil
    var onSave: (Project) -> Void
    @Environment(\.presentationMode) var dismiss

    @State private var name: String = ""
    @State private var type: ProjectType = .apartment
    @State private var startDate: Date = Date()
    @State private var finishDate: Date = Calendar.current.date(byAdding: .month, value: 3, to: Date())!
    @State private var budget: String = ""
    @State private var description: String = ""
    @State private var showError = false

    var isEditing: Bool { existing != nil }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    // Form Fields
                    formSection(title: "Project Info") {
                        BFTextField(placeholder: "Project Name", text: $name, icon: "folder")
                        typePicker
                        BFTextField(placeholder: "Budget Limit (optional)", text: $budget, icon: "dollarsign.circle", keyboardType: .decimalPad)
                    }

                    formSection(title: "Timeline") {
                        dateRow(label: "Start Date", date: $startDate)
                        dateRow(label: "Planned Finish", date: $finishDate)
                    }

                    formSection(title: "Description") {
                        BFTextEditor(placeholder: "Describe the project...", text: $description)
                    }

                    Button(isEditing ? "Save Changes" : "Create Project") {
                        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { showError = true; return }
                        var project = existing ?? Project(name: name, type: type)
                        project.name = name
                        project.type = type
                        project.startDate = startDate
                        project.plannedFinishDate = finishDate
                        project.budgetLimit = Double(budget) ?? 0
                        project.projectDescription = description
                        onSave(project)
                        dismiss.wrappedValue.dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.horizontal, 20)
                    .alert("Please enter a project name.", isPresented: $showError) {
                        Button("OK", role: .cancel) {}
                    }

                    Spacer(minLength: 40)
                }
                .padding(.top, 20)
            }
        }
        .navigationTitle(isEditing ? "Edit Project" : "New Project")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") { dismiss.wrappedValue.dismiss() }
                    .foregroundColor(.textSecondary)
            }
        }
        .onAppear {
            if let p = existing {
                name = p.name; type = p.type; startDate = p.startDate
                finishDate = p.plannedFinishDate
                budget = p.budgetLimit > 0 ? String(format: "%.0f", p.budgetLimit) : ""
                description = p.projectDescription
            }
        }
    }

    var typePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Project Type")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.textSecondary)
                .padding(.horizontal, 4)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ProjectType.allCases, id: \.self) { t in
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { type = t }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: t.icon).font(.system(size: 12))
                                Text(t.rawValue).font(.system(size: 13, weight: .medium))
                            }
                            .foregroundColor(type == t ? .white : .textSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(type == t ? Color.accentOrange : Color.bgSecondary)
                            .cornerRadius(10)
                        }
                    }
                }
                .padding(.horizontal, 4)
            }
        }
    }

    func dateRow(label: String, date: Binding<Date>) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.textSecondary)
            Spacer()
            DatePicker("", selection: date, displayedComponents: .date)
                .labelsHidden()
                .colorScheme(.dark)
                .accentColor(.accentOrange)
        }
        .padding(14)
        .background(Color.bgSecondary)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.borderColor, lineWidth: 1))
    }

    func formSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.textSecondary)
                .padding(.horizontal, 20)
            VStack(spacing: 10) { content() }
                .padding(.horizontal, 20)
        }
    }
}
