import Foundation
import UIKit

struct ValuationServiceConfiguration {
    let apiKey: String?
    let model: String
    let endpoint: URL
    let useMockData: Bool
    let organizationID: String?
    let projectID: String?
    let customEndpoint: URL?
    let customApiKey: String?
    let customAuthorizationHeader: String

    init(
        apiKey: String?,
        model: String = "gpt-4.1-mini",
        endpoint: URL = URL(string: "https://api.openai.com/v1/responses")!,
        useMockData: Bool,
        organizationID: String? = nil,
        projectID: String? = nil,
        customEndpoint: URL? = nil,
        customApiKey: String? = nil,
        customAuthorizationHeader: String = "Authorization"
    ) {
        self.apiKey = apiKey
        self.model = model
        self.endpoint = endpoint
        self.useMockData = useMockData
        self.organizationID = organizationID
        self.projectID = projectID
        self.customEndpoint = customEndpoint
        self.customApiKey = customApiKey
        self.customAuthorizationHeader = customAuthorizationHeader
    }

    static let mock = ValuationServiceConfiguration(apiKey: nil, useMockData: true)
}

struct ValuationService {
    enum ServiceError: LocalizedError {
        case invalidImageData
        case missingAPIKey
        case decodingFailed
        case httpError(code: Int)
        case schemaMissing

        var errorDescription: String? {
            switch self {
            case .invalidImageData:
                return "Unable to prepare image data for upload."
            case .missingAPIKey:
                return "Missing OpenAI API key. Add one to configuration before searching."
            case .decodingFailed:
                return "Unable to read valuation response."
            case .httpError(let code):
                return "The valuation service returned an error (\(code))."
            case .schemaMissing:
                return "The AI response did not contain any structured valuation data."
            }
        }
    }

    private let configuration: ValuationServiceConfiguration
    private let urlSession: URLSession

    init(configuration: ValuationServiceConfiguration, urlSession: URLSession = .shared) {
        self.configuration = configuration
        self.urlSession = urlSession
    }

    func fetchValuations(for image: UIImage, hint: String? = nil) async throws -> [ValuationResult] {
        guard let jpegData = image.jpegData(compressionQuality: 0.85) else {
            throw ServiceError.invalidImageData
        }

        if configuration.useMockData {
            try await Task.sleep(nanoseconds: 1_000_000_000) // Simulate latency
            return ValuationService.mockResults
        }

        if let customEndpoint = configuration.customEndpoint {
            let request = try buildCustomBackendRequest(
                imageData: jpegData,
                hint: hint,
                endpoint: customEndpoint
            )

            let (data, response) = try await urlSession.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw ServiceError.httpError(code: -1)
            }
            guard (200..<300).contains(httpResponse.statusCode) else {
                throw ServiceError.httpError(code: httpResponse.statusCode)
            }

            return try parseCustomResponse(data: data)
        }

        let request = try buildOpenAIRequest(imageData: jpegData, hint: hint)
        let (data, response) = try await urlSession.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ServiceError.httpError(code: -1)
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw ServiceError.httpError(code: httpResponse.statusCode)
        }

        return try parseOpenAIResponse(data: data)
    }

    private func buildCustomBackendRequest(imageData: Data, hint: String?, endpoint: URL) throws -> URLRequest {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        if let key = configuration.customApiKey, !key.isEmpty {
            let headerName = configuration.customAuthorizationHeader
            if headerName.caseInsensitiveCompare("authorization") == .orderedSame {
                request.setValue("Bearer \(key)", forHTTPHeaderField: headerName)
            } else {
                request.setValue(key, forHTTPHeaderField: headerName)
            }
        }

        let trimmedContext = hint?.trimmingCharacters(in: .whitespacesAndNewlines)
        let payload = CustomBackendRequest(
            imageBase64: imageData.base64EncodedString(),
            context: trimmedContext?.isEmpty == false ? trimmedContext : nil
        )

        request.httpBody = try JSONEncoder().encode(payload)
        return request
    }

    private func buildOpenAIRequest(imageData: Data, hint: String?) throws -> URLRequest {
        guard let apiKey = configuration.apiKey, !apiKey.isEmpty else {
            throw ServiceError.missingAPIKey
        }

        var request = URLRequest(url: configuration.endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        if let organizationID = configuration.organizationID {
            request.setValue(organizationID, forHTTPHeaderField: "OpenAI-Organization")
        }
        if let projectID = configuration.projectID {
            request.setValue(projectID, forHTTPHeaderField: "OpenAI-Project")
        }

        let base64Image = imageData.base64EncodedString()
        let trimmedHint = hint?.trimmingCharacters(in: .whitespacesAndNewlines)

        var inputSegments: [[String: Any]] = [
            [
                "type": "input_text",
                "text": Self.searchPrompt(hint: trimmedHint)
            ],
            [
                "type": "input_image",
                "image_url": "data:image/jpeg;base64,\(base64Image)"
            ]
        ]

        if let trimmedHint, !trimmedHint.isEmpty {
            inputSegments.insert([
                "type": "input_text",
                "text": "User context: \(trimmedHint)"
            ], at: 1)
        }

        let requestBody: [String: Any] = [
            "model": configuration.model,
            "tools": [["type": "web_search"]],
            "input": [[
                "role": "user",
                "content": inputSegments
            ]],
            "response_format": [
                "type": "json_schema",
                "json_schema": Self.jsonSchemaDefinition
            ],
            "max_output_tokens": 1000
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        return request
    }

    private func parseOpenAIResponse(data: Data) throws -> [ValuationResult] {
        do {
            let envelope = try JSONDecoder().decode(OpenAIResponseEnvelope.self, from: data)
            guard let payload = envelope.payload else {
                throw ServiceError.schemaMissing
            }

            return payload.results.compactMap { item in
                guard let listingType = ValuationResult.ListingType(rawValue: item.listingType.lowercased()) else {
                    return nil
                }

                let url = item.listingURL.flatMap(URL.init(string:))
                let thumbnailURL = item.thumbnailURL.flatMap(URL.init(string:))

                return ValuationResult(
                    id: UUID(),
                    title: item.title,
                    subtitle: item.subtitle,
                    price: item.price,
                    currencyCode: item.currencyCode,
                    listingURL: url,
                    thumbnailURL: thumbnailURL,
                    listingType: listingType,
                    source: item.source,
                    soldDate: item.soldDate.flatMap(Self.dateFormatter.date)
                )
            }
        } catch let error as ServiceError {
            throw error
        } catch {
            throw ServiceError.decodingFailed
        }
    }

    private func parseCustomResponse(data: Data) throws -> [ValuationResult] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        do {
            let envelope = try decoder.decode(CustomBackendResponse.self, from: data)
            return envelope.results
        } catch {
            throw ServiceError.decodingFailed
        }
    }
}

