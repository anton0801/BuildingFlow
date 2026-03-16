import SwiftUI

struct TasksView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @EnvironmentObject var appState: AppState
    @State private var showCreate = false
    @State private var selectedTask: RenovationTask? = nil
    @State private var filterStatus: TaskStatus? = nil
    @State private var filterPriority: TaskPriority? = nil
    @State private var searchText = ""

    var project: Project? { viewModel.selectedProject }

    var filteredTasks: [RenovationTask] {
        guard let p = project else { return [] }
        var list = viewModel.tasks(for: p)
        if let s = filterStatus { list = list.filter { $0.status == s } }
        if let pr = filterPriority { list = list.filter { $0.priority == pr } }
        if !searchText.isEmpty {
            list = list.filter { $0.title.localizedCaseInsensitiveContains(searchText) }
        }
        return list.sorted { a, b in
            if a.status == .done && b.status != .done { return false }
            if a.status != .done && b.status == .done { return true }
            return a.priority.rawValue > b.priority.rawValue
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Search
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass").foregroundColor(.textMuted)
                        TextField("", text: $searchText)
                            .placeholder(when: searchText.isEmpty) {
                                Text("Search tasks...").foregroundColor(.textMuted)
                            }
                            .foregroundColor(.textPrimary)
                        if !searchText.isEmpty {
                            Button { searchText = "" } label: {
                                Image(systemName: "xmark.circle.fill").foregroundColor(.textMuted)
                            }
                        }
                    }
                    .padding(12)
                    .background(Color.bgCard)
                    .cornerRadius(12)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)

                    // Status filter chips
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            filterChip(label: "All", color: .textSecondary, isSelected: filterStatus == nil) {
                                filterStatus = nil
                            }
                            ForEach(TaskStatus.allCases, id: \.self) { status in
                                filterChip(label: status.rawValue, color: status.color, isSelected: filterStatus == status) {
                                    filterStatus = filterStatus == status ? nil : status
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .padding(.bottom, 8)

                    if filteredTasks.isEmpty {
                        Spacer()
                        VStack(spacing: 16) {
                            Image(systemName: "checklist")
                                .font(.system(size: 44, weight: .light))
                                .foregroundColor(.textMuted)
                            Text(searchText.isEmpty ? "No tasks yet" : "No results found")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.textPrimary)
                            if searchText.isEmpty {
                                Button("Add Task") { showCreate = true }
                                    .buttonStyle(PrimaryButtonStyle())
                                    .frame(maxWidth: 200)
                            }
                        }
                        Spacer()
                    } else {
                        ScrollView(showsIndicators: false) {
                            LazyVStack(spacing: 12) {
                                ForEach(filteredTasks) { task in
                                    TaskCardView(task: task, appState: appState)
                                        .onTapGesture { selectedTask = task }
                                        .swipeActions(edge: .trailing) {
                                            Button(role: .destructive) {
                                                viewModel.deleteTask(task)
                                            } label: {
                                                Label("Delete", systemImage: "trash")
                                            }
                                        }
                                        .swipeActions(edge: .leading) {
                                            Button {
                                                var updated = task
                                                updated.status = .done
                                                viewModel.updateTask(updated)
                                            } label: {
                                                Label("Done", systemImage: "checkmark.circle.fill")
                                            }
                                            .tint(.accentGreen)
                                        }
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.bottom, 80)
                        }
                    }
                }
            }
            .navigationTitle("Tasks")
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
            NavigationView {
                CreateTaskView(projectId: project?.id ?? UUID()) { task in
                    viewModel.addTask(task)
                }
            }
        }
        .sheet(item: $selectedTask) { task in
            NavigationView { TaskDetailView(task: task) }
        }
    }

    func filterChip(label: String, color: Color, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(isSelected ? .white : color)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(isSelected ? color : color.opacity(0.15))
                .cornerRadius(20)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
        }
    }
}

struct TaskCardView: View {
    var task: RenovationTask
    var appState: AppState
    @EnvironmentObject var viewModel: AppViewModel
    @State private var checking = false

