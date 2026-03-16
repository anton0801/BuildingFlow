import SwiftUI
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showExportAlert = false
    @State private var showResetAlert = false
    @State private var exportMessage = ""
    @State private var showExportConfirm = false

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    // App header
                    appHeader

                    // Appearance
                    settingsSection(title: "Appearance", icon: "paintbrush") {
                        themeSelector
                    }

                    // Currency & Units
                    settingsSection(title: "Preferences", icon: "slider.horizontal.3") {
                        currencySelector
                        unitSelector
                    }

                    // Notifications
                    settingsSection(title: "Notifications", icon: "bell") {
                        notificationsToggle
                    }

                    // Data
                    settingsSection(title: "Data", icon: "externaldrive") {
                        dataRow(icon: "square.and.arrow.up", label: "Export Project Data", color: .accentCyan) {
                            exportData()
                        }
                        dataRow(icon: "arrow.counterclockwise", label: "Reset All Data", color: Color(hex: "EF4444"), isDestructive: true) {
                            showResetAlert = true
                        }
                    }

                    // About
                    settingsSection(title: "About", icon: "info.circle") {
                        aboutRow(label: "App Version", value: "1.0.0")
                        aboutRow(label: "Build", value: "2026.1")
                        aboutRow(label: "Platform", value: "iOS 15+")
                    }

                    Spacer(minLength: 80)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .alert("Reset All Data", isPresented: $showResetAlert) {
            Button("Reset", role: .destructive) {
                resetAllData()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete all projects, tasks, and data. This cannot be undone.")
        }
        .alert("Export Complete", isPresented: $showExportConfirm) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(exportMessage)
        }
    }

    var appHeader: some View {
        VStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 24)
                    .fill(LinearGradient(colors: [.accentOrange, Color(hex: "DC4400")], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 80, height: 80)
                    .shadow(color: Color.accentOrange.opacity(0.4), radius: 12, x: 0, y: 6)
                Image(systemName: "building.2.crop.circle.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.white)
            }
            Text("Building Flow")
                .font(.system(size: 22, weight: .bold)).foregroundColor(.textPrimary)
            Text("Smart Renovation Planner")
                .font(.system(size: 13)).foregroundColor(.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .cardStyle()
    }

    // MARK: - Theme
    var themeSelector: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Theme")
                .font(.system(size: 13, weight: .medium)).foregroundColor(.textSecondary)
                .padding(.horizontal, 4)
            HStack(spacing: 10) {
                ForEach(["dark", "light", "system"], id: \.self) { t in
                    Button {
                        appState.selectedTheme = t
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: t == "dark" ? "moon.fill" : t == "light" ? "sun.max.fill" : "circle.lefthalf.filled")
                                .font(.system(size: 14))
                            Text(t.capitalized).font(.system(size: 13, weight: .medium))
                        }
                        .foregroundColor(appState.selectedTheme == t ? .white : .textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(appState.selectedTheme == t ? Color.accentCyan : Color.bgSecondary)
                        .cornerRadius(12)
                    }
                }
            }
        }
    }

    // MARK: - Currency
    var currencySelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Currency")
                .font(.system(size: 13, weight: .medium)).foregroundColor(.textSecondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach([("USD", "$"), ("EUR", "€"), ("GBP", "£"), ("RUB", "₽"), ("CNY", "¥"), ("JPY", "¥"), ("CAD", "C$")], id: \.0) { code, symbol in
                        Button {
                            appState.currency = code
                        } label: {
                            HStack(spacing: 4) {
                                Text(symbol).font(.system(size: 14, weight: .bold))
                                Text(code).font(.system(size: 13, weight: .medium))
                            }
                            .foregroundColor(appState.currency == code ? .white : .textSecondary)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(appState.currency == code ? Color.accentOrange : Color.bgSecondary)
                            .cornerRadius(10)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Units
    var unitSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Measurement Units")
                .font(.system(size: 13, weight: .medium)).foregroundColor(.textSecondary)
            HStack(spacing: 10) {
                ForEach([("metric", "Metric (m, m²)"), ("imperial", "Imperial (ft, ft²)")], id: \.0) { key, label in
                    Button {
                        appState.unitSystem = key
                    } label: {
                        Text(label)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(appState.unitSystem == key ? .white : .textSecondary)
                            .frame(maxWidth: .infinity).padding(.vertical, 10)
                            .background(appState.unitSystem == key ? Color.accentGreen : Color.bgSecondary)
                            .cornerRadius(12)
                    }
                }
            }
        }
    }

    // MARK: - Notifications
    var notificationsToggle: some View {
        VStack(spacing: 0) {
            HStack {
                Label("Enable Notifications", systemImage: "bell.fill")
                    .font(.system(size: 14, weight: .medium)).foregroundColor(.textPrimary)
                Spacer()
                Toggle("", isOn: Binding(
                    get: { appState.notificationsEnabled },
                    set: { enabled in
                        if enabled {
                            viewModel.requestNotificationPermission { granted in
                                appState.notificationsEnabled = granted
                                if !granted {
                                    // Guide user to Settings
                                    if let url = URL(string: UIApplication.openSettingsURLString) {
                                        UIApplication.shared.open(url)
                                    }
                                }
                            }
                        } else {
                            appState.notificationsEnabled = false
                            viewModel.cancelAllNotifications()
                        }
                    }
                ))
                .labelsHidden()
                .tint(.accentOrange)
            }
            .padding(14)

            if appState.notificationsEnabled {
                Divider().background(Color.borderColor)
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 12)).foregroundColor(.accentGreen)
                    Text("Task due date reminders are active")
                        .font(.system(size: 12)).foregroundColor(.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14).padding(.bottom, 14)
            }
        }
        .background(Color.bgSecondary)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.borderColor, lineWidth: 1))
    }

    // MARK: - Helpers

    func dataRow(icon: String, label: String, color: Color, isDestructive: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 16)).foregroundColor(color).frame(width: 24)
                Text(label).font(.system(size: 14, weight: .medium))
                    .foregroundColor(isDestructive ? color : .textPrimary)
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 12)).foregroundColor(.textMuted)
            }
            .padding(14)
            .background(Color.bgSecondary)
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.borderColor, lineWidth: 1))
        }
    }

    func aboutRow(label: String, value: String) -> some View {
        HStack {
            Text(label).font(.system(size: 14, weight: .medium)).foregroundColor(.textPrimary)
            Spacer()
            Text(value).font(.system(size: 14)).foregroundColor(.textSecondary)
        }
        .padding(14)
        .background(Color.bgSecondary)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.borderColor, lineWidth: 1))
    }

    func settingsSection<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 14, weight: .semibold)).foregroundColor(.accentCyan)
                Text(title).font(.system(size: 16, weight: .bold)).foregroundColor(.textPrimary)
            }
            VStack(spacing: 10) { content() }
        }
    }

    func exportData() {
        let project = viewModel.selectedProject
        let projectName = project?.name ?? "No Project"
        let tasks = viewModel.tasks(for: project ?? Project(name: "")).count
        let budget = viewModel.totalSpent(for: project ?? Project(name: ""))

        let summary = """
        Building Flow Export
        Project: \(projectName)
        Tasks: \(tasks)
        Budget Spent: \(appState.currencySymbol)\(Int(budget))
        Export Date: \(Date().formatted())
        """

        let av = UIActivityViewController(activityItems: [summary], applicationActivities: nil)
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first,
           let rootVC = window.rootViewController {
            rootVC.present(av, animated: true)
        }
    }

    func resetAllData() {
        let keys = ["bf_projects","bf_tasks","bf_rooms","bf_materials","bf_shopping","bf_budget","bf_measurements","bf_photos","bf_contractors","bf_schedule"]
        keys.forEach { UserDefaults.standard.removeObject(forKey: $0) }
        viewModel.projects = []
        viewModel.tasks = []
        viewModel.rooms = []
        viewModel.materials = []
        viewModel.shoppingItems = []
        viewModel.budgetEntries = []
        viewModel.measurements = []
        viewModel.photos = []
        viewModel.contractors = []
        viewModel.scheduleEvents = []
        viewModel.selectedProjectId = nil
        appState.hasCompletedOnboarding = false
    }
}
