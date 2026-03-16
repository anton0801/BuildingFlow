import SwiftUI
import Foundation
import UserNotifications

// MARK: - App State (EnvironmentObject)
class AppState: ObservableObject {
    @AppStorage("selectedTheme") var selectedTheme: String = "dark"
    @AppStorage("currency") var currency: String = "USD"
    @AppStorage("unitSystem") var unitSystem: String = "metric"
    @AppStorage("notificationsEnabled") var notificationsEnabled: Bool = false
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false
    @AppStorage("selectedProjectId") var selectedProjectIdString: String = ""

    var colorScheme: ColorScheme? {
        switch selectedTheme {
        case "dark": return .dark
        case "light": return .light
        default: return nil
        }
    }

    var currencySymbol: String {
        switch currency {
        case "USD": return "$"
        case "EUR": return "€"
        case "GBP": return "£"
        case "RUB": return "₽"
        case "CNY": return "¥"
        default: return "$"
        }
    }

    var unitLabel: String { unitSystem == "metric" ? "m" : "ft" }
    var areaLabel: String { unitSystem == "metric" ? "m²" : "ft²" }
}

// MARK: - Main ViewModel
class AppViewModel: ObservableObject {

    // MARK: - Data
    @Published var projects: [Project] = []
    @Published var tasks: [RenovationTask] = []
    @Published var rooms: [Room] = []
    @Published var materials: [Material] = []
    @Published var shoppingItems: [ShoppingItem] = []
    @Published var budgetEntries: [BudgetEntry] = []
    @Published var measurements: [RoomMeasurement] = []
    @Published var photos: [RenovationPhoto] = []
    @Published var contractors: [Contractor] = []
    @Published var scheduleEvents: [ScheduleEvent] = []

    @Published var selectedProjectId: UUID? = nil

    var selectedProject: Project? {
        guard let id = selectedProjectId else { return projects.first }
        return projects.first { $0.id == id }
    }

    // MARK: - Init
    init() {
        loadAll()
        if projects.isEmpty { seedSampleData() }
        if selectedProjectId == nil { selectedProjectId = projects.first?.id }
    }

    // MARK: - Computed Helpers

    func tasks(for project: Project) -> [RenovationTask] {
        tasks.filter { $0.projectId == project.id }
    }

    func rooms(for project: Project) -> [Room] {
        rooms.filter { $0.projectId == project.id }
    }

    func materials(for project: Project) -> [Material] {
        materials.filter { $0.projectId == project.id }
    }

    func shoppingItems(for project: Project) -> [ShoppingItem] {
        shoppingItems.filter { $0.projectId == project.id }
    }

    func budgetEntries(for project: Project) -> [BudgetEntry] {
        budgetEntries.filter { $0.projectId == project.id }
    }

    func measurements(for project: Project) -> [RoomMeasurement] {
        measurements.filter { $0.projectId == project.id }
    }

    func photos(for project: Project) -> [RenovationPhoto] {
        photos.filter { $0.projectId == project.id }
    }

    func contractors(for project: Project) -> [Contractor] {
        contractors.filter { $0.projectId == project.id }
    }

    func scheduleEvents(for project: Project) -> [ScheduleEvent] {
        scheduleEvents.filter { $0.projectId == project.id }
    }

    func completionPercentage(for project: Project) -> Double {
        let t = tasks(for: project)
        guard !t.isEmpty else { return 0 }
        let done = t.filter { $0.status == .done }.count
        return Double(done) / Double(t.count)
    }

    func totalSpent(for project: Project) -> Double {
        budgetEntries(for: project).reduce(0) { $0 + $1.amount }
    }

    func todayTasks(for project: Project) -> [RenovationTask] {
        let today = Calendar.current.startOfDay(for: Date())
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!
        return tasks(for: project).filter { task in
            guard let due = task.dueDate else { return false }
            return due >= today && due < tomorrow && task.status != .done
        }
    }

    // MARK: - Projects CRUD

    func addProject(_ project: Project) {
        projects.insert(project, at: 0)
        if selectedProjectId == nil { selectedProjectId = project.id }
        save(projects, key: "bf_projects")
    }

    func updateProject(_ project: Project) {
        if let idx = projects.firstIndex(where: { $0.id == project.id }) {
            projects[idx] = project
            save(projects, key: "bf_projects")
        }
    }

