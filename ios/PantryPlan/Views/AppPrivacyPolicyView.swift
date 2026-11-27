import SwiftUI

struct AppPrivacyPolicyView: View {
    var body: some View {
        List {
            Section("On your iPhone") {
                Text("You can plan, shop and cook without an Easy Dinners account. Plans, grocery checkmarks, household recipes, prices and any photos you add are saved on your device. Receipt text is read on your device when you choose to scan a receipt.")
            }
            Section("Sharing and connected services") {
                Text("Your grocery list and the next dinner can appear on your paired Apple Watch and iPhone widgets. If you share a household list, Apple iCloud stores the groceries, amounts and checkmarks for the people you invite.")
                Text("When you use optional AI features, your request and the meal or grocery details needed to answer it go to the gateway you connect. A Mac paired with Claude Haiku can send that request to Anthropic. The core dinner finder also works offline.")
                Text("If you send a cart to Walmart, the app passes product identifiers and quantities to Walmart. Walmart handles your account and checkout.")
                Text("You choose when to share a grocery list, backup or pilot summary and where it goes.")
            }
            Section("Your choices") {
                Text("Remove an added photo from its photo menu. Turn off pilot progress in Help and more to clear its counts. Manage shared-list access in Shop. To end a Mac pairing session, stop the gateway on your Mac.")
                Text("Local app data stays until you remove it or delete the app. Manage copies you exported wherever you saved or sent them.")
            }
        }
        .screenBackground()
        .navigationTitle("Privacy policy")
        .navigationBarTitleDisplayMode(.inline)
    }
}
