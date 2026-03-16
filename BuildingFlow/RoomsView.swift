import SwiftUI

struct RoomsView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @EnvironmentObject var appState: AppState
    @State private var showAdd = false
    @State private var selectedRoom: Room? = nil

    var project: Project? { viewModel.selectedProject }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()

            if let project = project {
                let rooms = viewModel.rooms(for: project)
                if rooms.isEmpty {
                    EmptyStateView(
                        icon: "square.grid.2x2",
                        title: "No Rooms",
                        subtitle: "Add rooms to organize your renovation.",
                        buttonTitle: "Add Room"
                    ) { showAdd = true }
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 14) {
                            ForEach(rooms) { room in
                                RoomCard(room: room, project: project)
                                    .onTapGesture { selectedRoom = room }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 16)
                        .padding(.bottom, 80)
                    }
                }
            } else {
                Text("No active project selected.")
                    .foregroundColor(.textSecondary)
            }
        }
        .navigationTitle("Rooms")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAdd = true } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.accentOrange)
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            if let p = project {
                NavigationView { AddRoomView(projectId: p.id) }
            }
        }
        .sheet(item: $selectedRoom) { room in
            NavigationView { RoomDetailView(room: room) }
        }
    }
}

struct RoomCard: View {
    var room: Room
    var project: Project
    @EnvironmentObject var viewModel: AppViewModel

    var taskCount: Int { viewModel.tasks.filter { $0.roomId == room.id }.count }
    var doneCount: Int { viewModel.tasks.filter { $0.roomId == room.id && $0.status == .done }.count }
    var progress: Double { taskCount > 0 ? Double(doneCount) / Double(taskCount) : room.stage.progress }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(room.name)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.textPrimary)
                    if room.area > 0 {
                        HStack(spacing: 4) {
                            Image(systemName: "square").font(.system(size: 11)).foregroundColor(.textMuted)
                            Text(room.displayArea)
                                .font(.system(size: 13)).foregroundColor(.textSecondary)
                        }
                    }
                }
                Spacer()
                StatusBadge(text: room.stage.rawValue, color: room.stage.color)
            }

            HStack(spacing: 16) {
                HStack(spacing: 4) {
                    Image(systemName: "checklist").font(.system(size: 12)).foregroundColor(.accentCyan)
                    Text("\(taskCount) tasks").font(.system(size: 12)).foregroundColor(.textSecondary)
                }
                if room.length > 0 && room.width > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "ruler").font(.system(size: 12)).foregroundColor(.accentYellow)
                        Text(String(format: "%.1f × %.1f m", room.length, room.width))
                            .font(.system(size: 12)).foregroundColor(.textSecondary)
                    }
                }
                Spacer()
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Stage Progress")
                        .font(.system(size: 11)).foregroundColor(.textSecondary)
                    Spacer()
                    Text("\(Int(progress * 100))%")
                        .font(.system(size: 11, weight: .bold)).foregroundColor(.accentGreen)
                }
                BFProgressBar(progress: progress, color: .accentGreen)
            }
        }
        .padding(16)
        .cardStyle()
    }
}

