import SwiftUI

@main
struct GarageSaleApp: App {
    @StateObject private var historyStore = SearchHistoryStore()
    @StateObject private var authService = SupabaseAuthService()

    private let supabaseService: SupabaseService? = {
        let env = ProcessInfo.processInfo.environment
        guard let baseURL = env["GARAGESALE_SUPABASE_URL"], !baseURL.isEmpty else {
            return nil
        }

        let valuationPath = env["GARAGESALE_SUPABASE_VALUATION_PATH"] ?? "functions/v1/valuations"
        let historyPath = env["GARAGESALE_SUPABASE_HISTORY_PATH"] ?? "functions/v1/history/%@"

        return SupabaseService.create(
            baseURLString: baseURL,
            apiKey: env["GARAGESALE_SUPABASE_ANON_KEY"],
            valuationPath: valuationPath,
            historyPathTemplate: historyPath
        )
    }()

    private let valuationService: ValuationService = {
        let env = ProcessInfo.processInfo.environment

        if let supabaseURL = env["GARAGESALE_SUPABASE_URL"], !supabaseURL.isEmpty {
            // Supabase handles the live lookups; keep valuation service in mock mode for fallback previews
            return ValuationService(configuration: .mock)
        }

        if let apiKey = env["OPENAI_API_KEY"], !apiKey.isEmpty {
            return ValuationService(configuration: ValuationServiceConfiguration(
                apiKey: apiKey,
                model: env["OPENAI_MODEL"] ?? "gpt-4.1-mini",
                useMockData: false,
                organizationID: env["OPENAI_ORGANIZATION"],
                projectID: env["OPENAI_PROJECT"]
            ))
        }

        return ValuationService(configuration: .mock)
    }()

    var body: some Scene {
        WindowGroup {
            TabView {
                SearchView(viewModel: SearchViewModel(
                    valuationService: valuationService,
                    supabaseService: supabaseService,
                    authService: authService,
                    historyStore: historyStore
                ))
                .tabItem {
                    Label("Scan", systemImage: "camera")
                }

                HistoryView(historyStore: historyStore)
                    .tabItem {
                        Label("History", systemImage: "clock.arrow.circlepath")
                    }
            }
        }
    }
}