    var roomName: String {
        guard let rid = task.roomId else { return "" }
        return viewModel.rooms.first { $0.id == rid }?.name ?? ""
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { checking = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { checking = false }
                    var updated = task
                    updated.status = task.status == .done ? .todo : .done
                    viewModel.updateTask(updated)
                } label: {
                    Image(systemName: task.status == .done ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 22))
                        .foregroundColor(task.status == .done ? .accentGreen : .textMuted)
                        .scaleEffect(checking ? 1.3 : 1.0)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(task.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(task.status == .done ? .textMuted : .textPrimary)
                        .strikethrough(task.status == .done, color: .textMuted)
                    if !roomName.isEmpty {
                        Label(roomName, systemImage: "door.left.hand.open")
                            .font(.system(size: 11))
                            .foregroundColor(.textSecondary)
                    }
                }
                Spacer()
                StatusBadge(text: task.priority.rawValue, color: task.priority.color)
            }

            HStack(spacing: 12) {
                StatusBadge(text: task.status.rawValue, color: task.status.color)
                if let due = task.dueDate {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar").font(.system(size: 11)).foregroundColor(.textMuted)
                        Text(due.formatted(date: .abbreviated, time: .omitted))
                            .font(.system(size: 11)).foregroundColor(.textSecondary)
                    }
                }
                if task.estimatedCost > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "dollarsign.circle").font(.system(size: 11)).foregroundColor(.textMuted)
                        Text("\(appState.currencySymbol)\(Int(task.estimatedCost))").font(.system(size: 11)).foregroundColor(.textSecondary)
                    }
                }
            }

            if !task.checklist.isEmpty {
                let done = task.checklist.filter { $0.isCompleted }.count
                HStack(spacing: 6) {
                    BFProgressBar(progress: Double(done) / Double(task.checklist.count), color: .accentCyan, height: 4)
                    Text("\(done)/\(task.checklist.count)")
                        .font(.system(size: 11)).foregroundColor(.textSecondary)
                }
            }
        }
        .padding(14)
        .cardStyle()
    }
}

// MARK: - Create Task
struct CreateTaskView: View {
    var projectId: UUID
    var existing: RenovationTask? = nil
    var onSave: (RenovationTask) -> Void
    @EnvironmentObject var viewModel: AppViewModel
    @EnvironmentObject var appState: AppState
    @Environment(\.presentationMode) var dismiss

    @State private var title = ""
    @State private var description = ""
    @State private var dueDate: Date = Date()
    @State private var hasDueDate = false
    @State private var priority: TaskPriority = .medium
    @State private var status: TaskStatus = .todo
    @State private var estimatedCost = ""
    @State private var notes = ""
    @State private var selectedRoomId: UUID? = nil
    @State private var checklist: [ChecklistItem] = []
    @State private var newCheckItem = ""
    @State private var showError = false

    var rooms: [Room] { viewModel.rooms.filter { $0.projectId == projectId } }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    BFTextField(placeholder: "Task Title", text: $title, icon: "checklist")

                    // Room picker
                    if !rooms.isEmpty {
                        roomPicker
                    }

                    // Priority
                    pickerSection(title: "Priority") {
                        HStack(spacing: 8) {
                            ForEach(TaskPriority.allCases, id: \.self) { p in
                                Button { priority = p } label: {
                                    Text(p.rawValue)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(priority == p ? .white : p.color)
                                        .padding(.horizontal, 12).padding(.vertical, 8)
                                        .background(priority == p ? p.color : p.color.opacity(0.15))
                                        .cornerRadius(10)
                                }
                            }
                        }
                    }

