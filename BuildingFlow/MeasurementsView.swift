import SwiftUI

struct MeasurementsView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showAdd = false
    @State private var editMeasurement: RoomMeasurement? = nil
    @State private var filterType: MeasurementType? = nil

    var project: Project? { viewModel.selectedProject }

    var measurements: [RoomMeasurement] {
        guard let p = project else { return [] }
        var list = viewModel.measurements(for: p)
        if let t = filterType { list = list.filter { $0.type == t } }
        return list.sorted { $0.createdAt > $1.createdAt }
    }

    var groupedByRoom: [(String, [RoomMeasurement])] {
        var dict: [String: [RoomMeasurement]] = [:]
        for m in measurements {
            let key = m.roomName.isEmpty ? "General" : m.roomName
            dict[key, default: []].append(m)
        }
        return dict.sorted { $0.key < $1.key }
    }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                // Filter
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterChip(label: "All", icon: "ruler", color: .textSecondary, isSelected: filterType == nil) { filterType = nil }
                        ForEach(MeasurementType.allCases, id: \.self) { t in
                            filterChip(label: t.rawValue, icon: t.icon, color: .accentGreen, isSelected: filterType == t) {
                                filterType = filterType == t ? nil : t
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                }

                if measurements.isEmpty {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "ruler").font(.system(size: 44, weight: .light)).foregroundColor(.textMuted)
                        Text("No measurements").font(.system(size: 18, weight: .semibold)).foregroundColor(.textPrimary)
                        Button("Add Measurement") { showAdd = true }
                            .buttonStyle(PrimaryButtonStyle(color: .accentGreen))
                            .frame(maxWidth: 220)
                    }
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 20) {
                            ForEach(groupedByRoom, id: \.0) { roomName, items in
                                roomGroup(name: roomName, items: items)
                            }
                            Spacer(minLength: 80)
                        }
                        .padding(.horizontal, 20)
                    }
                }
            }
        }
        .navigationTitle("Measurements")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAdd = true } label: {
                    Image(systemName: "plus.circle.fill").font(.system(size: 22)).foregroundColor(.accentGreen)
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            NavigationView {
                AddMeasurementView(project: project!)
            }
        }
        .sheet(item: $editMeasurement) { m in
            NavigationView {
                AddMeasurementView(project: project!, existing: m)
            }
        }
    }

    func roomGroup(name: String, items: [RoomMeasurement]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "door.left.hand.open").font(.system(size: 14)).foregroundColor(.accentCyan)
                Text(name).font(.system(size: 16, weight: .bold)).foregroundColor(.textPrimary)
            }

            VStack(spacing: 8) {
                ForEach(items) { m in
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.accentGreen.opacity(0.12))
                                .frame(width: 36, height: 36)
                            Image(systemName: m.type.icon)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.accentGreen)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(m.label.isEmpty ? m.type.rawValue : m.label)
                                .font(.system(size: 14, weight: .semibold)).foregroundColor(.textPrimary)
                            Text(m.type.rawValue).font(.system(size: 11)).foregroundColor(.textSecondary)
                        }
                        Spacer()
                        Text(m.displayValue)
                            .font(.system(size: 16, weight: .bold)).foregroundColor(.accentGreen)
                        Button {
                            viewModel.deleteMeasurement(m)
                        } label: {
                            Image(systemName: "trash").font(.system(size: 13)).foregroundColor(Color(hex: "EF4444").opacity(0.7))
                        }
                    }
                    .padding(12)
                    .cardStyle()
                    .onTapGesture { editMeasurement = m }
                }
            }
        }
    }

    func filterChip(label: String, icon: String, color: Color, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 11))
                Text(label).font(.system(size: 12, weight: .semibold))
            }
            .foregroundColor(isSelected ? .white : color)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(isSelected ? color : color.opacity(0.15))
            .cornerRadius(20)
        }
    }
}

// MARK: - Add Measurement
struct AddMeasurementView: View {
    var project: Project
    var existing: RoomMeasurement? = nil
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.presentationMode) var dismiss

    @State private var label = ""
    @State private var type: MeasurementType = .wallWidth
    @State private var value = ""
    @State private var roomName = ""
    @State private var notes = ""
    @State private var showError = false

    var rooms: [Room] { viewModel.rooms.filter { $0.projectId == project.id } }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    BFTextField(placeholder: "Label (e.g. North Wall)", text: $label, icon: "tag")

                    // Type
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Measurement Type").font(.system(size: 13, weight: .semibold)).foregroundColor(.textSecondary)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                            ForEach(MeasurementType.allCases, id: \.self) { t in
                                Button { type = t } label: {
                                    VStack(spacing: 4) {
                                        Image(systemName: t.icon).font(.system(size: 16))
                                        Text(t.rawValue).font(.system(size: 11, weight: .medium)).lineLimit(1).minimumScaleFactor(0.8)
                                    }
                                    .foregroundColor(type == t ? .white : .accentGreen)
                                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                                    .background(type == t ? Color.accentGreen : Color.accentGreen.opacity(0.1))
                                    .cornerRadius(10)
                                }
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        BFTextField(placeholder: "Value", text: $value, icon: "number.circle", keyboardType: .decimalPad)
                        Text(type.unit)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.accentGreen)
                            .padding(14)
                            .background(Color.bgSecondary)
                            .cornerRadius(12)
                    }

                    // Room selector
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Room").font(.system(size: 13, weight: .semibold)).foregroundColor(.textSecondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                Button { roomName = "" } label: {
                                    Text("General")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(roomName.isEmpty ? .white : .textSecondary)
                                        .padding(.horizontal, 12).padding(.vertical, 8)
                                        .background(roomName.isEmpty ? Color.accentGreen : Color.bgSecondary)
                                        .cornerRadius(10)
                                }
                                ForEach(rooms) { room in
                                    Button { roomName = room.name } label: {
                                        Text(room.name)
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundColor(roomName == room.name ? .white : .textSecondary)
                                            .padding(.horizontal, 12).padding(.vertical, 8)
                                            .background(roomName == room.name ? Color.accentGreen : Color.bgSecondary)
                                            .cornerRadius(10)
                                    }
                                }
                            }
                        }
                    }

                    BFTextEditor(placeholder: "Notes...", text: $notes)

                    Button(existing == nil ? "Save Measurement" : "Update") {
                        guard !value.trimmingCharacters(in: .whitespaces).isEmpty, let v = Double(value), v > 0 else { showError = true; return }
                        var m = existing ?? RoomMeasurement(projectId: project.id)
                        m.label = label; m.type = type; m.value = v; m.roomName = roomName; m.notes = notes
                        if existing == nil { viewModel.addMeasurement(m) } else { viewModel.updateMeasurement(m) }
                        dismiss.wrappedValue.dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle(color: .accentGreen))
                    .alert("Please enter a valid value greater than 0.", isPresented: $showError) {
                        Button("OK", role: .cancel) {}
                    }

                    Spacer(minLength: 40)
                }
                .padding(20)
            }
        }
        .navigationTitle(existing == nil ? "Add Measurement" : "Edit Measurement")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") { dismiss.wrappedValue.dismiss() }.foregroundColor(.textSecondary)
            }
        }
        .onAppear {
            if let m = existing {
                label = m.label; type = m.type
                value = String(format: "%.2f", m.value)
                roomName = m.roomName; notes = m.notes
            }
        }
    }
}
