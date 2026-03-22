import 'package:flutter_dotenv/flutter_dotenv.dart';

class EnvConfig {
  // Initialize environment variables
  static Future<void> load() async {
    await dotenv.load(fileName: ".env");
  }

  // Supabase Configuration
  static String get supabaseUrl => dotenv.env['SUPABASE_URL'] ?? '';
  static String get supabaseAnonKey => dotenv.env['SUPABASE_ANON_KEY'] ?? '';
  static String get supabaseServiceRoleKey => dotenv.env['SUPABASE_SERVICE_ROLE_KEY'] ?? '';

  // Google OAuth
  static String get googleOAuthClientId => dotenv.env['GOOGLE_OAUTH_CLIENT_ID'] ?? '';

  // AI Configuration
  static String get geminiApiKey => dotenv.env['GEMINI_API_KEY'] ?? '';

  // OpenRouter Configuration (Fallback AI)
  static String get openRouterApiKey => dotenv.env['OPENROUTER_API_KEY'] ?? '';
  static String get openRouterBaseUrl => dotenv.env['OPENROUTER_BASE_URL'] ?? 'https://openrouter.ai/api/v1';
  static String get openRouterModel => dotenv.env['OPENROUTER_MODEL'] ?? 'openai/gpt-4o';

  // OpenAI Configuration
  static String get openAiApiKey => dotenv.env['OPENAI_API_KEY'] ?? '';
  static String get openAiBaseUrl => dotenv.env['OPENAI_BASE_URL'] ?? 'https://api.openai.com/v1';

  // App Configuration
  static String get appName => dotenv.env['APP_NAME'] ?? 'CivicVoice';
  static String get appVersion => dotenv.env['APP_VERSION'] ?? '1.0.0';
  static String get environment => dotenv.env['ENVIRONMENT'] ?? 'development';

  // Location Configuration
  static double get nearbyRadiusKm => double.tryParse(dotenv.env['NEARBY_RADIUS_KM'] ?? '10.0') ?? 10.0;

  // Points System
  static int get highPriorityPoints => int.tryParse(dotenv.env['HIGH_PRIORITY_POINTS'] ?? '20') ?? 20;
  static int get mediumPriorityPoints => int.tryParse(dotenv.env['MEDIUM_PRIORITY_POINTS'] ?? '15') ?? 15;
  static int get lowPriorityPoints => int.tryParse(dotenv.env['LOW_PRIORITY_POINTS'] ?? '10') ?? 10;
  static int get rewardThreshold => int.tryParse(dotenv.env['REWARD_THRESHOLD'] ?? '100') ?? 100;

  // Helper methods
  static bool get isProduction => environment == 'production';
  static bool get isDevelopment => environment == 'development';
  static bool get isStaging => environment == 'staging';

  // Validation
  static bool get isSupabaseConfigured {
    return supabaseUrl.isNotEmpty && 
           supabaseAnonKey.isNotEmpty && 
           supabaseUrl != 'https://your-project-id.supabase.co';
  }

  static bool get isOpenAiConfigured {
    return openAiApiKey.isNotEmpty && openAiApiKey != 'your-openai-api-key-here';
  }

  static bool get isOpenRouterConfigured {
    return openRouterApiKey.isNotEmpty && openRouterApiKey.startsWith('sk-or-');
  }

  static bool get isGeminiConfigured {
    return geminiApiKey.isNotEmpty && geminiApiKey.startsWith('AIza');
  }

  // Debug method to print configuration (for development only)
  static void printConfig() {
    if (isDevelopment) {
      print('=== Environment Configuration ===');
      print('App Name: $appName');
      print('Version: $appVersion');
      print('Environment: $environment');
      print('Supabase URL: $supabaseUrl');
      print('Supabase Configured: $isSupabaseConfigured');
      print('Gemini Configured: $isGeminiConfigured');
      print('OpenAI Configured: $isOpenAiConfigured');
      print('OpenRouter Configured: $isOpenRouterConfigured');
      print('OpenRouter Model: $openRouterModel');
      print('Nearby Radius: ${nearbyRadiusKm}km');
      print('Points - High: $highPriorityPoints, Medium: $mediumPriorityPoints, Low: $lowPriorityPoints');
      print('Reward Threshold: $rewardThreshold');
      print('================================');
    }
  }
}