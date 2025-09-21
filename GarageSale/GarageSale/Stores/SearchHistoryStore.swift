import Foundation
import UIKit

@MainActor
final class SearchHistoryStore: ObservableObject {
    @Published private(set) var records: [SearchRecord] = []

    private let storageKey = "com.garagesale.history"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let userDefaults: UserDefaults
    private let maxStoredRecords = 50
    private let maxThumbnailBytes = 3_000_000 // stay below CFPreferences 4 MB limit

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        decoder.dateDecodingStrategy = .iso8601
        encoder.dateEncodingStrategy = .iso8601
        load()
    }

    func addRecord(image: UIImage?, description: String, results: [ValuationResult]) {
        let preparedImage = image.flatMap { prepareThumbnail(from: $0) }
        let record = SearchRecord(
            id: UUID(),
            createdAt: .now,
            queryDescription: description.isEmpty ? "Untitled scan" : description,
            results: results,
            thumbnailData: preparedImage
        )

        records.insert(record, at: 0)
        if records.count > maxStoredRecords {
            records = Array(records.prefix(maxStoredRecords))
        }
        persist()
    }

    func remove(at offsets: IndexSet) {
        records.remove(atOffsets: offsets)
        persist()
    }

    func clear() {
        records.removeAll()
        persist()
    }

    private func load() {
        guard let data = userDefaults.data(forKey: storageKey) else { return }
        do {
            let decoded = try decoder.decode([SearchRecord].self, from: data)
            records = decoded
        } catch {
            records = []
        }
    }

    private func persist() {
        do {
            let data = try encoder.encode(records)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            print("[SearchHistoryStore] Failed to persist history: \(error)")
        }
    }

    private func prepareThumbnail(from image: UIImage) -> Data? {
        let maxDimension: CGFloat = 512
        let targetSize: CGSize

        let largestSide = max(image.size.width, image.size.height)
        if largestSide <= maxDimension {
            targetSize = image.size
        } else {
            let scale = maxDimension / largestSide
            targetSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        }

        let rendererFormat = UIGraphicsImageRendererFormat.default()
        rendererFormat.scale = 1
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: rendererFormat)
        let scaledImage = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }

        var quality: CGFloat = 0.6
        var data = scaledImage.jpegData(compressionQuality: quality)
        while let encoded = data, encoded.count > maxThumbnailBytes && quality > 0.2 {
            quality -= 0.1
            data = scaledImage.jpegData(compressionQuality: quality)
        }

        if let finalData = data, finalData.count <= maxThumbnailBytes {
            return finalData
        }

        return nil
    }
}