// MARK: - Add Room
struct AddRoomView: View {
    var projectId: UUID
    var existing: Room? = nil
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.presentationMode) var dismiss

    @State private var name = ""
    @State private var stage: RenovationStage = .planning
    @State private var length = ""
    @State private var width = ""
    @State private var height = ""
    @State private var notes = ""
    @State private var showError = false

    let roomPresets = ["Kitchen", "Bathroom", "Bedroom", "Living Room", "Hallway", "Toilet", "Office", "Storage", "Dining Room", "Garage"]

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Quick presets
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Quick Select")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.textSecondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(roomPresets, id: \.self) { preset in
                                    Button { name = preset } label: {
                                        Text(preset)
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundColor(name == preset ? .white : .textSecondary)
                                            .padding(.horizontal, 12).padding(.vertical, 8)
                                            .background(name == preset ? Color.accentCyan : Color.bgSecondary)
                                            .cornerRadius(10)
                                    }
                                }
                            }
                        }
                    }

                    BFTextField(placeholder: "Room Name", text: $name, icon: "door.left.hand.open")

                    // Stage picker
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Renovation Stage")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.textSecondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(RenovationStage.allCases, id: \.self) { s in
                                    Button { stage = s } label: {
                                        Text(s.rawValue)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(stage == s ? .white : .textSecondary)
                                            .padding(.horizontal, 10).padding(.vertical, 7)
                                            .background(stage == s ? s.color : Color.bgSecondary)
                                            .cornerRadius(8)
                                    }
                                }
                            }
                        }
                    }

                    // Dimensions
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Dimensions (meters)")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.textSecondary)
                        HStack(spacing: 10) {
                            BFTextField(placeholder: "Length", text: $length, icon: "arrow.left.and.right", keyboardType: .decimalPad)
                            BFTextField(placeholder: "Width", text: $width, icon: "arrow.up.and.down", keyboardType: .decimalPad)
                            BFTextField(placeholder: "Height", text: $height, icon: "arrow.up", keyboardType: .decimalPad)
                        }
                        if let l = Double(length), let w = Double(width), l > 0, w > 0 {
                            HStack(spacing: 4) {
                                Image(systemName: "square.fill").font(.system(size: 11)).foregroundColor(.accentCyan)
                                Text(String(format: "Area: %.2f m²", l * w))
                                    .font(.system(size: 13, weight: .medium)).foregroundColor(.accentCyan)
                            }
                        }
                    }

                    BFTextEditor(placeholder: "Notes (optional)", text: $notes)

                    Button(existing == nil ? "Add Room" : "Save Changes") {
                        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { showError = true; return }
                        var room = existing ?? Room(projectId: projectId, name: name)
                        room.name = name; room.stage = stage
                        room.length = Double(length) ?? 0; room.width = Double(width) ?? 0
                        room.height = Double(height) ?? 0; room.notes = notes
                        if existing == nil { viewModel.addRoom(room) } else { viewModel.updateRoom(room) }
                        dismiss.wrappedValue.dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .alert("Please enter a room name.", isPresented: $showError) {
                        Button("OK", role: .cancel) {}
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle(existing == nil ? "Add Room" : "Edit Room")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") { dismiss.wrappedValue.dismiss() }.foregroundColor(.textSecondary)
            }
        }
        .onAppear {
            if let r = existing {
                name = r.name; stage = r.stage
                if r.length > 0 { length = String(format: "%.2f", r.length) }
                if r.width > 0 { width = String(format: "%.2f", r.width) }
                if r.height > 0 { height = String(format: "%.2f", r.height) }
                notes = r.notes
            }
        }
    }
}

// MARK: - Room Detail
struct RoomDetailView: View {
    var room: Room
    @EnvironmentObject var viewModel: AppViewModel
    @EnvironmentObject var appState: AppState
    @State private var showEdit = false
    @State private var showDeleteAlert = false
    @Environment(\.presentationMode) var dismiss

    var tasks: [RenovationTask] { viewModel.tasks.filter { $0.roomId == room.id } }
    var materials: [Material] { viewModel.materials.filter { $0.roomId == room.id } }
    var expenses: [BudgetEntry] { viewModel.budgetEntries.filter { $0.roomId == room.id } }
    var measurements: [RoomMeasurement] { viewModel.measurements.filter { $0.roomId == room.id } }