                    // Status
                    pickerSection(title: "Status") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(TaskStatus.allCases, id: \.self) { s in
                                    Button { status = s } label: {
                                        Text(s.rawValue)
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundColor(status == s ? .white : s.color)
                                            .padding(.horizontal, 12).padding(.vertical, 8)
                                            .background(status == s ? s.color : s.color.opacity(0.15))
                                            .cornerRadius(10)
                                    }
                                }
                            }
                        }
                    }

                    // Due date
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle(isOn: $hasDueDate) {
                            Label("Set Due Date", systemImage: "calendar")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.textPrimary)
                        }
                        .tint(.accentOrange)
                        .padding(14)
                        .background(Color.bgSecondary)
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.borderColor, lineWidth: 1))

                        if hasDueDate {
                            DatePicker("", selection: $dueDate, displayedComponents: .date)
                                .labelsHidden()
                                .colorScheme(.dark)
                                .accentColor(.accentOrange)
                                .padding(14)
                                .background(Color.bgSecondary)
                                .cornerRadius(12)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.borderColor, lineWidth: 1))
                        }
                    }

                    BFTextField(placeholder: "Estimated Cost", text: $estimatedCost, icon: "dollarsign.circle", keyboardType: .decimalPad)

                    // Description
                    BFTextEditor(placeholder: "Description...", text: $description)

                    // Checklist
                    checklistSection

                    BFTextEditor(placeholder: "Notes...", text: $notes)

                    Button(existing == nil ? "Add Task" : "Save Changes") {
                        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { showError = true; return }
                        var task = existing ?? RenovationTask(projectId: projectId, title: title)
                        task.title = title; task.taskDescription = description
                        task.dueDate = hasDueDate ? dueDate : nil
                        task.priority = priority; task.status = status
                        task.estimatedCost = Double(estimatedCost) ?? 0
                        task.notes = notes; task.checklist = checklist
                        task.roomId = selectedRoomId
                        onSave(task)
                        dismiss.wrappedValue.dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .alert("Please enter a task title.", isPresented: $showError) {
                        Button("OK", role: .cancel) {}
                    }

                    Spacer(minLength: 40)
                }
                .padding(20)
            }
        }
        .navigationTitle(existing == nil ? "New Task" : "Edit Task")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") { dismiss.wrappedValue.dismiss() }.foregroundColor(.textSecondary)
            }
        }
        .onAppear { loadExisting() }
    }

    var roomPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Room").font(.system(size: 13, weight: .semibold)).foregroundColor(.textSecondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button {
                        selectedRoomId = nil
                    } label: {
                        Text("Any Room")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(selectedRoomId == nil ? .white : .textSecondary)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(selectedRoomId == nil ? Color.accentCyan : Color.bgSecondary)
                            .cornerRadius(10)
                    }
                    ForEach(rooms) { room in
                        Button { selectedRoomId = room.id } label: {
                            Text(room.name)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(selectedRoomId == room.id ? .white : .textSecondary)
                                .padding(.horizontal, 12).padding(.vertical, 8)
                                .background(selectedRoomId == room.id ? Color.accentCyan : Color.bgSecondary)
                                .cornerRadius(10)
                        }
                    }
                }
            }
        }
    }

    var checklistSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Checklist").font(.system(size: 13, weight: .semibold)).foregroundColor(.textSecondary)

            ForEach($checklist) { $item in
                HStack(spacing: 10) {
                    Button {
                        item.isCompleted.toggle()
                    } label: {
                        Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(item.isCompleted ? .accentGreen : .textMuted)
                    }
                    TextField("", text: $item.title)
                        .placeholder(when: item.title.isEmpty) {
                            Text("Item...").foregroundColor(.textMuted)
                        }
                        .foregroundColor(.textPrimary)
                        .font(.system(size: 14))
                    Spacer()
                    Button {
                        checklist.removeAll { $0.id == item.id }
                    } label: {
                        Image(systemName: "minus.circle").foregroundColor(Color(hex: "EF4444"))
                    }
                }
                .padding(10)
                .background(Color.bgSecondary)
                .cornerRadius(10)
            }

            HStack(spacing: 10) {
                TextField("", text: $newCheckItem)
                    .placeholder(when: newCheckItem.isEmpty) {
                        Text("Add checklist item...").foregroundColor(.textMuted)
                    }
                    .foregroundColor(.textPrimary)
                    .font(.system(size: 14))
                    .padding(10)
                    .background(Color.bgSecondary)
                    .cornerRadius(10)
                Button {
                    guard !newCheckItem.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                    checklist.append(ChecklistItem(title: newCheckItem))
                    newCheckItem = ""
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.accentCyan)
                }
            }
        }
    }

    func pickerSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.system(size: 13, weight: .semibold)).foregroundColor(.textSecondary)
            content()
        }
    }

    func loadExisting() {
        guard let t = existing else { return }
        title = t.title; description = t.taskDescription
        priority = t.priority; status = t.status
        if let due = t.dueDate { hasDueDate = true; dueDate = due }
        if t.estimatedCost > 0 { estimatedCost = String(format: "%.0f", t.estimatedCost) }
        notes = t.notes; checklist = t.checklist; selectedRoomId = t.roomId
    }
}

// MARK: - Task Detail
struct TaskDetailView: View {
    var task: RenovationTask
    @EnvironmentObject var viewModel: AppViewModel
    @EnvironmentObject var appState: AppState
    @State private var showEdit = false
    @State private var localTask: RenovationTask
    @Environment(\.presentationMode) var dismiss

