import Foundation
#if canImport(UIKit)
import UIKit
#endif

struct ValuationResult: Identifiable, Codable, Hashable {
    enum ListingType: String, Codable {
        case active
        case sold
    }

    let id: UUID
    let title: String
    let subtitle: String?
    let price: Double?
    let currencyCode: String?
    let listingURL: URL?
    let thumbnailURL: URL?
    let listingType: ListingType
    let source: String
    let soldDate: Date?

    var formattedPrice: String? {
        guard let price else { return nil }
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode ?? "USD"
        return formatter.string(from: NSNumber(value: price))
    }
}

struct SearchRecord: Identifiable, Codable, Hashable {
    let id: UUID
    let createdAt: Date
    let queryDescription: String
    let results: [ValuationResult]
    let thumbnailData: Data?

    #if canImport(UIKit)
    var thumbnailImage: UIImage? {
        guard let thumbnailData else { return nil }
        return UIImage(data: thumbnailData)
    }
    #endif
}

extension ValuationResult {
    static let sampleActive = ValuationResult(
        id: UUID(),
        title: "Nintendo Switch",
        subtitle: "Neon Blue & Red Joy-Con",
        price: 259.99,
        currencyCode: "USD",
        listingURL: URL(string: "https://www.ebay.com/itm/example-active"),
        thumbnailURL: nil,
        listingType: .active,
        source: "eBay",
        soldDate: nil
    )

    static let sampleSold = ValuationResult(
        id: UUID(),
        title: "Nintendo Switch",
        subtitle: "Neon Blue & Red Joy-Con",
        price: 245.00,
        currencyCode: "USD",
        listingURL: URL(string: "https://www.ebay.com/itm/example-sold"),
        thumbnailURL: nil,
        listingType: .sold,
        source: "eBay",
        soldDate: Calendar.current.date(byAdding: .day, value: -5, to: .now)
    )
}

extension SearchRecord {
    static func sample() -> SearchRecord {
        SearchRecord(
            id: UUID(),
            createdAt: .now,
            queryDescription: "Nintendo Switch",
            results: [.sampleActive, .sampleSold],
            thumbnailData: nil
        )
    }
}
