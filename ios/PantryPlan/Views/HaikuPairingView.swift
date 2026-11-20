import SwiftUI

struct HaikuPairingView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var error: String?
    @State private var checking = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("On your Mac, open Start Haiku for iPhone. Keep the Mac and iPhone on the same Wi-Fi.")
                    SecureField("Paste the pairing link", text: $code)
                        .accessibilityLabel("Pairing link from your Mac")
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    Button(checking ? "Checking connection…" : "Save pairing") {
                        checking = true
                        error = nil
                        let input = code
                        Task { @MainActor in
                            defer { checking = false }
                            do {
                                let pair = try HaikuPairing(code: input)
                                try await pair.client.checkPairing()
                                try HaikuPairing.save(input)
                                dismiss()
                            } catch { self.error = error.localizedDescription }
                        }
                    }
                    .disabled(checking || code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if let error { Text(error).font(.footnote).foregroundStyle(Color.danger) }
                } footer: {
                    Text("The link lasts for this Mac session. Your Anthropic API key stays on the Mac.")
                }
            }
            .screenBackground()
            .navigationTitle("Connect Haiku")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}
