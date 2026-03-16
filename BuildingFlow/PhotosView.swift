import SwiftUI
import UIKit

struct PhotosView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showPicker = false
    @State private var selectedPhase: PhotoPhase? = nil
    @State private var selectedPhoto: RenovationPhoto? = nil
    @State private var newPhase: PhotoPhase = .progress
    @State private var newRoomName = ""
    @State private var newNote = ""
    @State private var pickedImage: UIImage? = nil
    @State private var showAddSheet = false

    var project: Project? { viewModel.selectedProject }

    var photos: [RenovationPhoto] {
        guard let p = project else { return [] }
        var list = viewModel.photos(for: p)
        if let phase = selectedPhase { list = list.filter { $0.phase == phase } }
        return list.sorted { $0.date > $1.date }
    }

    let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            VStack(spacing: 0) {
                // Phase filter
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        phaseChip(label: "All", color: .textSecondary, isSelected: selectedPhase == nil) {
                            selectedPhase = nil
                        }
                        ForEach(PhotoPhase.allCases, id: \.self) { phase in
                            phaseChip(label: phase.rawValue, color: phase.color, isSelected: selectedPhase == phase) {
                                selectedPhase = selectedPhase == phase ? nil : phase
                            }
                        }
                    }
                    .padding(.horizontal, 20).padding(.vertical, 12)
                }

                if photos.isEmpty {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "photo.on.rectangle").font(.system(size: 44, weight: .light)).foregroundColor(.textMuted)
                        Text("No photos yet").font(.system(size: 18, weight: .semibold)).foregroundColor(.textPrimary)
                        Text("Document your renovation progress with photos.")
                            .font(.system(size: 14)).foregroundColor(.textSecondary).multilineTextAlignment(.center)
                        Button("Add Photo") { showAddSheet = true }
                            .buttonStyle(PrimaryButtonStyle(color: .accentOrange))
                            .frame(maxWidth: 200)
                    }
                    .padding(.horizontal, 40)
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVGrid(columns: columns, spacing: 4) {
                            ForEach(photos) { photo in
                                photoThumbnail(photo: photo)
                                    .onTapGesture { selectedPhoto = photo }
                            }
                        }
                        .padding(4)
                        Spacer(minLength: 80)
                    }
                }
            }
        }
        .navigationTitle("Photos")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAddSheet = true } label: {
                    Image(systemName: "plus.circle.fill").font(.system(size: 22)).foregroundColor(.accentOrange)
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            NavigationView {
                AddPhotoView(projectId: project?.id ?? UUID()) { photo in
                    viewModel.addPhoto(photo)
                }
            }
        }
        .sheet(item: $selectedPhoto) { photo in
            PhotoDetailView(photo: photo) {
                viewModel.deletePhoto(photo)
            }
        }
    }

    func photoThumbnail(photo: RenovationPhoto) -> some View {
        ZStack(alignment: .bottomLeading) {
            if let img = UIImage(data: photo.imageData) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(minWidth: 0, maxWidth: .infinity)
                    .aspectRatio(1, contentMode: .fill)
                    .clipped()
            } else {
                Rectangle()
                    .fill(Color.bgCard)
                    .aspectRatio(1, contentMode: .fill)
                    .overlay(Image(systemName: "photo").foregroundColor(.textMuted))
            }

            StatusBadge(text: photo.phase.rawValue, color: photo.phase.color)
                .padding(6)
        }
        .cornerRadius(8)
        .clipped()
    }

    func phaseChip(label: String, color: Color, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(isSelected ? .white : color)
                .padding(.horizontal, 14).padding(.vertical, 7)
                .background(isSelected ? color : color.opacity(0.15))
                .cornerRadius(20)
        }
    }
}

