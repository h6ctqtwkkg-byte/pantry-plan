import PhotosUI
import SwiftUI
import UIKit

/// Real photos of the dinners. Two kinds, both of the actual recipe as cooked:
/// - **Built-in:** taken by the Pantry Plan team cooking the recipe as written, added to the app as
///   `dinner-<id>` images (see scripts/add-dinner-photos.sh).
/// - **Your photo:** taken by the household in Cook after making the dinner. It stays on this phone.
/// A household photo wins over a built-in one; with neither, the dinner shows its drawing.
enum DinnerPhotos {
    /// Bumped whenever a household photo changes, so views that show photos redraw.
    static let revisionKey = "kitchen.dinnerPhotos.revision"
    private static let cache = NSCache<NSString, UIImage>()

    private static var folder: URL? {
        guard let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        let url = base.appendingPathComponent("DinnerPhotos", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private static func file(_ recipeID: String) -> URL? {
        let safe = recipeID.filter { $0.isLetter || $0.isNumber || $0 == "-" }
        guard !safe.isEmpty else { return nil }
        return folder?.appendingPathComponent(safe + ".jpg")
    }

    static func householdPhoto(_ recipeID: String) -> UIImage? {
        let key = "mine:" + recipeID as NSString
        if let hit = cache.object(forKey: key) { return hit }
        guard let url = file(recipeID), let image = UIImage(contentsOfFile: url.path) else { return nil }
        cache.setObject(image, forKey: key)
        return image
    }

    static func builtInPhoto(_ recipeID: String) -> UIImage? { UIImage(named: "dinner-" + recipeID) }

    static func photo(_ recipeID: String) -> (image: UIImage, isHousehold: Bool)? {
        if let mine = householdPhoto(recipeID) { return (mine, true) }
        if let ours = builtInPhoto(recipeID) { return (ours, false) }
        return nil
    }

    /// Saves a household photo, scaled down to 1200 points on the long side so it stays small.
    static func save(_ image: UIImage, for recipeID: String) throws {
        guard let url = file(recipeID) else { throw ValidationError("This dinner can’t have a photo.", field: "photo") }
        let longest = max(image.size.width, image.size.height)
        let scale = min(1, 1200 / max(longest, 1))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let resized = UIGraphicsImageRenderer(size: size).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        guard let data = resized.jpegData(compressionQuality: 0.8) else { throw ValidationError("That photo couldn’t be saved.", field: "photo") }
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        cache.removeObject(forKey: "mine:" + recipeID as NSString)
        bump()
    }

    static func remove(_ recipeID: String) {
        if let url = file(recipeID) { try? FileManager.default.removeItem(at: url) }
        cache.removeObject(forKey: "mine:" + recipeID as NSString)
        bump()
    }

    private static func bump() {
        UserDefaults.standard.set(UserDefaults.standard.integer(forKey: revisionKey) + 1, forKey: revisionKey)
    }
}

/// Add, replace or remove the household's own photo of a dinner, from the camera or the library.
struct DinnerPhotoButton: View {
    let recipeID: String
    let recipeName: String
    @AppStorage(DinnerPhotos.revisionKey) private var revision = 0
    @State private var picking: PhotosPickerItem?
    @State private var showLibrary = false
    @State private var showCamera = false
    @State private var problem: String?

    var body: some View {
        let _ = revision
        let has = DinnerPhotos.householdPhoto(recipeID) != nil
        VStack(alignment: .leading, spacing: 6) {
            Menu {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button { showCamera = true } label: { Label("Take a photo", systemImage: "camera") }
                }
                Button { showLibrary = true } label: { Label("Choose from Photos", systemImage: "photo.on.rectangle") }
                if has {
                    Button(role: .destructive) { DinnerPhotos.remove(recipeID) } label: { Label("Remove your photo", systemImage: "trash") }
                }
            } label: {
                Label(has ? "Change your photo" : "Add a photo of your dinner", systemImage: "camera")
            }
            .buttonStyle(ChipStyle())
            .accessibilityHint("Your photo shows for \(recipeName) on this phone only")
            if let problem { WarningText(text: problem) }
        }
        .photosPicker(isPresented: $showLibrary, selection: $picking, matching: .images)
        .onChange(of: picking) { _, item in
            guard let item else { return }
            Task { @MainActor in
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    store(image)
                } else {
                    problem = "That photo couldn’t be opened."
                }
                picking = nil
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraCapture { image in
                showCamera = false
                if let image { store(image) }
            }
            .ignoresSafeArea()
        }
    }

    private func store(_ image: UIImage) {
        do { try DinnerPhotos.save(image, for: recipeID); problem = nil }
        catch { problem = (error as? ValidationError)?.message ?? "That photo couldn’t be saved." }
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
