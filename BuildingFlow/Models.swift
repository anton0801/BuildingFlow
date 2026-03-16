import SwiftUI
import Foundation

// MARK: - Enums

enum ProjectType: String, CaseIterable, Codable {
    case apartment = "Apartment"
    case house = "House"
    case kitchen = "Kitchen"
    case bathroom = "Bathroom"
    case office = "Office"
    case garage = "Garage"
    case other = "Other"

    var icon: String {
        switch self {
        case .apartment: return "building.2"
        case .house: return "house"
        case .kitchen: return "fork.knife"
        case .bathroom: return "drop"
        case .office: return "briefcase"
        case .garage: return "car"
        case .other: return "square.grid.2x2"
        }
    }
}

enum TaskStatus: String, CaseIterable, Codable {
    case todo = "To Do"
    case inProgress = "In Progress"
    case waiting = "Waiting"
    case done = "Done"

    var color: Color {
        switch self {
        case .todo: return .textSecondary
        case .inProgress: return .accentCyan
        case .waiting: return .accentYellow
        case .done: return .accentGreen
        }
    }

    var icon: String {
        switch self {
        case .todo: return "circle"
        case .inProgress: return "clock"
        case .waiting: return "hourglass"
        case .done: return "checkmark.circle.fill"
        }
    }
}

enum TaskPriority: String, CaseIterable, Codable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    case urgent = "Urgent"

    var color: Color {
        switch self {
        case .low: return .accentGreen
        case .medium: return .accentYellow
        case .high: return .accentOrange
        case .urgent: return Color(hex: "EF4444")
        }
    }
}

enum MaterialCategory: String, CaseIterable, Codable {
    case paint = "Paint"
    case tiles = "Tiles"
    case flooring = "Flooring"
    case lighting = "Lighting"
    case electrical = "Electrical"
    case plumbing = "Plumbing"
    case tools = "Tools"
    case decor = "Decor"
    case other = "Other"

    var icon: String {
        switch self {
        case .paint: return "paintbrush"
        case .tiles: return "square.grid.3x3"
        case .flooring: return "rectangle.3.group"
        case .lighting: return "lightbulb"
        case .electrical: return "bolt"
        case .plumbing: return "drop"
        case .tools: return "wrench.and.screwdriver"
        case .decor: return "sparkles"
        case .other: return "square.dashed"
        }
    }

    var color: Color {
        switch self {
        case .paint: return Color(hex: "F97316")
        case .tiles: return Color(hex: "22D3EE")
        case .flooring: return Color(hex: "FACC15")
        case .lighting: return Color(hex: "FCD34D")
        case .electrical: return Color(hex: "F97316")
        case .plumbing: return Color(hex: "38BDF8")
        case .tools: return Color(hex: "94A3B8")
        case .decor: return Color(hex: "A78BFA")
        case .other: return Color(hex: "64748B")
        }
    }
}

enum BudgetCategory: String, CaseIterable, Codable {
    case materials = "Materials"
    case labor = "Labor"
    case delivery = "Delivery"
    case furniture = "Furniture"
    case decor = "Decor"
    case tools = "Tools"
    case other = "Other"

    var icon: String {
        switch self {
        case .materials: return "cube.box"
        case .labor: return "person.2"
        case .delivery: return "shippingbox"
        case .furniture: return "sofa"
        case .decor: return "sparkles"
        case .tools: return "wrench"
        case .other: return "ellipsis.circle"
        }
    }

    var color: Color {
        switch self {
        case .materials: return .accentOrange
        case .labor: return .accentCyan
        case .delivery: return .accentYellow
        case .furniture: return Color(hex: "A78BFA")
        case .decor: return Color(hex: "F472B6")
        case .tools: return Color(hex: "94A3B8")
        case .other: return Color(hex: "64748B")
        }
    }
}

enum MeasurementType: String, CaseIterable, Codable {
    case wallWidth = "Wall Width"
    case wallHeight = "Wall Height"
    case floorArea = "Floor Area"
    case windowSize = "Window Size"
    case doorSize = "Door Size"
    case custom = "Custom"

    var unit: String {
        switch self {
        case .wallWidth, .wallHeight, .windowSize, .doorSize, .custom: return "m"
        case .floorArea: return "m²"
        }
    }

    var icon: String {
        switch self {
        case .wallWidth: return "arrow.left.and.right"
        case .wallHeight: return "arrow.up.and.down"
        case .floorArea: return "square"
        case .windowSize: return "square.dotted"
        case .doorSize: return "rectangle.portrait"
        case .custom: return "ruler"
        }
    }
}

enum ShoppingUrgency: String, CaseIterable, Codable {
    case urgent = "Urgent"
    case thisWeek = "This Week"
    case later = "Later"
    case bought = "Bought"

    var color: Color {
        switch self {
        case .urgent: return Color(hex: "EF4444")
        case .thisWeek: return .accentOrange
        case .later: return .accentCyan
        case .bought: return .accentGreen
        }
    }
}

