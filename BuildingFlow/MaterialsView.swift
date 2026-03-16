import SwiftUI

struct MaterialsView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @EnvironmentObject var appState: AppState
    @State private var showAdd = false
    @State private var selectedCategory: MaterialCategory? = nil
    @State private var searchText = ""
    @State private var editMaterial: Material? = nil

    var project: Project? { viewModel.selectedProject }

    var filtered: [Material] {
        guard let p = project else { return [] }
        var list = viewModel.materials(for: p)
        if let cat = selectedCategory { list = list.filter { $0.category == cat } }
        if !searchText.isEmpty { list = list.filter { $0.name.localizedCaseInsensitiveContains(searchText) } }
        return list
    }

    var totalCost: Double { filtered.reduce(0) { $0 + $1.totalCost } }
    var purchasedCount: Int { filtered.filter { $0.isPurchased }.count }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            VStack(spacing: 0) {
                // Search
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundColor(.textMuted)
                    TextField("", text: $searchText)
                        .placeholder(when: searchText.isEmpty) { Text("Search materials...").foregroundColor(.textMuted) }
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

                // Summary bar
                if let _ = project {
                    HStack(spacing: 0) {
                        summaryItem(title: "Total Cost", value: "\(appState.currencySymbol)\(Int(totalCost))", color: .accentOrange)
                        Divider().frame(width: 1).background(Color.borderColor).padding(.vertical, 8)
                        summaryItem(title: "Items", value: "\(filtered.count)", color: .accentCyan)
                        Divider().frame(width: 1).background(Color.borderColor).padding(.vertical, 8)
                        summaryItem(title: "Purchased", value: "\(purchasedCount)", color: .accentGreen)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)
                }

                // Category filter
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        categoryChip(label: "All", icon: "square.grid.2x2", color: .textSecondary, isSelected: selectedCategory == nil) {
                            selectedCategory = nil
                        }
                        ForEach(MaterialCategory.allCases, id: \.self) { cat in
                            categoryChip(label: cat.rawValue, icon: cat.icon, color: cat.color, isSelected: selectedCategory == cat) {
                                selectedCategory = selectedCategory == cat ? nil : cat
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.bottom, 8)

                if filtered.isEmpty {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "cube.box").font(.system(size: 44, weight: .light)).foregroundColor(.textMuted)
                        Text("No materials").font(.system(size: 18, weight: .semibold)).foregroundColor(.textPrimary)
                        Button("Add Material") { showAdd = true }
                            .buttonStyle(PrimaryButtonStyle(color: .accentOrange))
                            .frame(maxWidth: 200)
                    }
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 12) {
                            ForEach(filtered) { material in
                                MaterialCard(material: material, appState: appState)
                                    .onTapGesture { editMaterial = material }
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) { viewModel.deleteMaterial(material) } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                    .swipeActions(edge: .leading) {
                                        Button {
                                            var updated = material
                                            updated.isPurchased.toggle()
                                            viewModel.updateMaterial(updated)
                                        } label: {
                                            Label(material.isPurchased ? "Unmark" : "Bought", systemImage: material.isPurchased ? "arrow.uturn.backward" : "checkmark.circle.fill")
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
        .navigationTitle("Materials")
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
                AddMaterialView(projectId: project?.id ?? UUID()) { m in viewModel.addMaterial(m) }
            }
        }
        .sheet(item: $editMaterial) { mat in
            NavigationView {
                AddMaterialView(projectId: mat.projectId, existing: mat) { updated in viewModel.updateMaterial(updated) }
            }
        }
    }

    func summaryItem(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 3) {
            Text(value).font(.system(size: 16, weight: .bold)).foregroundColor(color)
            Text(title).font(.system(size: 11)).foregroundColor(.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    func categoryChip(label: String, icon: String, color: Color, isSelected: Bool, action: @escaping () -> Void) -> some View {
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

struct MaterialCard: View {
    var material: Material
    var appState: AppState

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(material.category.color.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: material.category.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(material.category.color)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(material.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(material.isPurchased ? .textMuted : .textPrimary)
                        .strikethrough(material.isPurchased)
                    Spacer()
                    if material.isPurchased {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.accentGreen)
                    }
                }
                HStack(spacing: 10) {
                    Text("\(String(format: "%.1f", material.quantity)) \(material.unit)")
                        .font(.system(size: 12)).foregroundColor(.textSecondary)
                    if material.estimatedPrice > 0 {
                        Text("\(appState.currencySymbol)\(String(format: "%.2f", material.estimatedPrice))/unit")
                            .font(.system(size: 12)).foregroundColor(.textSecondary)
                    }
                }
                HStack(spacing: 8) {
                    StatusBadge(text: material.category.rawValue, color: material.category.color)
                    if material.totalCost > 0 {
                        Text("Total: \(appState.currencySymbol)\(String(format: "%.0f", material.totalCost))")
                            .font(.system(size: 12, weight: .semibold)).foregroundColor(.accentOrange)
                    }
                    if !material.store.isEmpty {
                        Text(material.store).font(.system(size: 11)).foregroundColor(.textMuted)
                    }
                }
            }
        }
        .padding(14)
        .cardStyle()
    }
}