    var totalCost: Double { expenses.reduce(0) { $0 + $1.amount } }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Room header
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(room.name)
                                    .font(.system(size: 24, weight: .bold)).foregroundColor(.textPrimary)
                                StatusBadge(text: room.stage.rawValue, color: room.stage.color)
                            }
                            Spacer()
                        }

                        if room.area > 0 {
                            HStack(spacing: 20) {
                                dimensionItem(label: "Area", value: room.displayArea, icon: "square")
                                if room.height > 0 {
                                    dimensionItem(label: "Volume", value: String(format: "%.1f m³", room.volume), icon: "cube")
                                }
                                if room.length > 0 {
                                    dimensionItem(label: "Size", value: String(format: "%.1f×%.1f m", room.length, room.width), icon: "ruler")
                                }
                            }
                        }

                        BFProgressBar(progress: room.stage.progress, color: room.stage.color, height: 8)
                    }
                    .padding(18).cardStyle()

                    // Stats row
                    HStack(spacing: 12) {
                        StatCard(title: "Tasks", value: "\(tasks.count)", icon: "checklist", color: .accentCyan)
                        StatCard(title: "Materials", value: "\(materials.count)", icon: "cube.box", color: .accentOrange)
                        StatCard(title: "Spent", value: "\(appState.currencySymbol)\(Int(totalCost))", icon: "creditcard", color: .accentGreen)
                    }

                    // Tasks
                    if !tasks.isEmpty {
                        roomSection(title: "Tasks", icon: "checklist", color: .accentCyan) {
                            ForEach(tasks) { task in
                                HStack(spacing: 10) {
                                    Image(systemName: task.status.icon).foregroundColor(task.status.color)
                                    Text(task.title).font(.system(size: 14, weight: .medium)).foregroundColor(.textPrimary)
                                    Spacer()
                                    StatusBadge(text: task.priority.rawValue, color: task.priority.color)
                                }
                                .padding(12)
                                .background(Color.bgSecondary)
                                .cornerRadius(10)
                            }
                        }
                    }

                    // Materials
                    if !materials.isEmpty {
                        roomSection(title: "Materials", icon: "cube.box", color: .accentOrange) {
                            ForEach(materials) { mat in
                                HStack(spacing: 10) {
                                    Image(systemName: mat.category.icon).foregroundColor(mat.category.color).frame(width: 20)
                                    Text(mat.name).font(.system(size: 14, weight: .medium)).foregroundColor(.textPrimary)
                                    Spacer()
                                    Text("\(String(format: "%.0f", mat.quantity)) \(mat.unit)")
                                        .font(.system(size: 12)).foregroundColor(.textSecondary)
                                }
                                .padding(12)
                                .background(Color.bgSecondary)
                                .cornerRadius(10)
                            }
                        }
                    }

                    // Measurements
                    if !measurements.isEmpty {
                        roomSection(title: "Measurements", icon: "ruler", color: .accentGreen) {
                            ForEach(measurements) { m in
                                HStack {
                                    Text(m.label.isEmpty ? m.type.rawValue : m.label)
                                        .font(.system(size: 14, weight: .medium)).foregroundColor(.textPrimary)
                                    Spacer()
                                    Text(m.displayValue)
                                        .font(.system(size: 14, weight: .bold)).foregroundColor(.accentGreen)
                                }
                                .padding(12)
                                .background(Color.bgSecondary)
                                .cornerRadius(10)
                            }
                        }
                    }

                    // Notes
                    if !room.notes.isEmpty {
                        roomSection(title: "Notes", icon: "note.text", color: .textSecondary) {
                            Text(room.notes)
                                .font(.system(size: 14))
                                .foregroundColor(.textSecondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(Color.bgSecondary)
                                .cornerRadius(10)
                        }
                    }

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
        }
        .navigationTitle(room.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button { showEdit = true } label: { Label("Edit Room", systemImage: "pencil") }
                    Divider()
                    Button(role: .destructive) { showDeleteAlert = true } label: { Label("Delete Room", systemImage: "trash") }
                } label: {
                    Image(systemName: "ellipsis.circle").font(.system(size: 18)).foregroundColor(.textSecondary)
                }
            }
        }
        .sheet(isPresented: $showEdit) {
            NavigationView { AddRoomView(projectId: room.projectId, existing: room) }
        }
        .alert("Delete Room", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                viewModel.deleteRoom(room)
                dismiss.wrappedValue.dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: { Text("This will delete '\(room.name)' and remove it from tasks.") }
    }

    func dimensionItem(label: String, value: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 12)).foregroundColor(.textMuted)
            VStack(alignment: .leading, spacing: 1) {
                Text(value).font(.system(size: 13, weight: .bold)).foregroundColor(.textPrimary)
                Text(label).font(.system(size: 10)).foregroundColor(.textSecondary)
            }
        }
    }

    func roomSection<Content: View>(title: String, icon: String, color: Color, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 14, weight: .semibold)).foregroundColor(color)
                Text(title).font(.system(size: 15, weight: .bold)).foregroundColor(.textPrimary)
            }
            VStack(spacing: 8) { content() }
        }
    }
}
