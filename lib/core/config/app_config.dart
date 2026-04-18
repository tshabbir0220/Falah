class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.aiBaseUrl,
    required this.aiApiKey,
  });

  final String supabaseUrl;
  final String supabaseAnonKey;
  final String aiBaseUrl;
  final String aiApiKey;

  static AppConfig fromEnv() {
    return const AppConfig(
      supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
      supabaseAnonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
      aiBaseUrl: String.fromEnvironment('AI_BASE_URL', defaultValue: ''),
      aiApiKey: String.fromEnvironment('AI_API_KEY', defaultValue: ''),
    );
  }
}

