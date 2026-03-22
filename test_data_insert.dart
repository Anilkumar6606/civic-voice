import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://riwqqsfbtsagorhuqtos.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJpd3Fxc2ZidHNhZ29yaHVxdG9zIiwicm9sZSI6ImFub24iLCJpYXQiOjE3MzMxNTU3NzYsImV4cCI6MjA0ODczMTc3Nn0.AXRdM9NuvY7YT29fHhYGEJSJqczKjn9ykJvWXZu8dJY',
  );

  final supabase = Supabase.instance.client;

  // Create test reports
  final testReports = [
    {
      'user_id': 'test-user-1',
      'user_name': 'John Doe',
      'user_email': 'john@example.com',
      'title': 'Broken streetlight on Main St',
      'description': 'The streetlight on Main St & 5th Ave has been broken for 3 days. It creates a safety hazard for pedestrians and drivers.',
      'category': 'ReportCategory.infrastructure',
      'priority': 'Priority.medium',
      'status': 'ReportStatus.submitted',
      'image_urls': <String>[],
      'address': 'Main St & 5th Ave',
      'created_at': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
      'votes': 23,
      'view_count': 45,
      'comments': <String>[],
      'likedBy': <String>[],
      'commentsCount': 5,
    },
    {
      'user_id': 'test-user-2',
      'user_name': 'Jane Smith',
      'user_email': 'jane@example.com',
      'title': 'Pothole on Highway 101',
      'description': 'Large pothole causing damage to vehicles at Highway 101 Mile 15.',
      'category': 'ReportCategory.roads',
      'priority': 'Priority.high',
      'status': 'ReportStatus.inProgress',
      'image_urls': <String>[],
      'address': 'Highway 101 Mile 15',
      'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
      'votes': 45,
      'view_count': 89,
      'comments': <String>[],
      'likedBy': <String>[],
      'commentsCount': 12,
    },
    {
      'user_id': 'test-user-3',
      'user_name': 'Mike Johnson',
      'user_email': 'mike@example.com',
      'title': 'Park bench vandalism',
      'description': 'Several park benches in Central Park have been vandalized with graffiti.',
      'category': 'ReportCategory.safety',
      'priority': 'Priority.low',
      'status': 'ReportStatus.resolved',
      'image_urls': <String>[],
      'address': 'Central Park',
      'created_at': DateTime.now().subtract(const Duration(days: 5)).toIso8601String(),
      'votes': 15,
      'view_count': 32,
      'comments': <String>[],
      'likedBy': <String>[],
      'commentsCount': 3,
    },
  ];

  try {
    for (final reportData in testReports) {
      final response = await supabase.from('reports').insert(reportData).select();
      print('✅ Inserted report: ${reportData['title']}');
      print('   Response: $response');
    }
    
    print('\n🎉 All test reports inserted successfully!');
    
    // Verify insertion
    final allReports = await supabase.from('reports').select().order('created_at', ascending: false);
    print('\n📊 Total reports in database: ${allReports.length}');
    
    for (int i = 0; i < allReports.length && i < 5; i++) {
      final report = allReports[i];
      print('   ${i + 1}. ${report['title']} - ${report['status']}');
    }
    
  } catch (e) {
    print('❌ Error inserting test data: $e');
  }
}