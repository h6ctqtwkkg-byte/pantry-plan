import AVFoundation
import PhotosUI
import SwiftUI
import UIKit

/// Real photos of the dinners. Two kinds, both of the actual recipe as cooked:
/// - **Built-in:** taken by the Easy Dinners team cooking the recipe as written, added to the app as
///   `dinner-<id>` images (see scripts/add-dinner-photos.sh).
/// - **Your photo:** taken by the household in Cook after making the dinner. It stays on this phone.
/// A household photo wins over a built-in one; with neither, the dinner shows its drawing.
enum DinnerPhotos {
    /// Bumped whenever a household photo changes, so views that show photos redraw.
    static let revisionKey = "kitchen.dinnerPhotos.revision"
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 24 * 1024 * 1024
        return cache
    }()

    enum Kind: String {
        case dish, recipe
        var longestSide: CGFloat { self == .dish ? 1_200 : 2_600 }
    }

    private static var folder: URL? {
        guard let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        var url = base.appendingPathComponent("DinnerPhotos", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try url.setResourceValues(values)
            return url
        } catch { return nil }
    }

    private static func file(_ recipeID: String, kind: Kind) -> URL? {
        let safe = recipeID.filter { $0.isLetter || $0.isNumber || $0 == "-" }
        guard !safe.isEmpty, safe == recipeID else { return nil }
        guard let folder else { return nil }
        if kind == .dish { return folder.appendingPathComponent(safe + ".jpg") }
        let references = folder.appendingPathComponent("References", isDirectory: true)
        try? FileManager.default.createDirectory(at: references, withIntermediateDirectories: true)
        return references.appendingPathComponent(safe + ".jpg")
    }

    private static func cacheKey(_ recipeID: String, _ kind: Kind) -> NSString {
        "\(kind.rawValue):\(recipeID)" as NSString
    }

    static func householdPhoto(_ recipeID: String, kind: Kind = .dish) -> UIImage? {
        let key = cacheKey(recipeID, kind)
        if let hit = cache.object(forKey: key) { return hit }
        guard let url = file(recipeID, kind: kind), let image = UIImage(contentsOfFile: url.path) else { return nil }
        let cost = (image.cgImage?.bytesPerRow ?? 0) * (image.cgImage?.height ?? 0)
        cache.setObject(image, forKey: key, cost: cost)
        return image
    }

    static func builtInPhoto(_ recipeID: String) -> UIImage? { UIImage(named: "dinner-" + recipeID) }

    static func photo(_ recipeID: String) -> (image: UIImage, isHousehold: Bool)? {
        if let mine = householdPhoto(recipeID) { return (mine, true) }
        if let ours = builtInPhoto(recipeID) { return (ours, false) }
        return nil
    }

    /// Resize with a scale of 1 so the pixel limit also applies on Retina displays.
    /// Rendering a new image strips source metadata from the stored JPEG.
    static func save(_ image: UIImage, for recipeID: String, kind: Kind = .dish) throws {
        guard let url = file(recipeID, kind: kind) else { throw ValidationError("This dinner can’t have a photo.", field: "photo") }
        let longest = max(image.size.width, image.size.height)
        let scale = min(1, kind.longestSide / max(longest, 1))
        let size = CGSize(width: max(1, image.size.width * scale), height: max(1, image.size.height * scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let data = resized.jpegData(compressionQuality: kind == .recipe ? 0.92 : 0.8) else {
            throw ValidationError("That photo couldn’t be saved.", field: "photo")
        }
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        cache.removeObject(forKey: cacheKey(recipeID, kind))
        bump()
    }

    static func remove(_ recipeID: String, kind: Kind = .dish) {
        if let url = file(recipeID, kind: kind) { try? FileManager.default.removeItem(at: url) }
        cache.removeObject(forKey: cacheKey(recipeID, kind))
        bump()
    }

    private static func bump() {
        UserDefaults.standard.set(UserDefaults.standard.integer(forKey: revisionKey) + 1, forKey: revisionKey)
    }
}

/// The same camera and photo picker are used for a dish photo and a recipe reference.
struct DinnerPhotoPicker: View {
    let title: String
    let hasPhoto: Bool
    let onPhoto: (UIImage) throws -> Void
    let removePhoto: () -> Void
    @Environment(\.openURL) private var openURL
    @State private var picking: PhotosPickerItem?
    @State private var showLibrary = false
    @State private var showCamera = false
    @State private var cameraDenied = false
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Menu {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button("Take a photo", systemImage: "camera", action: openCamera)
                }
                Button("Choose from Photos", systemImage: "photo.on.rectangle") { showLibrary = true }
                if hasPhoto { Button("Remove photo", systemImage: "trash", role: .destructive, action: removePhoto) }
            } label: {
                Label(title, systemImage: "camera")
                    .frame(minHeight: 44)
            }
            if let problem { WarningText(text: problem) }
        }
        .photosPicker(isPresented: $showLibrary, selection: $picking, matching: .images)
        .task(id: picking) {
            guard let item = picking else { return }
            if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                if !Task.isCancelled { store(image) }
            } else if !Task.isCancelled {
                problem = "That photo couldn’t be opened."
            }
            if !Task.isCancelled { picking = nil }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraCapture { image in
                showCamera = false
                if let image { store(image) }
            }
            .ignoresSafeArea()
        }
        .alert("Camera access is off", isPresented: $cameraDenied) {
            Button("Choose from Photos") { showLibrary = true }
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            Button("Cancel", role: .cancel) {}
        } message: { Text("Allow camera access in Settings to take a photo in Easy Dinners.") }
    }

    private func openCamera() {
        Task { @MainActor in
            switch AVCaptureDevice.authorizationStatus(for: .video) {
            case .authorized: showCamera = true
            case .notDetermined:
                if await AVCaptureDevice.requestAccess(for: .video) { showCamera = true }
                else { cameraDenied = true }
            default: cameraDenied = true
            }
        }
    }

    private func store(_ image: UIImage) {
        do { try onPhoto(image); problem = nil }
        catch { problem = (error as? ValidationError)?.message ?? "That photo couldn’t be saved." }
    }
}

