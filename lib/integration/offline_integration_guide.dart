// ignore_for_file: undefined_method, undefined_getter, undefined_identifier, undefined_class, argument_type_not_assignable, uri_does_not_exist, body_might_complete_normally, instance_access_to_static_member, unchecked_use_of_nullable_value, unused_element, unused_import, undefined_named_parameter, use_build_context_synchronously
/*
INTEGRATION GUIDE: Offline Functionality for AI Report Creation Screen

To integrate offline functionality into your existing ai_report_creation_screen.dart:

1. Add this import at the top:
import '../services/enhanced_report_service.dart';

2. Replace the existing _authService declaration with:
final _authService = AuthService();
final _enhancedReportService = EnhancedReportService();

3. Replace the _submitReport() method with the enhanced version below:
*/

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

// This is the enhanced submit report method for ai_report_creation_screen.dart
class OfflineReportIntegration {
  // Enhanced submit report method - replace the existing one in ai_report_creation_screen.dart
  static Future<void> submitReportWithOfflineSupport({
    required BuildContext context,
    required Function setState,
    required File? selectedImage,
    required dynamic currentLocation,
    required TextEditingController titleController,
    required TextEditingController descriptionController,
    required dynamic selectedCategory,
    required dynamic selectedPriority,
    required dynamic aiAnalysis,
    required dynamic emergencyAnalysis,
    required dynamic authService,
    required dynamic enhancedReportService, // Add this service
    required bool Function() mounted,
  }) async {
    if (selectedImage == null || currentLocation == null) return;

    setState(() => true); // Set isSubmitting = true

    try {
      // Create report data with all existing logic
      final reportData = {
        'title': titleController.text.trim(),
        'description': descriptionController.text.trim(),
        'category': selectedCategory.value,
        'priority': emergencyAnalysis!.isEmergency
            ? emergencyAnalysis!.suggestedPriority
                  .toString()
                  .split('.')
                  .last
                  .toUpperCase()
            : selectedPriority.value,
        'latitude': currentLocation!.latitude,
        'longitude': currentLocation!.longitude,
        'address': currentLocation!.address,
        'ai_analysis_confidence': aiAnalysis?.confidence ?? 0.0,
        'ai_suggestions': aiAnalysis?.suggestions ?? [],
        'emergency_analysis': emergencyAnalysis!.toMap(),
        'is_emergency': emergencyAnalysis!.isEmergency,
        'emergency_keywords': emergencyAnalysis!.detectedKeywords,
      };

      // Use enhanced report service that handles both online and offline
      final result = await enhancedReportService.createReport(
        reportData,
        selectedImage,
      );

      if (mounted()) {
        // Show enhanced success/offline message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  result['online'] == true ? Icons.cloud_done : Icons.cloud_off,
                  color: Colors.white,
                ),
                SizedBox(width: 8),
                Expanded(child: Text(result['message'] ?? 'Report processed')),
              ],
            ),
            backgroundColor: result['success'] == true
                ? (result['isEmergency'] == true ? Colors.red : Colors.green)
                : Colors.orange,
            duration: Duration(seconds: result['isEmergency'] == true ? 5 : 3),
            action: result['online'] == false && result['success'] == true
                ? SnackBarAction(
                    label: 'View Pending',
                    textColor: Colors.white,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PendingReportsScreen(),
                        ),
                      );
                    },
                  )
                : null,
          ),
        );

        // Navigate back safely with a delay to show the success message
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (mounted() && Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else if (mounted()) {
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil('/', (route) => false);
          }
        });
      }
    } catch (e) {
      if (mounted()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.error, color: Colors.white),
                SizedBox(width: 8),
                Expanded(child: Text('Failed to process report: $e')),
              ],
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted()) setState(() => false); // Set isSubmitting = false
    }
  }
}

/*
ADDITIONAL INTEGRATION STEPS:

4. Add connectivity status widget to the UI (optional):
   Add this where you want to show connection status:

Widget _buildConnectivityStatus() {
  return FutureBuilder<String>(
    future: _enhancedReportService.getConnectivityStatus(),
    builder: (context, snapshot) {
      if (!snapshot.hasData) return SizedBox.shrink();
      
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              snapshot.data!.contains('Connected') ? Icons.wifi : Icons.wifi_off,
              size: 16,
              color: snapshot.data!.contains('Connected') ? Colors.green : Colors.orange,
            ),
            SizedBox(width: 6),
            Text(
              snapshot.data!,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
    },
  );
}

5. Add pending reports count badge (optional):
   Add this to your navigation or app bar:

Widget _buildPendingReportsBadge() {
  return FutureBuilder<int>(
    future: _enhancedReportService.getPendingReportsCount(),
    builder: (context, snapshot) {
      final count = snapshot.data ?? 0;
      if (count == 0) return SizedBox.shrink();
      
      return Badge(
        label: Text(count.toString()),
        backgroundColor: Colors.orange,
        child: IconButton(
          icon: Icon(Icons.cloud_off),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => PendingReportsScreen()),
            );
          },
        ),
      );
    },
  );
}

6. Import the PendingReportsScreen:
   Add this import at the top of ai_report_creation_screen.dart:
   import '../screens/pending_reports_screen.dart';
*/