    init(task: RenovationTask) {
        self.task = task
        _localTask = State(initialValue: task)
    }

    var roomName: String {
        guard let rid = localTask.roomId else { return "No room" }
        return viewModel.rooms.first { $0.id == rid }?.name ?? "Unknown"
    }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    // Header card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(localTask.title)
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundColor(.textPrimary)
                                HStack(spacing: 8) {
                                    StatusBadge(text: localTask.status.rawValue, color: localTask.status.color)
                                    StatusBadge(text: localTask.priority.rawValue, color: localTask.priority.color)
                                }
                            }
                            Spacer()
                            Button {
                                var updated = localTask
                                updated.status = localTask.status == .done ? .todo : .done
                                localTask = updated
                                viewModel.updateTask(updated)
                            } label: {
                                Image(systemName: localTask.status == .done ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 32))
                                    .foregroundColor(localTask.status == .done ? .accentGreen : .textMuted)
                            }
                        }

                        Divider().background(Color.borderColor)

                        HStack(spacing: 20) {
                            if let due = localTask.dueDate {
                                detailItem(icon: "calendar", label: "Due", value: due.formatted(date: .abbreviated, time: .omitted), color: .accentOrange)
                            }
                            detailItem(icon: "door.left.hand.open", label: "Room", value: roomName, color: .accentCyan)
                            if localTask.estimatedCost > 0 {
                                detailItem(icon: "dollarsign.circle", label: "Cost", value: "\(appState.currencySymbol)\(Int(localTask.estimatedCost))", color: .accentGreen)
                            }
                        }
                    }
                    .padding(18).cardStyle()

                    // Description
                    if !localTask.taskDescription.isEmpty {
                        sectionCard(title: "Description", icon: "text.alignleft") {
                            Text(localTask.taskDescription)
                                .font(.system(size: 14))
                                .foregroundColor(.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    // Checklist
                    if !localTask.checklist.isEmpty {
                        sectionCard(title: "Checklist", icon: "checklist") {
                            VStack(spacing: 8) {
                                let done = localTask.checklist.filter { $0.isCompleted }.count
                                HStack {
                                    BFProgressBar(progress: Double(done) / Double(localTask.checklist.count), color: .accentCyan)
                                    Text("\(done)/\(localTask.checklist.count)")
                                        .font(.system(size: 12, weight: .bold)).foregroundColor(.accentCyan)
                                        .frame(width: 40)
                                }
                                ForEach($localTask.checklist) { $item in
                                    HStack(spacing: 10) {
                                        Button {
                                            item.isCompleted.toggle()
                                            viewModel.updateTask(localTask)
                                        } label: {
                                            Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                                .foregroundColor(item.isCompleted ? .accentGreen : .textMuted)
                                        }
                                        Text(item.title)
                                            .font(.system(size: 14))
                                            .foregroundColor(item.isCompleted ? .textMuted : .textPrimary)
                                            .strikethrough(item.isCompleted)
                                        Spacer()
                                    }
                                }
                            }
                        }
                    }

                    // Notes
                    if !localTask.notes.isEmpty {
                        sectionCard(title: "Notes", icon: "note.text") {
                            Text(localTask.notes)
                                .font(.system(size: 14))
                                .foregroundColor(.textSecondary)
                        }
                    }

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
        }
        .navigationTitle("Task")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showEdit = true } label: {
                    Image(systemName: "pencil.circle").font(.system(size: 18)).foregroundColor(.accentOrange)
                }
            }
        }
        .sheet(isPresented: $showEdit) {
            NavigationView {
                CreateTaskView(projectId: localTask.projectId, existing: localTask) { updated in
                    localTask = updated
                    viewModel.updateTask(updated)
                }
            }
        }
    }

    func detailItem(icon: String, label: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 14)).foregroundColor(color)
            Text(value).font(.system(size: 13, weight: .bold)).foregroundColor(.textPrimary).lineLimit(1)
            Text(label).font(.system(size: 10)).foregroundColor(.textSecondary)
        }
    }

    func sectionCard<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 13)).foregroundColor(.accentCyan)
                Text(title).font(.system(size: 15, weight: .bold)).foregroundColor(.textPrimary)
            }
            content()
        }
        .padding(16).cardStyle()
    }
}
