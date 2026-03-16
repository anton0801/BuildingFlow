import SwiftUI

struct ContractorsView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showAdd = false
    @State private var editContractor: Contractor? = nil
    @State private var searchText = ""

    var project: Project? { viewModel.selectedProject }

    var contractors: [Contractor] {
        guard let p = project else { return [] }
        var list = viewModel.contractors(for: p)
        if !searchText.isEmpty {
            list = list.filter { $0.name.localizedCaseInsensitiveContains(searchText) || $0.type.localizedCaseInsensitiveContains(searchText) }
        }
        return list
    }

    let contractorTypes = ["Electrician", "Plumber", "Painter", "Tiler", "Carpenter", "Builder", "Architect", "Designer", "General Contractor", "Other"]

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                // Search
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundColor(.textMuted)
                    TextField("", text: $searchText)
                        .placeholder(when: searchText.isEmpty) { Text("Search contractors...").foregroundColor(.textMuted) }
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

                if contractors.isEmpty {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "person.2").font(.system(size: 44, weight: .light)).foregroundColor(.textMuted)
                        Text("No contractors yet").font(.system(size: 18, weight: .semibold)).foregroundColor(.textPrimary)
                        Button("Add Contractor") { showAdd = true }
                            .buttonStyle(PrimaryButtonStyle(color: .accentYellow))
                            .frame(maxWidth: 220)
                    }
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 12) {
                            ForEach(contractors) { contractor in
                                ContractorCard(contractor: contractor)
                                    .onTapGesture { editContractor = contractor }
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) { viewModel.deleteContractor(contractor) } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                    .swipeActions(edge: .leading) {
                                        Button {
                                            callPhone(contractor.phone)
                                        } label: {
                                            Label("Call", systemImage: "phone.fill")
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
        .navigationTitle("Contractors")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAdd = true } label: {
                    Image(systemName: "plus.circle.fill").font(.system(size: 22)).foregroundColor(.accentYellow)
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            NavigationView {
                AddContractorView(projectId: project?.id ?? UUID()) { c in viewModel.addContractor(c) }
            }
        }
        .sheet(item: $editContractor) { c in
            NavigationView {
                AddContractorView(projectId: c.projectId, existing: c) { updated in viewModel.updateContractor(updated) }
            }
        }
    }

    func callPhone(_ phone: String) {
        let cleaned = phone.filter { "0123456789+".contains($0) }
        guard !cleaned.isEmpty, let url = URL(string: "tel://\(cleaned)") else { return }
        UIApplication.shared.open(url)
    }
}

struct ContractorCard: View {
    var contractor: Contractor

    var typeColor: Color {
        let colors: [Color] = [.accentOrange, .accentCyan, .accentGreen, .accentYellow, Color(hex: "A78BFA")]
        let hash = abs(contractor.type.hashValue)
        return colors[hash % colors.count]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(typeColor.opacity(0.15))
                        .frame(width: 48, height: 48)
                    Text(String(contractor.name.prefix(2)).uppercased())
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(typeColor)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(contractor.name)
                        .font(.system(size: 16, weight: .bold)).foregroundColor(.textPrimary)
                    if !contractor.type.isEmpty {
                        StatusBadge(text: contractor.type, color: typeColor)
                    }
                }
                Spacer()

                if !contractor.phone.isEmpty {
                    Button {
                        let cleaned = contractor.phone.filter { "0123456789+".contains($0) }
                        guard !cleaned.isEmpty, let url = URL(string: "tel://\(cleaned)") else { return }
                        UIApplication.shared.open(url)
                    } label: {
                        Image(systemName: "phone.circle.fill")
                            .font(.system(size: 30))
                            .foregroundColor(.accentGreen)
                    }
                }
            }

            if !contractor.service.isEmpty || !contractor.room.isEmpty || !contractor.costNote.isEmpty {
                Divider().background(Color.borderColor)
                VStack(alignment: .leading, spacing: 6) {
                    if !contractor.service.isEmpty {
                        infoRow(icon: "wrench.and.screwdriver", text: contractor.service)
                    }
                    if !contractor.room.isEmpty {
                        infoRow(icon: "door.left.hand.open", text: contractor.room)
                    }
                    if !contractor.costNote.isEmpty {
                        infoRow(icon: "dollarsign.circle", text: contractor.costNote, color: .accentOrange)
                    }
                }
            }

            if !contractor.phone.isEmpty {
                Text(contractor.phone)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.accentCyan)
            }

            if !contractor.comments.isEmpty {
                Text(contractor.comments)
                    .font(.system(size: 12))
                    .foregroundColor(.textMuted)
                    .lineLimit(2)
            }
        }
        .padding(16)
        .cardStyle()
    }

    func infoRow(icon: String, text: String, color: Color = .textSecondary) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 12)).foregroundColor(.textMuted)
            Text(text).font(.system(size: 13)).foregroundColor(color)
        }
    }
}

// MARK: - Add Contractor
struct AddContractorView: View {
    var projectId: UUID
    var existing: Contractor? = nil
    var onSave: (Contractor) -> Void
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.presentationMode) var dismiss

    @State private var name = ""
    @State private var type = ""
    @State private var phone = ""
    @State private var service = ""
    @State private var room = ""
    @State private var costNote = ""
    @State private var comments = ""
    @State private var showError = false

    let contractorTypes = ["Electrician", "Plumber", "Painter", "Tiler", "Carpenter", "Builder", "Architect", "Interior Designer", "General Contractor", "Other"]

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    BFTextField(placeholder: "Full Name", text: $name, icon: "person")

                    // Type quick select
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Type").font(.system(size: 13, weight: .semibold)).foregroundColor(.textSecondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(contractorTypes, id: \.self) { t in
                                    Button { type = t } label: {
                                        Text(t)
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundColor(type == t ? .white : .textSecondary)
                                            .padding(.horizontal, 12).padding(.vertical, 8)
                                            .background(type == t ? Color.accentYellow : Color.bgSecondary)
                                            .cornerRadius(10)
                                    }
                                }
                            }
                        }
                        BFTextField(placeholder: "Or type custom...", text: $type, icon: "tag")
                    }

                    BFTextField(placeholder: "Phone Number", text: $phone, icon: "phone", keyboardType: .phonePad)
                    BFTextField(placeholder: "Service Description", text: $service, icon: "wrench.and.screwdriver")
                    BFTextField(placeholder: "Room(s)", text: $room, icon: "door.left.hand.open")
                    BFTextField(placeholder: "Cost / Rate", text: $costNote, icon: "dollarsign.circle")
                    BFTextEditor(placeholder: "Comments...", text: $comments)

                    Button(existing == nil ? "Add Contractor" : "Save Changes") {
                        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { showError = true; return }
                        var c = existing ?? Contractor(projectId: projectId, name: name)
                        c.name = name; c.type = type; c.phone = phone; c.service = service
                        c.room = room; c.costNote = costNote; c.comments = comments
                        onSave(c)
                        dismiss.wrappedValue.dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle(color: .accentYellow))
                    .alert("Please enter a name.", isPresented: $showError) {
                        Button("OK", role: .cancel) {}
                    }

                    Spacer(minLength: 40)
                }
                .padding(20)
            }
        }
        .navigationTitle(existing == nil ? "Add Contractor" : "Edit Contractor")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") { dismiss.wrappedValue.dismiss() }.foregroundColor(.textSecondary)
            }
        }
        .onAppear {
            if let c = existing {
                name = c.name; type = c.type; phone = c.phone; service = c.service
                room = c.room; costNote = c.costNote; comments = c.comments
            }
        }
    }
}