private extension ValuationService {
    struct CustomBackendRequest: Encodable {
        let imageBase64: String
        let context: String?

        enum CodingKeys: String, CodingKey {
            case imageBase64 = "image_base64"
            case context
        }
    }

    struct CustomBackendResponse: Decodable {
        let results: [ValuationResult]
    }

    static let mockResults: [ValuationResult] = [
        .sampleActive,
        .sampleSold,
        ValuationResult(
            id: UUID(),
            title: "Nintendo Switch Lite",
            subtitle: "Turquoise",
            price: 170,
            currencyCode: "USD",
            listingURL: URL(string: "https://www.ebay.com/itm/example-lite"),
            thumbnailURL: nil,
            listingType: .sold,
            source: "eBay",
            soldDate: Calendar.current.date(byAdding: .day, value: -30, to: .now)
        )
    ]

    static func searchPrompt(hint: String?) -> String {
        let basePrompt = """
        You are an AI shopping assistant helping a user evaluate a garage-sale item from an image. Identify the item, then use web_search to look for up to six comparable listings from reputable marketplaces such as eBay, Mercari, Poshmark, OfferUp, Facebook Marketplace, Craigslist, or WorthPoint. Prefer recently sold listings but include active listings when helpful.

        For each comparable, provide:
        - concise title,
        - optional subtitle with condition or bundle details,
        - numeric price,
        - ISO currency code,
        - direct listing URL,
        - thumbnail image URL when available,
        - listing type ("active" or "sold"),
        - source marketplace name,
        - sold date in ISO8601 if the sale is completed.

        If no good comparables exist, return an empty list.
        """

        if let hint, !hint.isEmpty {
            return basePrompt + "\nUser context: \(hint)"
        }
        return basePrompt
    }

    static let jsonSchemaDefinition: [String: Any] = [
        "name": "garage_sale_lookup",
        "schema": [
            "type": "object",
            "properties": [
                "results": [
                    "type": "array",
                    "items": [
                        "type": "object",
                        "properties": [
                            "title": ["type": "string"],
                            "subtitle": ["type": "string"],
                            "price": ["type": "number"],
                            "currencyCode": ["type": "string"],
                            "listingURL": ["type": "string", "format": "uri"],
                            "thumbnailURL": ["type": "string", "format": "uri"],
                            "listingType": ["type": "string", "enum": ["active", "sold"]],
                            "source": ["type": "string"],
                            "soldDate": ["type": "string", "format": "date-time"]
                        ],
                        "required": ["title", "listingType", "source"],
                        "additionalProperties": false
                    ]
                ]
            ],
            "required": ["results"],
            "additionalProperties": false
        ]
    ]

    static let dateFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    struct OpenAIResponseEnvelope: Decodable {
        let output: [OpenAIResponseItem]

        var payload: OpenAIJSONPayload? {
            output.compactMap { $0.jsonSchema?.json }.first
        }
    }

    struct OpenAIResponseItem: Decodable {
        let type: String
        let jsonSchema: OpenAIJSONSchemaOutput?

        enum CodingKeys: String, CodingKey {
            case type
            case jsonSchema = "json_schema"
        }
    }

    struct OpenAIJSONSchemaOutput: Decodable {
        let name: String
        let json: OpenAIJSONPayload?
    }

    struct OpenAIJSONPayload: Decodable {
        let results: [OpenAIJSONResult]
    }

    struct OpenAIJSONResult: Decodable {
        let title: String
        let subtitle: String?
        let price: Double?
        let currencyCode: String?
        let listingURL: String?
        let thumbnailURL: String?
        let listingType: String
        let source: String
        let soldDate: String?
    }
}
