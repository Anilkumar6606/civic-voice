import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/sos_settings.dart';

class SOSSettingsService {
  static const String _settingsKey = 'sos_settings';
  static SOSSettings? _cachedSettings;

  /// Load SOS settings from local storage
  static Future<SOSSettings> loadSettings() async {
    if (_cachedSettings != null) {
      return _cachedSettings!;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_settingsKey);

      if (jsonString != null) {
        final json = jsonDecode(jsonString) as Map<String, dynamic>;
        _cachedSettings = SOSSettings.fromJson(json);
        return _cachedSettings!;
      }

      // Return default settings if none exist
      _cachedSettings = SOSSettings();
      return _cachedSettings!;
    } catch (e) {
      print('❌ Error loading SOS settings: $e');
      return SOSSettings();
    }
  }

  /// Save SOS settings to local storage
  static Future<bool> saveSettings(SOSSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = jsonEncode(settings.toJson());
      _cachedSettings = settings;
      return await prefs.setString(_settingsKey, jsonString);
    } catch (e) {
      print('❌ Error saving SOS settings: $e');
      return false;
    }
  }

  /// Add or update a contact
  static Future<bool> saveContact(SOSContact contact) async {
    try {
      var settings = await loadSettings();
      final index = settings.contacts.indexWhere((c) => c.id == contact.id);

      if (index >= 0) {
        settings.contacts[index] = contact;
      } else {
        settings.contacts.add(contact);
      }

      return await saveSettings(settings);
    } catch (e) {
      print('❌ Error saving contact: $e');
      return false;
    }
  }

  /// Delete a contact
  static Future<bool> deleteContact(String contactId) async {
    try {
      var settings = await loadSettings();
      settings.contacts.removeWhere((c) => c.id == contactId);
      return await saveSettings(settings);
    } catch (e) {
      print('❌ Error deleting contact: $e');
      return false;
    }
  }

  /// Get all contacts that can receive messages
  static Future<List<SOSContact>> getEnabledMessageContacts() async {
    final settings = await loadSettings();
    return settings.contacts.where((c) => c.canSendMessage).toList();
  }

  /// Get all contacts that can receive calls
  static Future<List<SOSContact>> getEnabledCallContacts() async {
    final settings = await loadSettings();
    return settings.contacts.where((c) => c.canMakeCall).toList();
  }

  /// Update guardian phone number
  static Future<bool> updateGuardianPhone(String phoneNumber) async {
    try {
      var settings = await loadSettings();
      settings.guardianPhoneNumber = phoneNumber;
      return await saveSettings(settings);
    } catch (e) {
      print('❌ Error updating guardian phone: $e');
      return false;
    }
  }

  /// Update selected message types
  static Future<bool> updateMessageTypes(List<String> types) async {
    try {
      var settings = await loadSettings();
      settings.selectedMessageTypes = types;
      return await saveSettings(settings);
    } catch (e) {
      print('❌ Error updating message types: $e');
      return false;
    }
  }

  /// Clear all cached data
  static void clearCache() {
    _cachedSettings = null;
  }
}
