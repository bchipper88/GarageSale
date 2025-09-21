import Foundation
import UIKit

struct SupabaseService {
    enum ServiceError: LocalizedError {
        case invalidImageData
        case networkError(Error)
        case decodingFailed
        case httpError(code: Int)
        case missingUserId
        
        var errorDescription: String? {
            switch self {
            case .invalidImageData:
                return "Unable to prepare image data for upload."
            case .networkError(let error):
                return "Network error: \(error.localizedDescription)"
            case .decodingFailed:
                return "Unable to read response from server."
            case .httpError(let code):
                return "Server returned an error (\(code))."
            case .missingUserId:
                return "User ID is required for this operation."
            }
        }
    }
    
    private let baseURL: URL
    private let urlSession: URLSession
    private let apiKey: String?
    private let valuationPath: String
    private let historyPathTemplate: String
    
    init(
        baseURL: URL,
        apiKey: String? = nil,
        valuationPath: String = "api/valuations",
        historyPathTemplate: String = "api/valuations/%@",
        urlSession: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.urlSession = urlSession
        self.apiKey = apiKey
        self.valuationPath = valuationPath
        self.historyPathTemplate = historyPathTemplate
    }
    
    func uploadPhotoAndGetValuation(
        image: UIImage,
        description: String? = nil,
        userId: String
    ) async throws -> ValuationResponse {
        guard let jpegData = image.jpegData(compressionQuality: 0.85) else {
            throw ServiceError.invalidImageData
        }
        
        let url = baseURL.appendingPathComponent(valuationPath)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"

        // Create multipart form data
        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        if let apiKey {
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
            request.setValue(apiKey, forHTTPHeaderField: "apikey")
        }
        
        var body = Data()
        
        // Add user ID
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"userId\"\r\n\r\n".data(using: .utf8)!)
        body.append("\(userId)\r\n".data(using: .utf8)!)
        
        // Add description if provided
        if let description = description {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"description\"\r\n\r\n".data(using: .utf8)!)
            body.append("\(description)\r\n".data(using: .utf8)!)
        }
        
        // Add photo
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"photo\"; filename=\"photo.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(jpegData)
        body.append("\r\n".data(using: .utf8)!)
        
        // End boundary
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.httpBody = body
        
        do {
            let (data, response) = try await urlSession.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw ServiceError.httpError(code: -1)
            }
            
            guard (200..<300).contains(httpResponse.statusCode) else {
                throw ServiceError.httpError(code: httpResponse.statusCode)
            }
            
            let valuationResponse = try JSONDecoder().decode(ValuationResponse.self, from: data)
            return valuationResponse
            
        } catch let error as ServiceError {
            throw error
        } catch {
            throw ServiceError.networkError(error)
        }
    }
    
    func fetchValuationHistory(userId: String) async throws -> [ValuationHistoryItem] {
        let historyPath = String(format: historyPathTemplate, userId)
        let url = baseURL.appendingPathComponent(historyPath)
        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        if let apiKey {
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
            request.setValue(apiKey, forHTTPHeaderField: "apikey")
        }
        
        do {
            let (data, response) = try await urlSession.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw ServiceError.httpError(code: -1)
            }
            
            guard (200..<300).contains(httpResponse.statusCode) else {
                throw ServiceError.httpError(code: httpResponse.statusCode)
            }
            
            let historyItems = try JSONDecoder().decode([ValuationHistoryItem].self, from: data)
            return historyItems
            
        } catch let error as ServiceError {
            throw error
        } catch {
            throw ServiceError.networkError(error)
        }
    }
}

// MARK: - Response Models

struct ValuationResponse: Codable {
    let valuationId: String
    let photoUrl: String
    let itemDescription: String
    let results: [ValuationResult]
}

struct ValuationHistoryItem: Codable {
    let id: String
    let userId: String
    let photoUrl: String
    let description: String?
    let createdAt: String
    let updatedAt: String
    let valuationResults: [ValuationResult]
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case photoUrl = "photo_url"
        case description
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case valuationResults = "valuation_results"
    }
}

// MARK: - Configuration

extension SupabaseService {
    static func create(
        baseURLString: String,
        apiKey: String? = nil,
        valuationPath: String = "api/valuations",
        historyPathTemplate: String = "api/valuations/%@"
    ) -> SupabaseService? {
        guard let url = URL(string: baseURLString) else { return nil }
        return SupabaseService(
            baseURL: url,
            apiKey: apiKey,
            valuationPath: valuationPath,
            historyPathTemplate: historyPathTemplate
        )
    }
}
