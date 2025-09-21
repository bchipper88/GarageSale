import Foundation

struct EnvironmentConfig {
    static let shared = EnvironmentConfig()
    
    private init() {}
    
    // Supabase Configuration
    var supabaseURL: String {
        return ProcessInfo.processInfo.environment["GARAGESALE_SUPABASE_URL"] ?? ""
    }
    
    var supabaseAnonKey: String {
        return ProcessInfo.processInfo.environment["GARAGESALE_SUPABASE_ANON_KEY"] ?? ""
    }
    
    var supabaseServiceRoleKey: String {
        return ProcessInfo.processInfo.environment["GARAGESALE_SUPABASE_SERVICE_ROLE_KEY"] ?? ""
    }
    
    // Backend Configuration
    var backendURL: String {
        return ProcessInfo.processInfo.environment["GARAGESALE_BACKEND_URL"] ?? ""
    }
    
    // OpenAI Configuration
    var openAIAPIKey: String {
        return ProcessInfo.processInfo.environment["OPENAI_API_KEY"] ?? ""
    }
    
    var openAIModel: String {
        return ProcessInfo.processInfo.environment["OPENAI_MODEL"] ?? "gpt-4-vision-preview"
    }
    
    // Validation
    var isSupabaseConfigured: Bool {
        return !supabaseURL.isEmpty && !supabaseAnonKey.isEmpty
    }
    
    var isBackendConfigured: Bool {
        return !backendURL.isEmpty
    }
    
    var isOpenAIConfigured: Bool {
        return !openAIAPIKey.isEmpty
    }
    
    // Debug info
    func printConfiguration() {
        print("🔧 Environment Configuration:")
        print("   Supabase URL: \(supabaseURL.isEmpty ? "❌ Not set" : "✅ Set")")
        print("   Supabase Anon Key: \(supabaseAnonKey.isEmpty ? "❌ Not set" : "✅ Set")")
        print("   Backend URL: \(backendURL.isEmpty ? "❌ Not set" : "✅ Set")")
        print("   OpenAI API Key: \(openAIAPIKey.isEmpty ? "❌ Not set" : "✅ Set")")
    }
}
