import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/env_config.dart';

class SupabaseConfig {
  static late SupabaseClient _client;
  
  // Initialize Supabase
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      anonKey: EnvConfig.supabaseAnonKey,
      debug: EnvConfig.isDevelopment,
    );
    _client = Supabase.instance.client;
    
    if (EnvConfig.isDevelopment) {
      print('✅ Supabase initialized successfully');
      print('URL: ${EnvConfig.supabaseUrl}');
    }
  }
  
  // Get Supabase client instance
  static SupabaseClient get client => _client;
  
  // Auth helper
  static GoTrueClient get auth => _client.auth;
  
  // Database helper - use this to access tables: SupabaseConfig.table('table_name')
  static SupabaseQueryBuilder table(String tableName) => _client.from(tableName);
  
  // Storage helper
  static SupabaseStorageClient get storage => _client.storage;
  
  // Real-time helper
  static RealtimeClient get realtime => _client.realtime;
  
  // Check if user is authenticated
  static bool get isAuthenticated => auth.currentUser != null;
  
  // Get current user
  static User? get currentUser => auth.currentUser;
  
  // Get current user ID
  static String? get currentUserId => currentUser?.id;
}