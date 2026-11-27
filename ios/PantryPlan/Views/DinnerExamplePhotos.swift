import SwiftUI
import UIKit

/// A photo of the type of dish, used only in dinner discovery. Recipe and household photos take priority.
struct DinnerExamplePhoto: Decodable, Identifiable {
    let asset: String
    let recipeIDs: [String]
    let title: String
    let author: String
    let source: URL
    let license: String
    let licenseURL: URL?

    var id: String { asset }

    static let byRecipe: [String: DinnerExamplePhoto] = {
        guard let url = Bundle.main.url(forResource: "DinnerExamplePhotoCredits", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let entries = try? JSONDecoder().decode([Self].self, from: data) else { return [:] }
        var photos: [String: Self] = [:]
        for entry in entries {
            for recipeID in entry.recipeIDs { photos[recipeID] = entry }
        }
        return photos
    }()
}

struct DinnerSuggestionPhoto {
    let recipeID: String
    let example: DinnerExamplePhoto?
    private let image: UIImage?

    init(recipeID: String) {
        self.recipeID = recipeID
        if let actual = DinnerPhotos.photo(recipeID) {
            image = actual.image
            example = nil
        } else if let match = DinnerExamplePhoto.byRecipe[recipeID], let photo = UIImage(named: match.asset) {
            image = photo
            example = match
        } else {
            image = nil
            example = nil
        }
    }

    @ViewBuilder func picture(size: CGFloat) -> some View {
        if let image {
            Image(uiImage: image).resizable().scaledToFill()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)
        } else {
            DinnerPictureTile(recipeID: recipeID, size: size)
        }
    }
}

struct DinnerExamplePhotoCredits: View {
    @Environment(\.dismiss) private var dismiss
    let photo: DinnerExamplePhoto

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("\(photo.title) by \(photo.author)")
                    Link("Original photo", destination: photo.source)
                    if let url = photo.licenseURL {
                        Link(photo.license, destination: url)
                    } else {
                        Text(photo.license)
                    }
                } footer: {
                    Text("The photo shows the type of dish. Easy Dinners cropped and resized it.")
                }
            }
            .navigationTitle("Example photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentedTint()
    }
}
