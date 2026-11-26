import SwiftUI
import UIKit
import Vision

/// Reads a receipt photo on the phone with Apple's text recognition. Nothing is uploaded.
enum ReceiptReader {
    static func lines(from data: Data) async -> [String] {
        guard let image = UIImage(data: data), let cgImage = image.cgImage else { return [] }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = .accurate
                request.usesLanguageCorrection = false
                do {
                    try VNImageRequestHandler(cgImage: cgImage, orientation: orientation).perform([request])
                    continuation.resume(returning: rows(request.results ?? []))
                } catch {
                    continuation.resume(returning: [])
                }
            }
        }
    }

    /// Receipts print the item on the left and the price on the right; Vision reads them as separate
    /// pieces. Pieces at the same height are joined into one printed row, left to right.
    private static func rows(_ observations: [VNRecognizedTextObservation]) -> [String] {
        let pieces = observations.compactMap { o -> (box: CGRect, text: String)? in
            o.topCandidates(1).first.map { (o.boundingBox, $0.string) }
        }.sorted { $0.box.midY > $1.box.midY }
        var rows: [[(box: CGRect, text: String)]] = []
        for piece in pieces {
            if let last = rows.last?.first, abs(last.box.midY - piece.box.midY) < max(last.box.height, piece.box.height) * 0.6 {
                rows[rows.count - 1].append(piece)
            } else {
                rows.append([piece])
            }
        }
        return rows.map { $0.sorted { $0.box.minX < $1.box.minX }.map(\.text).joined(separator: " ") }
    }
}

private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}

/// Confirm prices read from a receipt, one grocery at a time. Suggestions are only a starting point.
struct ReceiptPriceReview: View {
    let lines: [BasketLine]
    let receipt: [ReceiptLine]
    let save: ([String: Int], Bool) -> Void
    @State private var values: [String: String] = [:]
    @State private var matchesPilotStore = false
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section {
                if receipt.isEmpty {
                    WarningText(text: "No prices could be read from that photo. Try a flat, well-lit photo of the whole receipt, or type the prices instead.")
                } else {
                    Text("Check each price. Use it only if the package is the same size as the one listed, and use the price of one package.")
                }
                Toggle("These prices are for matching packages from \(PriceMemory.pilotStoreName)", isOn: $matchesPilotStore)
            }
            ForEach(lines) { line in
                let found = ReceiptParser.suggestion(for: line.ingredientId, in: receipt)
                VStack(alignment: .leading, spacing: 4) {
                    Text(line.name).font(.headline)
                    Text(line.packageLabel).font(.subheadline).foregroundStyle(Color.inkSecondary)
                    TextField("Price for one package", text: Binding(get: { values[line.id] ?? "" }, set: { values[line.id] = $0 }))
                        .keyboardType(.decimalPad).frame(minHeight: 44)
                    Text(found.map { "From the receipt: \($0.text)" } ?? "Not found on the receipt. Leave blank or type it.")
                        .font(.footnote).foregroundStyle(Color.inkSecondary)
                }
            }
            if !receipt.isEmpty {
                Section {
                    DisclosureGroup("Everything read from the receipt (\(receipt.count))") {
                        ForEach(receipt) { line in
                            HStack {
                                Text(line.text).font(.footnote)
                                Spacer()
                                Text(formatCents(line.cents)).font(.footnote.weight(.semibold)).monospacedDigit()
                            }
                        }
                    }
                } footer: { Text("Read on this phone. The photo isn’t saved or sent anywhere.") }
            }
            if let error { Section { WarningText(text: error) } }
        }
        .screenBackground()
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Prices from receipt").navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard values.isEmpty else { return }
            for line in lines {
                if let found = ReceiptParser.suggestion(for: line.ingredientId, in: receipt) { values[line.id] = formatCents(found.cents) }
            }
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    do {
                        var prices: [String: Int] = [:]
                        for line in lines {
                            guard let raw = values[line.id], !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { continue }
                            prices[line.id] = try parseMoneyToCents(raw, field: line.name)
                        }
                        save(prices, matchesPilotStore)
                        dismiss()
                    } catch { self.error = error.localizedDescription }
                }
            }
        }
    }
}
