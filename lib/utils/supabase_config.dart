import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class SupabaseConfig {
  static const String _supabaseUrlKey = 'SUPABASE_URL';
  static const String _supabaseAnonKeyKey = 'SUPABASE_ANON_KEY';

  // Supabase Configuration
  static String get supabaseUrl {
    final url = dotenv.env[_supabaseUrlKey];
    if (url == null || url.isEmpty) {
      if (kDebugMode) {
        print('⚠️ Warning: SUPABASE_URL not found in .env file');
      }
      return 'https://your-project-id.supabase.co'; // fallback
    }
    return url;
  }

  static String get supabaseAnonKey {
    final key = dotenv.env[_supabaseAnonKeyKey];
    if (key == null || key.isEmpty) {
      if (kDebugMode) {
        print('⚠️ Warning: SUPABASE_ANON_KEY not found in .env file');
      }
      return 'your-anon-key-here'; // fallback
    }
    return key;
  }

  // Validation
  static bool get isConfigured {
    return supabaseUrl.isNotEmpty && 
           !supabaseUrl.contains('your-project-id') &&
           supabaseAnonKey.isNotEmpty && 
           !supabaseAnonKey.contains('your-anon-key');
  }

  static void validateConfig() {
    if (!isConfigured) {
      throw Exception(
        'Supabase configuration is incomplete. Please update your .env file with:\n'
        '- SUPABASE_URL=https://your-project-id.supabase.co\n'
        '- SUPABASE_ANON_KEY=your-anon-key-here'
      );
    }
    
    if (kDebugMode) {
      print('✅ Supabase configuration validated');
      print('📍 Supabase URL: $supabaseUrl');
    }
  }
}