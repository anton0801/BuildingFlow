import SwiftUI

struct ScheduleView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var selectedDate = Date()
    @State private var viewMode = 0 // 0=Day, 1=Week, 2=Month
    @State private var showAdd = false
    @State private var editEvent: ScheduleEvent? = nil

    var project: Project? { viewModel.selectedProject }

    var allEvents: [ScheduleEvent] {
        guard let p = project else { return [] }
        return viewModel.scheduleEvents(for: p) + tasksAsEvents(p) + deliveriesAsEvents(p)
    }

    func tasksAsEvents(_ p: Project) -> [ScheduleEvent] {
        viewModel.tasks(for: p).compactMap { task in
            guard let due = task.dueDate else { return nil }
            return ScheduleEvent(projectId: p.id, title: task.title, date: due, type: .task, notes: task.taskDescription)
        }
    }

    func deliveriesAsEvents(_ p: Project) -> [ScheduleEvent] {
        viewModel.materials(for: p).compactMap { mat in
            guard let nd = mat.neededByDate else { return nil }
            return ScheduleEvent(projectId: p.id, title: "\(mat.name) delivery", date: nd, type: .delivery)
        }
    }

    func eventsFor(date: Date) -> [ScheduleEvent] {
        let cal = Calendar.current
        return allEvents.filter { cal.isDate($0.date, inSameDayAs: date) }
    }

    var weekDays: [Date] {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: selectedDate))!
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }

    var currentMonthDays: [Date?] {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month], from: selectedDate)
        guard let firstDay = cal.date(from: comps) else { return [] }
        let weekday = cal.component(.weekday, from: firstDay) - 1
        let range = cal.range(of: .day, in: .month, for: firstDay)!
        var days: [Date?] = Array(repeating: nil, count: weekday)
        for i in 0..<range.count {
            if let d = cal.date(byAdding: .day, value: i, to: firstDay) { days.append(d) }
        }
        return days
    }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            VStack(spacing: 0) {
                // Mode picker
                Picker("View", selection: $viewMode) {
                    Text("Day").tag(0)
                    Text("Week").tag(1)
                    Text("Month").tag(2)
                }
                .pickerStyle(SegmentedPickerStyle())
                .colorScheme(.dark)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)

                if viewMode == 0 {
                    dayView
                } else if viewMode == 1 {
                    weekView
                } else {
                    monthView
                }
            }
        }
        .navigationTitle("Schedule")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAdd = true } label: {
                    Image(systemName: "plus.circle.fill").font(.system(size: 22)).foregroundColor(.accentOrange)
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            NavigationView {
                AddScheduleEventView(projectId: project?.id ?? UUID(), defaultDate: selectedDate) { event in
                    viewModel.addScheduleEvent(event)
                }
            }
        }
        .sheet(item: $editEvent) { event in
            NavigationView {
                AddScheduleEventView(projectId: event.projectId, existing: event) { updated in
                    viewModel.updateScheduleEvent(updated)
                }
            }
        }
    }

    var dayView: some View {
        VStack(spacing: 0) {
            // Date nav
            HStack(spacing: 20) {
                Button {
                    selectedDate = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate)!
                } label: {
                    Image(systemName: "chevron.left").font(.system(size: 16)).foregroundColor(.accentCyan)
                }
                Spacer()
                Text(selectedDate.formatted(date: .complete, time: .omitted))
                    .font(.system(size: 15, weight: .semibold)).foregroundColor(.textPrimary)
                Spacer()
                Button {
                    selectedDate = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate)!
                } label: {
                    Image(systemName: "chevron.right").font(.system(size: 16)).foregroundColor(.accentCyan)
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 10)

            let events = eventsFor(date: selectedDate)
            ScrollView(showsIndicators: false) {
                if events.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "calendar.badge.plus").font(.system(size: 44, weight: .light)).foregroundColor(.textMuted)
                        Text("No events today").font(.system(size: 16, weight: .semibold)).foregroundColor(.textPrimary)
                        Button("Add Event") { showAdd = true }
                            .buttonStyle(PrimaryButtonStyle(color: .accentOrange))
                            .frame(maxWidth: 200)
                    }
                    .padding(.top, 60)
                } else {
                    VStack(spacing: 10) {
                        ForEach(events) { event in
                            EventCard(event: event)
                                .onTapGesture { editEvent = event }
                        }
                    }
                    .padding(.horizontal, 20)
                }
                Spacer(minLength: 80)
            }
        }
    }

    var weekView: some View {
        VStack(spacing: 0) {
            // Week days header
            HStack(spacing: 0) {
                Button {
                    selectedDate = Calendar.current.date(byAdding: .weekOfYear, value: -1, to: selectedDate)!
                } label: {
                    Image(systemName: "chevron.left").font(.system(size: 14)).foregroundColor(.accentCyan).padding(8)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(weekDays, id: \.self) { day in
                            let events = eventsFor(date: day)
                            let isToday = Calendar.current.isDateInToday(day)
                            let isSelected = Calendar.current.isDate(day, inSameDayAs: selectedDate)
                            Button { selectedDate = day } label: {
                                VStack(spacing: 4) {
                                    Text(day.formatted(.dateTime.weekday(.abbreviated)))
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundColor(isSelected ? .white : .textSecondary)
                                    Text(day.formatted(.dateTime.day()))
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(isSelected ? .white : isToday ? .accentOrange : .textPrimary)
                                    if !events.isEmpty {
                                        Circle().fill(isSelected ? Color.white : Color.accentOrange).frame(width: 5, height: 5)
                                    } else {
                                        Circle().fill(Color.clear).frame(width: 5, height: 5)
                                    }
                                }
                                .frame(width: 40)
                                .padding(.vertical, 8)
                                .background(isSelected ? Color.accentOrange : Color.clear)
                                .cornerRadius(12)
                            }
                        }
                    }
                    .padding(.horizontal, 4)
                }
                Button {
                    selectedDate = Calendar.current.date(byAdding: .weekOfYear, value: 1, to: selectedDate)!
                } label: {
                    Image(systemName: "chevron.right").font(.system(size: 14)).foregroundColor(.accentCyan).padding(8)
                }
            }
            .padding(.horizontal, 8).padding(.bottom, 8)

            let events = eventsFor(date: selectedDate)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    ForEach(events) { event in
                        EventCard(event: event).onTapGesture { editEvent = event }
                    }
                    if events.isEmpty {
                        Text("No events").font(.system(size: 14)).foregroundColor(.textMuted).padding(.top, 40)
                    }
                }
                .padding(.horizontal, 20)
                Spacer(minLength: 80)
            }
        }
    }

    var monthView: some View {
        VStack(spacing: 0) {
            // Month nav
            HStack {
                Button {
                    selectedDate = Calendar.current.date(byAdding: .month, value: -1, to: selectedDate)!
                } label: {
                    Image(systemName: "chevron.left").foregroundColor(.accentCyan)
                }
                Spacer()
                Text(selectedDate.formatted(.dateTime.month(.wide).year()))
                    .font(.system(size: 16, weight: .bold)).foregroundColor(.textPrimary)
                Spacer()
                Button {
                    selectedDate = Calendar.current.date(byAdding: .month, value: 1, to: selectedDate)!
                } label: {
                    Image(systemName: "chevron.right").foregroundColor(.accentCyan)
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 10)

            // Weekday headers
            HStack {
                ForEach(["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"], id: \.self) { d in
                    Text(d).font(.system(size: 11, weight: .medium)).foregroundColor(.textSecondary).frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 12).padding(.bottom, 4)

            // Days grid
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                ForEach(Array(currentMonthDays.enumerated()), id: \.offset) { _, day in
                    if let d = day {
                        let events = eventsFor(date: d)
                        let isToday = Calendar.current.isDateInToday(d)
                        let isSel = Calendar.current.isDate(d, inSameDayAs: selectedDate)
                        Button { selectedDate = d } label: {
                            VStack(spacing: 2) {
                                Text(d.formatted(.dateTime.day()))
                                    .font(.system(size: 13, weight: isSel || isToday ? .bold : .regular))
                                    .foregroundColor(isSel ? .white : isToday ? .accentOrange : .textPrimary)
                                if !events.isEmpty {
                                    HStack(spacing: 2) {
                                        ForEach(events.prefix(3)) { e in
                                            Circle().fill(e.type.color).frame(width: 4, height: 4)
                                        }
                                    }
                                } else {
                                    Circle().fill(Color.clear).frame(width: 4, height: 4)
                                }
                            }
                            .frame(height: 44)
                            .background(isSel ? Color.accentOrange : isToday ? Color.accentOrange.opacity(0.15) : Color.clear)
                            .cornerRadius(10)
                        }
                    } else {
                        Color.clear.frame(height: 44)
                    }
                }
            }
            .padding(.horizontal, 12)

            Divider().background(Color.borderColor).padding(.vertical, 8)

            let events = eventsFor(date: selectedDate)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 8) {
                    ForEach(events) { event in
                        EventCard(event: event).onTapGesture { editEvent = event }
                    }
                    if events.isEmpty {
                        Text("No events on this day").font(.system(size: 13)).foregroundColor(.textMuted)
                    }
                }
                .padding(.horizontal, 20)
                Spacer(minLength: 80)
            }
        }
    }
}

