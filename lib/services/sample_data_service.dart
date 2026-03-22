import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/constants.dart';

class SampleDataService {
  static SupabaseClient get supabase {
    try {
      return Supabase.instance.client;
    } catch (e) {
      throw Exception('Supabase not initialized. Error: $e');
    }
  }

  static SupabaseClient get _supabase =>
      supabase; // Alias for backwards compatibility

  static bool _isMissingReportsTableError(Object error) {
    final message = error.toString().toLowerCase();
    return message.contains('pgrst205') &&
        message.contains('could not find the table') &&
        message.contains('reports');
  }

  /// Add sample reports with real images to Supabase database
  static Future<void> addSampleReports() async {
    try {
      print('🌱 Sample data loading skipped (use RLS-compatible service)...');
      // Note: RLS policies prevent regular authenticated users from inserting sample data
      // Users should create their own reports through the app instead
      // To enable sample data, you need to:
      // 1. Use Supabase service role (requires backend)
      // 2. Or modify RLS policies to allow INSERT for all authenticated users
      // 3. Or create reports via the CreateReportScreen in the app
      return;
    } catch (e) {
      print('❌ Error adding sample reports: $e');
    }
  }

  /// Remove all sample reports (cleanup function)
  static Future<void> clearSampleReports() async {
    // Sample data cleanup skipped - RLS policies prevent direct insertion
  }

  /// Check if we have any reports in database
  static Future<int> getReportsCount() async {
    try {
      final response = await supabase.from('reports').select('id');
      return response.length;
    } catch (e) {
      if (_isMissingReportsTableError(e)) {
        return -1;
      }
      print('❌ Error getting reports count: $e');
      return 0;
    }
  }

  static Future<bool> isReportsTableAvailable() async {
    try {
      await _supabase.from('reports').select('id').limit(1);
      return true;
    } catch (e) {
      if (_isMissingReportsTableError(e)) {
        return false;
      }
      return false;
    }
  }

  /// Debug function to check what's actually in the database
  static Future<void> debugDatabaseContents() async {
    try {
      print('🔍 Checking database contents...');
      final response = await _supabase
          .from('reports')
          .select('id, title, image_urls')
          .limit(5);

      print('📊 Found ${response.length} reports in database:');
      for (final report in response) {
        print('  📄 ${report['title']} (ID: ${report['id']})');
        print('     🖼️ Images: ${report['image_urls']}');
        print('     🖼️ Image type: ${report['image_urls'].runtimeType}');
      }

      // Also try to get the full first report
      if (response.isNotEmpty) {
        final firstReportId = response[0]['id'];
        print('\n🔍 Getting full details for first report...');
        final fullReport = await _supabase
            .from('reports')
            .select('*')
            .eq('id', firstReportId)
            .single();
        print('🗂️ Full report data: $fullReport');
      }
    } catch (e) {
      print('❌ Error checking database: $e');
    }
  }
}
