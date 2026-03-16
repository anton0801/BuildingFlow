import SwiftUI

struct ShoppingListView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @EnvironmentObject var appState: AppState
    @State private var showAdd = false
    @State private var editItem: ShoppingItem? = nil

    var project: Project? { viewModel.selectedProject }

    var groupedItems: [(ShoppingUrgency, [ShoppingItem])] {
        guard let p = project else { return [] }
        let items = viewModel.shoppingItems(for: p)
        return ShoppingUrgency.allCases.compactMap { urgency in
            let filtered = items.filter { $0.urgency == urgency }
            return filtered.isEmpty ? nil : (urgency, filtered)
        }
    }

    var totalEstimate: Double {
        guard let p = project else { return 0 }
        return viewModel.shoppingItems(for: p).filter { !$0.isBought }.reduce(0) { $0 + ($1.estimatedPrice * $1.quantity) }
    }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()

            if groupedItems.isEmpty {
                EmptyStateView(
                    icon: "cart",
                    title: "Shopping List Empty",
                    subtitle: "Add items you need to purchase for your renovation.",
                    buttonTitle: "Add Item"
                ) { showAdd = true }
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        // Summary
                        HStack(spacing: 12) {
                            StatCard(title: "To Buy", value: "\(viewModel.shoppingItems(for: project!).filter { !$0.isBought }.count)", icon: "cart", color: .accentOrange)
                            StatCard(title: "Estimate", value: "\(appState.currencySymbol)\(Int(totalEstimate))", icon: "dollarsign.circle", color: .accentCyan)
                        }

                        ForEach(groupedItems, id: \.0) { urgency, items in
                            shoppingGroup(urgency: urgency, items: items)
                        }

                        Spacer(minLength: 80)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                }
            }
        }
        .navigationTitle("Shopping List")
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
                AddShoppingItemView(projectId: project?.id ?? UUID()) { item in
                    viewModel.addShoppingItem(item)
                }
            }
        }
        .sheet(item: $editItem) { item in
            NavigationView {
                AddShoppingItemView(projectId: item.projectId, existing: item) { updated in
                    viewModel.updateShoppingItem(updated)
                }
            }
        }
    }

    func shoppingGroup(urgency: ShoppingUrgency, items: [ShoppingItem]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Circle().fill(urgency.color).frame(width: 8, height: 8)
                Text(urgency.rawValue)
                    .font(.system(size: 16, weight: .bold)).foregroundColor(.textPrimary)
                Spacer()
                Text("\(items.count) items")
                    .font(.system(size: 12)).foregroundColor(.textSecondary)
            }

            ForEach(items) { item in
                ShoppingItemCard(item: item, appState: appState) {
                    var updated = item; updated.isBought.toggle(); viewModel.updateShoppingItem(updated)
                }
                .onTapGesture { editItem = item }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) { viewModel.deleteShoppingItem(item) } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
    }
}

struct ShoppingItemCard: View {
    var item: ShoppingItem
    var appState: AppState
    var onToggle: () -> Void
    @State private var checking = false

    var body: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { checking = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { checking = false }
                onToggle()
            } label: {
                Image(systemName: item.isBought ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundColor(item.isBought ? .accentGreen : .textMuted)
                    .scaleEffect(checking ? 1.25 : 1.0)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(item.isBought ? .textMuted : .textPrimary)
                    .strikethrough(item.isBought)
                HStack(spacing: 10) {
                    Text("\(String(format: "%.0f", item.quantity)) \(item.unit)")
                        .font(.system(size: 12)).foregroundColor(.textSecondary)
                    if !item.roomName.isEmpty {
                        Text(item.roomName).font(.system(size: 12)).foregroundColor(.textSecondary)
                    }
                    if !item.store.isEmpty {
                        Text(item.store).font(.system(size: 11)).foregroundColor(.textMuted)
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                if item.estimatedPrice > 0 {
                    Text("\(appState.currencySymbol)\(String(format: "%.0f", item.estimatedPrice * item.quantity))")
                        .font(.system(size: 14, weight: .bold)).foregroundColor(.accentOrange)
                }
                StatusBadge(text: item.urgency.rawValue, color: item.urgency.color)
            }
        }
        .padding(14)
        .cardStyle()
        .opacity(item.isBought ? 0.6 : 1)
    }
}

// MARK: - Add Shopping Item
struct AddShoppingItemView: View {
    var projectId: UUID
    var existing: ShoppingItem? = nil
    var onSave: (ShoppingItem) -> Void
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.presentationMode) var dismiss

    @State private var name = ""
    @State private var roomName = ""
    @State private var quantity = "1"
    @State private var unit = "pcs"
    @State private var price = ""
    @State private var store = ""
    @State private var urgency: ShoppingUrgency = .thisWeek
    @State private var showError = false

    let units = ["pcs", "m", "m²", "L", "kg", "bag", "box", "roll", "set"]

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    BFTextField(placeholder: "Item Name", text: $name, icon: "cart")
                    BFTextField(placeholder: "Room (optional)", text: $roomName, icon: "door.left.hand.open")

                    HStack(spacing: 10) {
                        BFTextField(placeholder: "Qty", text: $quantity, icon: "number", keyboardType: .decimalPad)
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
                    BFTextField(placeholder: "Store", text: $store, icon: "storefront")

                    // Urgency
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Priority").font(.system(size: 13, weight: .semibold)).foregroundColor(.textSecondary)
                        HStack(spacing: 8) {
                            ForEach(ShoppingUrgency.allCases, id: \.self) { u in
                                Button { urgency = u } label: {
                                    Text(u.rawValue)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(urgency == u ? .white : u.color)
                                        .padding(.horizontal, 12).padding(.vertical, 8)
                                        .background(urgency == u ? u.color : u.color.opacity(0.15))
                                        .cornerRadius(10)
                                }
                            }
                        }
                    }

                    Button(existing == nil ? "Add to List" : "Save Changes") {
                        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { showError = true; return }
                        var item = existing ?? ShoppingItem(projectId: projectId, name: name)
                        item.name = name; item.roomName = roomName
                        item.quantity = Double(quantity) ?? 1; item.unit = unit
                        item.estimatedPrice = Double(price) ?? 0; item.store = store; item.urgency = urgency
                        onSave(item)
                        dismiss.wrappedValue.dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .alert("Please enter an item name.", isPresented: $showError) {
                        Button("OK", role: .cancel) {}
                    }

                    Spacer(minLength: 40)
                }
                .padding(20)
            }
        }
        .navigationTitle(existing == nil ? "Add Item" : "Edit Item")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") { dismiss.wrappedValue.dismiss() }.foregroundColor(.textSecondary)
            }
        }
        .onAppear {
            if let i = existing {
                name = i.name; roomName = i.roomName
                quantity = String(format: "%.0f", i.quantity); unit = i.unit
                price = i.estimatedPrice > 0 ? String(format: "%.2f", i.estimatedPrice) : ""
                store = i.store; urgency = i.urgency
            }
        }
    }
}
