import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart';

class PhoneService {
  /// Make a phone call
  static Future<bool> makeCall(String phoneNumber) async {
    try {
      final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);

      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
        return true;
      } else {
        if (kDebugMode) {
          print('❌ Could not launch phone dialer');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error making call: $e');
      }
      return false;
    }
  }

  /// Send SMS message
  static Future<bool> sendSMS(String phoneNumber, String message) async {
    try {
      final Uri launchUri = Uri(
        scheme: 'sms',
        path: phoneNumber,
        queryParameters: <String, String>{'body': message},
      );

      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
        return true;
      } else {
        if (kDebugMode) {
          print('❌ Could not launch SMS');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error sending SMS: $e');
      }
      return false;
    }
  }

  /// Send WhatsApp message
  static Future<bool> sendWhatsApp(String phoneNumber, String message) async {
    try {
      final String url =
          'https://wa.me/${phoneNumber.replaceAll('+', '')}?text=${Uri.encodeComponent(message)}';

      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        return true;
      } else {
        if (kDebugMode) {
          print('❌ WhatsApp not installed');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error sending WhatsApp: $e');
      }
      return false;
    }
  }
}