struct EventCard: View {
    var event: ScheduleEvent

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(event.type.color)
                .frame(width: 4)
                .frame(height: 50)

            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.system(size: 14, weight: .semibold)).foregroundColor(.textPrimary)
                HStack(spacing: 8) {
                    StatusBadge(text: event.type.rawValue, color: event.type.color)
                    Text(event.date.formatted(date: .abbreviated, time: .shortened))
                        .font(.system(size: 11)).foregroundColor(.textSecondary)
                }
            }
            Spacer()
            Image(systemName: event.type.icon)
                .font(.system(size: 16)).foregroundColor(event.type.color)
        }
        .padding(14)
        .cardStyle()
    }
}

// MARK: - Add Event
struct AddScheduleEventView: View {
    var projectId: UUID
    var defaultDate: Date = Date()
    var existing: ScheduleEvent? = nil
    var onSave: (ScheduleEvent) -> Void
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.presentationMode) var dismiss

    @State private var title = ""
    @State private var date = Date()
    @State private var type: ScheduleEventType = .task
    @State private var notes = ""
    @State private var showError = false

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    BFTextField(placeholder: "Event Title", text: $title, icon: "calendar")

                    // Type
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Type").font(.system(size: 13, weight: .semibold)).foregroundColor(.textSecondary)
                        HStack(spacing: 8) {
                            ForEach(ScheduleEventType.allCases, id: \.self) { t in
                                Button { type = t } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: t.icon).font(.system(size: 12))
                                        Text(t.rawValue).font(.system(size: 12, weight: .medium))
                                    }
                                    .foregroundColor(type == t ? .white : t.color)
                                    .padding(.horizontal, 10).padding(.vertical, 8)
                                    .background(type == t ? t.color : t.color.opacity(0.15))
                                    .cornerRadius(10)
                                }
                            }
                        }
                    }

                    // Date picker
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Date & Time").font(.system(size: 13, weight: .semibold)).foregroundColor(.textSecondary)
                        DatePicker("", selection: $date, displayedComponents: [.date, .hourAndMinute])
                            .labelsHidden().colorScheme(.dark).accentColor(.accentOrange)
                            .padding(14).background(Color.bgSecondary).cornerRadius(12)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.borderColor, lineWidth: 1))
                    }

                    BFTextEditor(placeholder: "Notes...", text: $notes)

                    Button(existing == nil ? "Add Event" : "Save Changes") {
                        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { showError = true; return }
                        var event = existing ?? ScheduleEvent(projectId: projectId, title: title, date: date)
                        event.title = title; event.date = date; event.type = type; event.notes = notes
                        onSave(event)
                        dismiss.wrappedValue.dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle(color: .accentOrange))
                    .alert("Please enter an event title.", isPresented: $showError) {
                        Button("OK", role: .cancel) {}
                    }

                    Spacer(minLength: 40)
                }
                .padding(20)
            }
        }
        .navigationTitle(existing == nil ? "Add Event" : "Edit Event")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") { dismiss.wrappedValue.dismiss() }.foregroundColor(.textSecondary)
            }
        }
        .onAppear {
            date = defaultDate
            if let e = existing { title = e.title; date = e.date; type = e.type; notes = e.notes }
        }
    }
}
