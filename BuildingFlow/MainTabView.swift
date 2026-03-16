import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @EnvironmentObject var appState: AppState
    @State private var selectedTab = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.bgPrimary.ignoresSafeArea()

            TabView(selection: $selectedTab) {
                DashboardView()
                    .tag(0)
                ProjectsView()
                    .tag(1)
                TasksView()
                    .tag(2)
                BudgetView()
                    .tag(3)
                MoreMenuView(selectedTab: $selectedTab)
                    .tag(4)
            }
            .accentColor(.accentOrange)

            // Custom Tab Bar
            CustomTabBar(selectedTab: $selectedTab)
        }
    }
}

struct CustomTabBar: View {
    @Binding var selectedTab: Int

    private let items: [(icon: String, label: String)] = [
        ("house.fill", "Home"),
        ("folder.fill", "Projects"),
        ("checklist", "Tasks"),
        ("creditcard.fill", "Budget"),
        ("ellipsis.circle.fill", "More")
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        selectedTab = index
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.icon)
                            .font(.system(size: 22, weight: selectedTab == index ? .semibold : .regular))
                            .foregroundColor(selectedTab == index ? .accentOrange : .textMuted)
                            .scaleEffect(selectedTab == index ? 1.1 : 1.0)
                            .animation(.spring(response: 0.35, dampingFraction: 0.7), value: selectedTab)

                        Text(item.label)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(selectedTab == index ? .accentOrange : .textMuted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 8)
        .background(
            Color.bgCard
                .overlay(Rectangle().fill(Color.borderColor).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

// MARK: - More Menu
struct MoreMenuView: View {
    @Binding var selectedTab: Int
    @State private var navigateTo: MoreDestination? = nil

    enum MoreDestination: String, Identifiable {
        case rooms, materials, shopping, measurements, calculators, schedule, photos, contractors, reports, settings
        var id: String { rawValue }
    }

    private let items: [(icon: String, label: String, color: Color, dest: MoreDestination)] = [
        ("square.grid.2x2", "Rooms", .accentCyan, .rooms),
        ("cube.box", "Materials", .accentOrange, .materials),
        ("cart", "Shopping", .accentYellow, .shopping),
        ("ruler", "Measurements", .accentGreen, .measurements),
        ("function", "Calculators", Color(hex: "A78BFA"), .calculators),
        ("calendar", "Schedule", .accentCyan, .schedule),
        ("photo.on.rectangle", "Photos", .accentOrange, .photos),
        ("person.2.fill", "Contractors", .accentYellow, .contractors),
        ("chart.bar.xaxis", "Reports", .accentGreen, .reports),
        ("gear", "Settings", Color(hex: "94A3B8"), .settings)
    ]

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                        ForEach(items, id: \.dest) { item in
                            Button {
                                navigateTo = item.dest
                            } label: {
                                VStack(spacing: 12) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 16)
                                            .fill(item.color.opacity(0.15))
                                            .frame(width: 56, height: 56)
                                        Image(systemName: item.icon)
                                            .font(.system(size: 24, weight: .semibold))
                                            .foregroundColor(item.color)
                                    }
                                    Text(item.label)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.textPrimary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 20)
                                .cardStyle()
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Menu")
            .navigationBarTitleDisplayMode(.large)
        }
        .sheet(item: $navigateTo) { dest in
            NavigationView {
                destinationView(for: dest)
            }
        }
    }

    @ViewBuilder
    func destinationView(for dest: MoreDestination) -> some View {
        switch dest {
        case .rooms: RoomsView()
        case .materials: MaterialsView()
        case .shopping: ShoppingListView()
        case .measurements: MeasurementsView()
        case .calculators: CalculatorsView()
        case .schedule: ScheduleView()
        case .photos: PhotosView()
        case .contractors: ContractorsView()
        case .reports: ReportsView()
        case .settings: SettingsView()
        }
    }
}