// MARK: - Photo Detail
struct PhotoDetailView: View {
    var photo: RenovationPhoto
    var onDelete: () -> Void
    @Environment(\.presentationMode) var dismiss
    @State private var showDeleteAlert = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss.wrappedValue.dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.white.opacity(0.8))
                    }
                    Spacer()
                    Button { showDeleteAlert = true } label: {
                        Image(systemName: "trash.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(Color(hex: "EF4444").opacity(0.8))
                    }
                }
                .padding(.horizontal, 20).padding(.top, 16)

                Spacer()

                if let img = UIImage(data: photo.imageData) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                }

                Spacer()

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        StatusBadge(text: photo.phase.rawValue, color: photo.phase.color)
                        if !photo.roomName.isEmpty {
                            Text(photo.roomName).font(.system(size: 13)).foregroundColor(.textSecondary)
                        }
                        Spacer()
                        Text(photo.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.system(size: 12)).foregroundColor(.textSecondary)
                    }
                    if !photo.note.isEmpty {
                        Text(photo.note).font(.system(size: 14)).foregroundColor(.white)
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 40)
            }
        }
        .alert("Delete Photo", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                onDelete()
                dismiss.wrappedValue.dismiss()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

// MARK: - Add Photo
struct AddPhotoView: View {
    var projectId: UUID
    var onSave: (RenovationPhoto) -> Void
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.presentationMode) var dismiss

    @State private var phase: PhotoPhase = .progress
    @State private var roomName = ""
    @State private var note = ""
    @State private var showImagePicker = false
    @State private var selectedImage: UIImage? = nil
    @State private var showError = false

    var rooms: [Room] { viewModel.rooms.filter { $0.projectId == projectId } }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    // Photo selector
                    Button { showImagePicker = true } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.bgCard)
                                .frame(height: 220)
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.borderColor, lineWidth: 1.5))
                            if let img = selectedImage {
                                Image(uiImage: img)
                                    .resizable().scaledToFill()
                                    .frame(height: 220)
                                    .clipped()
                                    .cornerRadius(16)
                            } else {
                                VStack(spacing: 12) {
                                    Image(systemName: "camera.circle.fill")
                                        .font(.system(size: 48)).foregroundColor(.accentOrange)
                                    Text("Tap to select photo")
                                        .font(.system(size: 14, weight: .medium)).foregroundColor(.textSecondary)
                                }
                            }
                        }
                    }

                    // Phase
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Phase").font(.system(size: 13, weight: .semibold)).foregroundColor(.textSecondary)
                        HStack(spacing: 8) {
                            ForEach(PhotoPhase.allCases, id: \.self) { p in
                                Button { phase = p } label: {
                                    Text(p.rawValue)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(phase == p ? .white : p.color)
                                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                                        .background(phase == p ? p.color : p.color.opacity(0.15))
                                        .cornerRadius(12)
                                }
                            }
                        }
                    }

                    // Room
                    if !rooms.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Room").font(.system(size: 13, weight: .semibold)).foregroundColor(.textSecondary)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    Button { roomName = "" } label: {
                                        Text("General")
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundColor(roomName.isEmpty ? .white : .textSecondary)
                                            .padding(.horizontal, 12).padding(.vertical, 8)
                                            .background(roomName.isEmpty ? Color.accentCyan : Color.bgSecondary)
                                            .cornerRadius(10)
                                    }
                                    ForEach(rooms) { room in
                                        Button { roomName = room.name } label: {
                                            Text(room.name)
                                                .font(.system(size: 13, weight: .medium))
                                                .foregroundColor(roomName == room.name ? .white : .textSecondary)
                                                .padding(.horizontal, 12).padding(.vertical, 8)
                                                .background(roomName == room.name ? Color.accentCyan : Color.bgSecondary)
                                                .cornerRadius(10)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    BFTextEditor(placeholder: "Note about this photo...", text: $note)

                    Button("Save Photo") {
                        guard let img = selectedImage, let data = img.jpegData(compressionQuality: 0.7) else {
                            showError = true; return
                        }
                        let photo = RenovationPhoto(projectId: projectId, roomName: roomName, phase: phase, imageData: data, note: note)
                        onSave(photo)
                        dismiss.wrappedValue.dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle(color: .accentOrange))
                    .alert("Please select a photo first.", isPresented: $showError) {
                        Button("OK", role: .cancel) {}
                    }

                    Spacer(minLength: 40)
                }
                .padding(20)
            }
        }
        .navigationTitle("Add Photo")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") { dismiss.wrappedValue.dismiss() }.foregroundColor(.textSecondary)
            }
        }
        .sheet(isPresented: $showImagePicker) {
            ImagePickerView(image: $selectedImage)
        }
    }
}

// MARK: - UIImagePickerController Wrapper
struct ImagePickerView: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.presentationMode) var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        var parent: ImagePickerView
        init(_ parent: ImagePickerView) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage { parent.image = img }
            parent.dismiss.wrappedValue.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss.wrappedValue.dismiss()
        }
    }
}