enum RenovationStage: String, CaseIterable, Codable {
    case planning = "Planning"
    case demolition = "Demolition"
    case roughWork = "Rough Work"
    case plumbing = "Plumbing"
    case electrical = "Electrical"
    case plastering = "Plastering"
    case painting = "Painting"
    case flooring = "Flooring"
    case finishing = "Finishing"
    case done = "Done"

    var progress: Double {
        let all = RenovationStage.allCases
        guard let idx = all.firstIndex(of: self) else { return 0 }
        return Double(idx) / Double(all.count - 1)
    }

    var color: Color {
        switch progress {
        case 0..<0.3: return .accentCyan
        case 0.3..<0.7: return .accentYellow
        case 0.7..<1.0: return .accentOrange
        default: return .accentGreen
        }
    }
}

enum PhotoPhase: String, CaseIterable, Codable {
    case before = "Before"
    case progress = "Progress"
    case after = "After"

    var color: Color {
        switch self {
        case .before: return .accentCyan
        case .progress: return .accentYellow
        case .after: return .accentGreen
        }
    }
}

// MARK: - Models

struct ChecklistItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var isCompleted: Bool = false
}

struct RenovationTask: Identifiable, Codable {
    var id: UUID = UUID()
    var projectId: UUID
    var roomId: UUID?
    var title: String
    var taskDescription: String = ""
    var dueDate: Date? = nil
    var priority: TaskPriority = .medium
    var status: TaskStatus = .todo
    var estimatedCost: Double = 0
    var checklist: [ChecklistItem] = []
    var notes: String = ""
    var createdAt: Date = Date()
}

struct Room: Identifiable, Codable {
    var id: UUID = UUID()
    var projectId: UUID
    var name: String
    var stage: RenovationStage = .planning
    var length: Double = 0
    var width: Double = 0
    var height: Double = 0
    var notes: String = ""

    var area: Double { length * width }
    var volume: Double { length * width * height }
    var displayArea: String { String(format: "%.1f m²", area) }
}

struct Material: Identifiable, Codable {
    var id: UUID = UUID()
    var projectId: UUID
    var roomId: UUID? = nil
    var name: String
    var category: MaterialCategory = .other
    var quantity: Double = 0
    var unit: String = "pcs"
    var estimatedPrice: Double = 0
    var store: String = ""
    var neededByDate: Date? = nil
    var notes: String = ""
    var isPurchased: Bool = false

    var totalCost: Double { quantity * estimatedPrice }
}

struct ShoppingItem: Identifiable, Codable {
    var id: UUID = UUID()
    var projectId: UUID
    var name: String
    var roomName: String = ""
    var quantity: Double = 1
    var unit: String = "pcs"
    var estimatedPrice: Double = 0
    var store: String = ""
    var urgency: ShoppingUrgency = .thisWeek
    var isBought: Bool = false
}

struct BudgetEntry: Identifiable, Codable {
    var id: UUID = UUID()
    var projectId: UUID
    var roomId: UUID? = nil
    var title: String
    var amount: Double
    var category: BudgetCategory = .other
    var date: Date = Date()
    var notes: String = ""
    var isUnexpected: Bool = false
}

struct RoomMeasurement: Identifiable, Codable {
    var id: UUID = UUID()
    var projectId: UUID
    var roomId: UUID? = nil
    var roomName: String = ""
    var type: MeasurementType = .wallWidth
    var value: Double = 0
    var label: String = ""
    var notes: String = ""
    var createdAt: Date = Date()

    var displayValue: String { String(format: "%.2f \(type.unit)", value) }
}

struct RenovationPhoto: Identifiable, Codable {
    var id: UUID = UUID()
    var projectId: UUID
    var roomName: String = ""
    var phase: PhotoPhase = .progress
    var imageData: Data
    var note: String = ""
    var date: Date = Date()
}

struct Contractor: Identifiable, Codable {
    var id: UUID = UUID()
    var projectId: UUID
    var name: String
    var type: String = ""
    var phone: String = ""
    var service: String = ""
    var room: String = ""
    var costNote: String = ""
    var comments: String = ""
}

struct ScheduleEvent: Identifiable, Codable {
    var id: UUID = UUID()
    var projectId: UUID
    var title: String
    var date: Date
    var endDate: Date? = nil
    var type: ScheduleEventType = .task
    var notes: String = ""
}

enum ScheduleEventType: String, CaseIterable, Codable {
    case task = "Task"
    case delivery = "Delivery"
    case contractor = "Contractor"
    case milestone = "Milestone"

    var color: Color {
        switch self {
        case .task: return .accentCyan
        case .delivery: return .accentYellow
        case .contractor: return .accentOrange
        case .milestone: return .accentGreen
        }
    }

    var icon: String {
        switch self {
        case .task: return "checkmark.square"
        case .delivery: return "shippingbox"
        case .contractor: return "person.badge.key"
        case .milestone: return "flag"
        }
    }
}

struct Project: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    var type: ProjectType = .apartment
    var startDate: Date = Date()
    var plannedFinishDate: Date = Calendar.current.date(byAdding: .month, value: 3, to: Date()) ?? Date()
    var budgetLimit: Double = 0
    var projectDescription: String = ""
    var createdAt: Date = Date()
}