struct DinnerPhotoButton: View {
    let recipeID: String
    let recipeName: String
    @AppStorage(DinnerPhotos.revisionKey) private var revision = 0

    var body: some View {
        let _ = revision
        let has = DinnerPhotos.householdPhoto(recipeID) != nil
        DinnerPhotoPicker(title: has ? "Change your photo" : "Add a photo of your dinner", hasPhoto: has,
                          onPhoto: { try DinnerPhotos.save($0, for: recipeID) },
                          removePhoto: { DinnerPhotos.remove(recipeID) })
            .buttonStyle(ChipStyle())
            .accessibilityHint("Your photo shows for \(recipeName) on this phone only")
    }
}

struct RecipePhotoSheet: View {
    @Environment(\.dismiss) private var dismiss
    let image: UIImage

    var body: some View {
        NavigationStack {
            ZoomableRecipePhoto(image: image)
                .background(Color.canvas)
                .navigationTitle("Recipe photo").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

private struct ZoomableRecipePhoto: UIViewRepresentable {
    let image: UIImage

    func makeUIView(context: Context) -> UIScrollView {
        let scroll = UIScrollView()
        let photo = UIImageView(image: image)
        photo.translatesAutoresizingMaskIntoConstraints = false
        photo.contentMode = .scaleAspectFit
        photo.isAccessibilityElement = true
        photo.accessibilityLabel = "Photo of your recipe"
        scroll.addSubview(photo)
        NSLayoutConstraint.activate([
            photo.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            photo.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            photo.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            photo.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            photo.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
            photo.heightAnchor.constraint(equalTo: photo.widthAnchor, multiplier: image.size.height / max(image.size.width, 1))
        ])
        scroll.maximumZoomScale = 4
        scroll.delegate = context.coordinator
        context.coordinator.photo = photo
        return scroll
    }

    func updateUIView(_ scroll: UIScrollView, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, UIScrollViewDelegate {
        weak var photo: UIImageView?
        func viewForZooming(in scrollView: UIScrollView) -> UIView? { photo }
    }
}

/// The system camera, for one photo.
private struct CameraCapture: UIViewControllerRepresentable {
    let done: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(done: done) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let done: (UIImage?) -> Void
        init(done: @escaping (UIImage?) -> Void) { self.done = done }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            done(info[.originalImage] as? UIImage)
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { done(nil) }
    }
}
