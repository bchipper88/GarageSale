import Foundation
import SwiftUI
import UIKit

@MainActor
final class SearchViewModel: ObservableObject {
    enum ScreenState {
        case chooseSource
        case context
    }

    enum PickerSource: Identifiable {
        case camera
        case photoLibrary

        var id: String {
            switch self {
            case .camera:
                return "camera"
            case .photoLibrary:
                return "photoLibrary"
            }
        }

        var sourceType: UIImagePickerController.SourceType {
            switch self {
            case .camera:
                return .camera
            case .photoLibrary:
                return .photoLibrary
            }
        }
    }

    @Published var capturedImage: UIImage?
    @Published var activePickerSource: PickerSource?
    @Published var isLoading = false
    @Published var results: [ValuationResult] = []
    @Published var errorMessage: String?
    @Published var queryDescription: String = ""
    @Published private(set) var screenState: ScreenState = .chooseSource
    @Published private(set) var hasInitiatedSearch = false

    private let valuationService: ValuationService
    private let supabaseService: SupabaseService?
    private let authService: SupabaseAuthService
    private let historyStore: SearchHistoryStore

    init(valuationService: ValuationService, supabaseService: SupabaseService?, authService: SupabaseAuthService, historyStore: SearchHistoryStore) {
        self.valuationService = valuationService
        self.supabaseService = supabaseService
        self.authService = authService
        self.historyStore = historyStore
    }

    var hasContextInput: Bool {
        !queryDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func openCamera() {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            errorMessage = "Camera not available on this device."
            return
        }
        errorMessage = nil
        activePickerSource = .camera
    }

    func openPhotoLibrary() {
        guard UIImagePickerController.isSourceTypeAvailable(.photoLibrary) else {
            errorMessage = "Photo library is unavailable."
            return
        }
        errorMessage = nil
        activePickerSource = .photoLibrary
    }

    func dismissPicker() {
        activePickerSource = nil
    }

    func handleCapturedImage(_ image: UIImage) {
        capturedImage = image
        screenState = .context
        results = []
        errorMessage = nil
        queryDescription = ""
        hasInitiatedSearch = false
        dismissPicker()
    }

    func search() {
        guard capturedImage != nil, !isLoading else { return }
        hasInitiatedSearch = true
        Task { await fetchValuations() }
    }

    private func fetchValuations() async {
        guard let image = capturedImage else { return }

        isLoading = true
        errorMessage = nil

        do {
            let valuations: [ValuationResult]
            
            // Try Supabase service first if available
            if let supabaseService = supabaseService, let userId = authService.userId {
                let response = try await supabaseService.uploadPhotoAndGetValuation(
                    image: image,
                    description: queryDescription.isEmpty ? nil : queryDescription,
                    userId: userId
                )
                valuations = response.results
            } else {
                // Fallback to original service
                valuations = try await valuationService.fetchValuations(for: image, hint: queryDescription)
            }
            
            results = valuations
            historyStore.addRecord(image: image, description: queryDescription, results: valuations)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func resetSearch() {
        capturedImage = nil
        results = []
        errorMessage = nil
        queryDescription = ""
        screenState = .chooseSource
        hasInitiatedSearch = false
    }
}