    func deleteProject(_ project: Project) {
        projects.removeAll { $0.id == project.id }
        tasks.removeAll { $0.projectId == project.id }
        rooms.removeAll { $0.projectId == project.id }
        materials.removeAll { $0.projectId == project.id }
        shoppingItems.removeAll { $0.projectId == project.id }
        budgetEntries.removeAll { $0.projectId == project.id }
        measurements.removeAll { $0.projectId == project.id }
        photos.removeAll { $0.projectId == project.id }
        contractors.removeAll { $0.projectId == project.id }
        scheduleEvents.removeAll { $0.projectId == project.id }
        if selectedProjectId == project.id { selectedProjectId = projects.first?.id }
        saveAll()
    }

    // MARK: - Tasks CRUD

    func addTask(_ task: RenovationTask) {
        tasks.insert(task, at: 0)
        save(tasks, key: "bf_tasks")
    }

    func updateTask(_ task: RenovationTask) {
        if let idx = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[idx] = task
            save(tasks, key: "bf_tasks")
        }
    }

    func deleteTask(_ task: RenovationTask) {
        tasks.removeAll { $0.id == task.id }
        save(tasks, key: "bf_tasks")
    }

    // MARK: - Rooms CRUD

    func addRoom(_ room: Room) {
        rooms.append(room)
        save(rooms, key: "bf_rooms")
    }

    func updateRoom(_ room: Room) {
        if let idx = rooms.firstIndex(where: { $0.id == room.id }) {
            rooms[idx] = room
            save(rooms, key: "bf_rooms")
        }
    }

    func deleteRoom(_ room: Room) {
        rooms.removeAll { $0.id == room.id }
        tasks.indices.forEach { tasks[$0].roomId = tasks[$0].roomId == room.id ? nil : tasks[$0].roomId }
        save(rooms, key: "bf_rooms")
        save(tasks, key: "bf_tasks")
    }

    // MARK: - Materials CRUD

    func addMaterial(_ m: Material) {
        materials.insert(m, at: 0)
        save(materials, key: "bf_materials")
    }

    func updateMaterial(_ m: Material) {
        if let idx = materials.firstIndex(where: { $0.id == m.id }) {
            materials[idx] = m
            save(materials, key: "bf_materials")
        }
    }

    func deleteMaterial(_ m: Material) {
        materials.removeAll { $0.id == m.id }
        save(materials, key: "bf_materials")
    }

    // MARK: - Shopping CRUD

    func addShoppingItem(_ item: ShoppingItem) {
        shoppingItems.insert(item, at: 0)
        save(shoppingItems, key: "bf_shopping")
    }

    func updateShoppingItem(_ item: ShoppingItem) {
        if let idx = shoppingItems.firstIndex(where: { $0.id == item.id }) {
            shoppingItems[idx] = item
            save(shoppingItems, key: "bf_shopping")
        }
    }

    func deleteShoppingItem(_ item: ShoppingItem) {
        shoppingItems.removeAll { $0.id == item.id }
        save(shoppingItems, key: "bf_shopping")
    }

    // MARK: - Budget CRUD

    func addBudgetEntry(_ entry: BudgetEntry) {
        budgetEntries.insert(entry, at: 0)
        save(budgetEntries, key: "bf_budget")
    }

    func updateBudgetEntry(_ entry: BudgetEntry) {
        if let idx = budgetEntries.firstIndex(where: { $0.id == entry.id }) {
            budgetEntries[idx] = entry
            save(budgetEntries, key: "bf_budget")
        }
    }

    func deleteBudgetEntry(_ entry: BudgetEntry) {
        budgetEntries.removeAll { $0.id == entry.id }
        save(budgetEntries, key: "bf_budget")
    }

    // MARK: - Measurements CRUD

    func addMeasurement(_ m: RoomMeasurement) {
        measurements.insert(m, at: 0)
        save(measurements, key: "bf_measurements")
    }

    func updateMeasurement(_ m: RoomMeasurement) {
        if let idx = measurements.firstIndex(where: { $0.id == m.id }) {
            measurements[idx] = m
            save(measurements, key: "bf_measurements")
        }
    }

    func deleteMeasurement(_ m: RoomMeasurement) {
        measurements.removeAll { $0.id == m.id }
        save(measurements, key: "bf_measurements")
    }

    // MARK: - Photos CRUD

    func addPhoto(_ p: RenovationPhoto) {
        photos.insert(p, at: 0)
        save(photos, key: "bf_photos")
    }

    func deletePhoto(_ p: RenovationPhoto) {
        photos.removeAll { $0.id == p.id }
        save(photos, key: "bf_photos")
    }

    // MARK: - Contractors CRUD

    func addContractor(_ c: Contractor) {
        contractors.append(c)
        save(contractors, key: "bf_contractors")
    }

    func updateContractor(_ c: Contractor) {
        if let idx = contractors.firstIndex(where: { $0.id == c.id }) {
            contractors[idx] = c
            save(contractors, key: "bf_contractors")
        }
    }

    func deleteContractor(_ c: Contractor) {
        contractors.removeAll { $0.id == c.id }
        save(contractors, key: "bf_contractors")
    }

    // MARK: - Schedule CRUD

    func addScheduleEvent(_ e: ScheduleEvent) {
        scheduleEvents.append(e)
        save(scheduleEvents, key: "bf_schedule")
    }

    func updateScheduleEvent(_ e: ScheduleEvent) {
        if let idx = scheduleEvents.firstIndex(where: { $0.id == e.id }) {
            scheduleEvents[idx] = e
            save(scheduleEvents, key: "bf_schedule")
        }
    }

    func deleteScheduleEvent(_ e: ScheduleEvent) {
        scheduleEvents.removeAll { $0.id == e.id }
        save(scheduleEvents, key: "bf_schedule")
    }

    // MARK: - Notifications

    func requestNotificationPermission(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async { completion(granted) }
        }
    }

    func scheduleTaskReminder(for task: RenovationTask) {
        guard let due = task.dueDate else { return }
        let content = UNMutableNotificationContent()
        content.title = "Task Due Tomorrow"
        content.body = task.title
        content.sound = .default

        let reminderDate = Calendar.current.date(byAdding: .day, value: -1, to: due) ?? due
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminderDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: "task_\(task.id.uuidString)", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }

    func cancelTaskReminder(for task: RenovationTask) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["task_\(task.id.uuidString)"])
    }

    func cancelAllNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    // MARK: - Persistence

    private func save<T: Codable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load<T: Codable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    func saveAll() {
        save(projects, key: "bf_projects")
        save(tasks, key: "bf_tasks")
        save(rooms, key: "bf_rooms")
        save(materials, key: "bf_materials")
        save(shoppingItems, key: "bf_shopping")
        save(budgetEntries, key: "bf_budget")
        save(measurements, key: "bf_measurements")
        save(photos, key: "bf_photos")
        save(contractors, key: "bf_contractors")
        save(scheduleEvents, key: "bf_schedule")
    }

    private func loadAll() {
        projects = load([Project].self, key: "bf_projects") ?? []
        tasks = load([RenovationTask].self, key: "bf_tasks") ?? []
        rooms = load([Room].self, key: "bf_rooms") ?? []
        materials = load([Material].self, key: "bf_materials") ?? []
        shoppingItems = load([ShoppingItem].self, key: "bf_shopping") ?? []
        budgetEntries = load([BudgetEntry].self, key: "bf_budget") ?? []
        measurements = load([RoomMeasurement].self, key: "bf_measurements") ?? []
        photos = load([RenovationPhoto].self, key: "bf_photos") ?? []
        contractors = load([Contractor].self, key: "bf_contractors") ?? []
        scheduleEvents = load([ScheduleEvent].self, key: "bf_schedule") ?? []
    }

    // MARK: - Sample Data

    private func seedSampleData() {
        let p1 = Project(
            name: "Apartment Renovation",
            type: .apartment,
            startDate: Calendar.current.date(byAdding: .day, value: -30, to: Date())!,
            plannedFinishDate: Calendar.current.date(byAdding: .month, value: 2, to: Date())!,
            budgetLimit: 25000,
            projectDescription: "Full apartment renovation including kitchen, bathrooms, and living spaces."
        )
        let p2 = Project(
            name: "Kitchen Remodel",
            type: .kitchen,
            startDate: Calendar.current.date(byAdding: .day, value: -10, to: Date())!,
            plannedFinishDate: Calendar.current.date(byAdding: .month, value: 1, to: Date())!,
            budgetLimit: 8000,
            projectDescription: "Modern kitchen remodel with new cabinets and countertops."
        )
        projects = [p1, p2]

        let r1 = Room(projectId: p1.id, name: "Kitchen", stage: .painting, length: 4.5, width: 3.2, height: 2.7)
        let r2 = Room(projectId: p1.id, name: "Bathroom", stage: .electrical, length: 2.8, width: 2.1, height: 2.7)
        let r3 = Room(projectId: p1.id, name: "Bedroom", stage: .planning, length: 5.0, width: 4.0, height: 2.7)
        let r4 = Room(projectId: p1.id, name: "Living Room", stage: .plastering, length: 6.5, width: 5.0, height: 2.8)
        rooms = [r1, r2, r3, r4]

        let t1 = RenovationTask(projectId: p1.id, roomId: r1.id, title: "Paint walls", taskDescription: "Apply 2 coats of paint", dueDate: Date(), priority: .high, status: .inProgress, estimatedCost: 200)
        let t2 = RenovationTask(projectId: p1.id, roomId: r1.id, title: "Install cabinets", taskDescription: "Mount upper and lower cabinets", dueDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()), priority: .medium, status: .todo, estimatedCost: 1500)
        let t3 = RenovationTask(projectId: p1.id, roomId: r2.id, title: "Tile floor", dueDate: Calendar.current.date(byAdding: .day, value: 5, to: Date()), priority: .high, status: .todo, estimatedCost: 600)
        let t4 = RenovationTask(projectId: p1.id, roomId: r4.id, title: "Install lighting", priority: .medium, status: .done, estimatedCost: 350)
        let t5 = RenovationTask(projectId: p1.id, title: "Measure wall for wallpaper", dueDate: Date(), priority: .low, status: .todo, estimatedCost: 0)
        tasks = [t1, t2, t3, t4, t5]

        let m1 = Material(projectId: p1.id, roomId: r1.id, name: "Interior Paint (White)", category: .paint, quantity: 10, unit: "L", estimatedPrice: 15, store: "Home Depot")
        let m2 = Material(projectId: p1.id, roomId: r2.id, name: "Floor Tiles 60x60", category: .tiles, quantity: 20, unit: "m²", estimatedPrice: 35, store: "Tile World")
        let m3 = Material(projectId: p1.id, name: "LED Ceiling Lights", category: .lighting, quantity: 8, unit: "pcs", estimatedPrice: 45, store: "Electro Shop", isPurchased: true)
        materials = [m1, m2, m3]

        let s1 = ShoppingItem(projectId: p1.id, name: "Paint Rollers", roomName: "Kitchen", quantity: 3, unit: "pcs", estimatedPrice: 8, store: "Home Depot", urgency: .urgent)
        let s2 = ShoppingItem(projectId: p1.id, name: "Primer", roomName: "Bedroom", quantity: 5, unit: "L", estimatedPrice: 12, store: "Home Depot", urgency: .thisWeek)
        shoppingItems = [s1, s2]

        let b1 = BudgetEntry(projectId: p1.id, roomId: r1.id, title: "Kitchen Tiles Purchase", amount: 700, category: .materials, date: Calendar.current.date(byAdding: .day, value: -5, to: Date())!)
        let b2 = BudgetEntry(projectId: p1.id, title: "Electrician Work", amount: 1200, category: .labor, date: Calendar.current.date(byAdding: .day, value: -10, to: Date())!)
        let b3 = BudgetEntry(projectId: p1.id, title: "Paint & Supplies", amount: 350, category: .materials, isUnexpected: true)
        budgetEntries = [b1, b2, b3]

        let me1 = RoomMeasurement(projectId: p1.id, roomId: r1.id, roomName: "Kitchen", type: .wallWidth, value: 4.5, label: "North Wall")
        let me2 = RoomMeasurement(projectId: p1.id, roomId: r1.id, roomName: "Kitchen", type: .floorArea, value: r1.area, label: "Floor")
        measurements = [me1, me2]

        let c1 = Contractor(projectId: p1.id, name: "Mike Johnson", type: "Electrician", phone: "+1 555-0101", service: "Electrical wiring", room: "All Rooms", costNote: "$80/hr")
        let c2 = Contractor(projectId: p1.id, name: "Sarah Williams", type: "Painter", phone: "+1 555-0202", service: "Wall painting", room: "Kitchen, Bedroom", costNote: "$200/room")
        contractors = [c1, c2]

        let ev1 = ScheduleEvent(projectId: p1.id, title: "Paint Delivery", date: Calendar.current.date(byAdding: .day, value: 2, to: Date())!, type: .delivery)
        let ev2 = ScheduleEvent(projectId: p1.id, title: "Electrician Visit", date: Calendar.current.date(byAdding: .day, value: 4, to: Date())!, type: .contractor)
        scheduleEvents = [ev1, ev2]

        selectedProjectId = p1.id
        saveAll()
    }
}