// MARK: - Add Material
struct AddMaterialView: View {
    var projectId: UUID
    var existing: Material? = nil
    var onSave: (Material) -> Void
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.presentationMode) var dismiss

    @State private var name = ""
    @State private var category: MaterialCategory = .other
    @State private var quantity = ""
    @State private var unit = "pcs"
    @State private var price = ""
    @State private var store = ""
    @State private var notes = ""
    @State private var selectedRoomId: UUID? = nil
    @State private var hasNeededDate = false
    @State private var neededDate = Date()
    @State private var isPurchased = false
    @State private var showError = false

    let units = ["pcs", "m", "m²", "m³", "L", "kg", "bag", "box", "roll", "set"]
    var rooms: [Room] { viewModel.rooms.filter { $0.projectId == projectId } }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    BFTextField(placeholder: "Material Name", text: $name, icon: "cube.box")

                    // Category
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Category").font(.system(size: 13, weight: .semibold)).foregroundColor(.textSecondary)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                            ForEach(MaterialCategory.allCases, id: \.self) { cat in
                                Button { category = cat } label: {
                                    VStack(spacing: 4) {
                                        Image(systemName: cat.icon).font(.system(size: 16))
                                        Text(cat.rawValue).font(.system(size: 11, weight: .medium)).lineLimit(1)
                                    }
                                    .foregroundColor(category == cat ? .white : cat.color)
                                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                                    .background(category == cat ? cat.color : cat.color.opacity(0.12))
                                    .cornerRadius(10)
                                }
                            }
                        }
                    }

                    // Quantity + Unit
                    HStack(spacing: 10) {
                        BFTextField(placeholder: "Quantity", text: $quantity, icon: "number", keyboardType: .decimalPad)
                        Picker("Unit", selection: $unit) {
                            ForEach(units, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(MenuPickerStyle())
                        .padding(14)
                        .background(Color.bgSecondary)
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.borderColor, lineWidth: 1))
                        .accentColor(.accentOrange)
                    }

                    BFTextField(placeholder: "Price per unit", text: $price, icon: "dollarsign.circle", keyboardType: .decimalPad)

                    if let q = Double(quantity), let p = Double(price), q > 0, p > 0 {
                        HStack {
                            Image(systemName: "sum").font(.system(size: 12)).foregroundColor(.accentCyan)
                            Text(String(format: "Total: %.2f", q * p)).font(.system(size: 13, weight: .semibold)).foregroundColor(.accentCyan)
                        }
                    }

                    BFTextField(placeholder: "Store / Supplier", text: $store, icon: "storefront")

                    // Room picker
                    if !rooms.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Room").font(.system(size: 13, weight: .semibold)).foregroundColor(.textSecondary)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    Button { selectedRoomId = nil } label: {
                                        Text("All Rooms")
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

                    Toggle(isOn: $isPurchased) {
                        Label("Mark as Purchased", systemImage: "checkmark.circle")
                            .font(.system(size: 14, weight: .medium)).foregroundColor(.textPrimary)
                    }
                    .tint(.accentGreen)
                    .padding(14)
                    .background(Color.bgSecondary)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.borderColor, lineWidth: 1))

                    BFTextEditor(placeholder: "Notes...", text: $notes)

                    Button(existing == nil ? "Add Material" : "Save Changes") {
                        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { showError = true; return }
                        var mat = existing ?? Material(projectId: projectId, name: name)
                        mat.name = name; mat.category = category
                        mat.quantity = Double(quantity) ?? 0; mat.unit = unit
                        mat.estimatedPrice = Double(price) ?? 0; mat.store = store
                        mat.notes = notes; mat.roomId = selectedRoomId; mat.isPurchased = isPurchased
                        mat.neededByDate = hasNeededDate ? neededDate : nil
                        onSave(mat)
                        dismiss.wrappedValue.dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .alert("Please enter a material name.", isPresented: $showError) {
                        Button("OK", role: .cancel) {}
                    }

                    Spacer(minLength: 40)
                }
                .padding(20)
            }
        }
        .navigationTitle(existing == nil ? "Add Material" : "Edit Material")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") { dismiss.wrappedValue.dismiss() }.foregroundColor(.textSecondary)
            }
        }
        .onAppear {
            if let m = existing {
                name = m.name; category = m.category
                quantity = m.quantity > 0 ? String(format: "%.1f", m.quantity) : ""
                unit = m.unit
                price = m.estimatedPrice > 0 ? String(format: "%.2f", m.estimatedPrice) : ""
                store = m.store; notes = m.notes; selectedRoomId = m.roomId; isPurchased = m.isPurchased
                if let nd = m.neededByDate { hasNeededDate = true; neededDate = nd }
            }
        }
    }
}
