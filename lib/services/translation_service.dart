import 'dart:convert';
import 'package:translator/translator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/language.dart';
import '../utils/constants.dart';

class TranslationResult {
  final String translatedText;
  final String sourceLanguage;
  final String targetLanguage;
  final double confidence;
  final bool isFromCache;

  TranslationResult({
    required this.translatedText,
    required this.sourceLanguage,
    required this.targetLanguage,
    this.confidence = 1.0,
    this.isFromCache = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'translatedText': translatedText,
      'sourceLanguage': sourceLanguage,
      'targetLanguage': targetLanguage,
      'confidence': confidence,
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  factory TranslationResult.fromJson(Map<String, dynamic> json) {
    return TranslationResult(
      translatedText: json['translatedText'],
      sourceLanguage: json['sourceLanguage'],
      targetLanguage: json['targetLanguage'],
      confidence: json['confidence']?.toDouble() ?? 1.0,
      isFromCache: true,
    );
  }
}

class TranslationService {
  static final TranslationService _instance = TranslationService._internal();
  factory TranslationService() => _instance;
  TranslationService._internal();

  final GoogleTranslator _translator = GoogleTranslator();
  SharedPreferences? _prefs;
  
  // Cache settings
  static const String _cachePrefix = 'translation_cache_';
  static const int _maxCacheSize = 1000;
  static const Duration _cacheExpiry = Duration(days: 7);

  Future<void> initialize() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      await _cleanExpiredCache();
      print('🌐 Translation service initialized');
    } catch (e) {
      print('❌ Translation service initialization failed: $e');
    }
  }

  /// Translate text from source language to target language
  Future<TranslationResult?> translateText({
    required String text,
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    try {
      if (text.trim().isEmpty) {
        return null;
      }

      // Check cache first
      final cachedResult = await _getCachedTranslation(
        text: text,
        targetLanguage: targetLanguage,
        sourceLanguage: sourceLanguage,
      );
      
      if (cachedResult != null) {
        print('🎯 Using cached translation: ${text.substring(0, text.length > 30 ? 30 : text.length)}...');
        return cachedResult;
      }

      // Check internet connectivity
      final connectivity = await Connectivity().checkConnectivity();
      if (connectivity == ConnectivityResult.none) {
        print('❌ No internet connection for translation');
        return null;
      }

      print('🌐 Translating: ${text.substring(0, text.length > 50 ? 50 : text.length)}...');
      print('🔄 From: ${sourceLanguage ?? 'auto'} → To: $targetLanguage');

      // Perform translation
      final translation = await _translator.translate(
        text,
        from: sourceLanguage ?? 'auto',
        to: targetLanguage,
      );

      final result = TranslationResult(
        translatedText: translation.text,
        sourceLanguage: translation.sourceLanguage.code,
        targetLanguage: targetLanguage,
        confidence: 0.95, // Google Translate typically has high confidence
      );

      // Cache the result
      await _cacheTranslation(
        text: text,
        result: result,
        sourceLanguage: sourceLanguage,
      );

      print('✅ Translation successful: ${result.translatedText.substring(0, result.translatedText.length > 50 ? 50 : result.translatedText.length)}...');
      return result;

    } catch (e) {
      print('❌ Translation failed: $e');
      return null;
    }
  }

  /// Detect the language of the given text
  Future<String?> detectLanguage(String text) async {
    try {
      if (text.trim().isEmpty) {
        return null;
      }

      // Check cache for language detection
      final cacheKey = 'detect_${text.hashCode}';
      final cached = _prefs?.getString(cacheKey);
      if (cached != null) {
        final data = jsonDecode(cached);
        final timestamp = DateTime.parse(data['timestamp']);
        if (DateTime.now().difference(timestamp) < _cacheExpiry) {
          print('🎯 Using cached language detection: ${data['language']}');
          return data['language'];
        }
      }

      // Check internet connectivity
      final connectivity = await Connectivity().checkConnectivity();
      if (connectivity == ConnectivityResult.none) {
        print('❌ No internet connection for language detection');
        return null;
      }

      print('🔍 Detecting language for: ${text.substring(0, text.length > 30 ? 30 : text.length)}...');

      // Use Google Translate to detect language
      final translation = await _translator.translate(text, from: 'auto', to: 'en');
      final detectedLanguage = translation.sourceLanguage.code;

      // Cache the result
      await _prefs?.setString(cacheKey, jsonEncode({
        'language': detectedLanguage,
        'timestamp': DateTime.now().toIso8601String(),
      }));

      print('✅ Detected language: $detectedLanguage');
      return detectedLanguage;

    } catch (e) {
      print('❌ Language detection failed: $e');
      return null;
    }
  }

  /// Get cached translation if available and not expired
  Future<TranslationResult?> _getCachedTranslation({
    required String text,
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    try {
      if (_prefs == null) return null;

      final cacheKey = _getCacheKey(
        text: text,
        targetLanguage: targetLanguage,
        sourceLanguage: sourceLanguage,
      );

      final cached = _prefs!.getString(cacheKey);
      if (cached == null) return null;

      final data = jsonDecode(cached);
      final timestamp = DateTime.parse(data['timestamp']);
      
      // Check if cache is expired
      if (DateTime.now().difference(timestamp) > _cacheExpiry) {
        await _prefs!.remove(cacheKey);
        return null;
      }

      return TranslationResult.fromJson(data);
    } catch (e) {
      print('⚠️ Error reading translation cache: $e');
      return null;
    }
  }

  /// Cache translation result
  Future<void> _cacheTranslation({
    required String text,
    required TranslationResult result,
    String? sourceLanguage,
  }) async {
    try {
      if (_prefs == null) return;

      final cacheKey = _getCacheKey(
        text: text,
        targetLanguage: result.targetLanguage,
        sourceLanguage: sourceLanguage,
      );

      await _prefs!.setString(cacheKey, jsonEncode(result.toJson()));
      
      // Manage cache size
      await _manageCacheSize();
    } catch (e) {
      print('⚠️ Error caching translation: $e');
    }
  }

  /// Generate cache key for translation
  String _getCacheKey({
    required String text,
    required String targetLanguage,
    String? sourceLanguage,
  }) {
    final key = '${text.hashCode}_${sourceLanguage ?? 'auto'}_$targetLanguage';
    return '$_cachePrefix$key';
  }

  /// Clean expired cache entries
  Future<void> _cleanExpiredCache() async {
    try {
      if (_prefs == null) return;

      final keys = _prefs!.getKeys()
          .where((key) => key.startsWith(_cachePrefix))
          .toList();

      for (final key in keys) {
        final cached = _prefs!.getString(key);
        if (cached != null) {
          try {
            final data = jsonDecode(cached);
            final timestamp = DateTime.parse(data['timestamp']);
            
            if (DateTime.now().difference(timestamp) > _cacheExpiry) {
              await _prefs!.remove(key);
            }
          } catch (e) {
            // Remove invalid cache entries
            await _prefs!.remove(key);
          }
        }
      }

      print('🧹 Translation cache cleaned');
    } catch (e) {
      print('⚠️ Error cleaning translation cache: $e');
    }
  }

  /// Manage cache size to prevent unlimited growth
  Future<void> _manageCacheSize() async {
    try {
      if (_prefs == null) return;

      final keys = _prefs!.getKeys()
          .where((key) => key.startsWith(_cachePrefix))
          .toList();

      if (keys.length > _maxCacheSize) {
        // Remove oldest entries
        final entriesToRemove = keys.length - _maxCacheSize;
        final keysWithTimestamp = <String, DateTime>{};

        for (final key in keys) {
          final cached = _prefs!.getString(key);
          if (cached != null) {
            try {
              final data = jsonDecode(cached);
              keysWithTimestamp[key] = DateTime.parse(data['timestamp']);
            } catch (e) {
              // Remove invalid entries
              await _prefs!.remove(key);
            }
          }
        }

        // Sort by timestamp and remove oldest
        final sortedKeys = keysWithTimestamp.entries
            .toList()
            ..sort((a, b) => a.value.compareTo(b.value));

        for (int i = 0; i < entriesToRemove && i < sortedKeys.length; i++) {
          await _prefs!.remove(sortedKeys[i].key);
        }

        print('🗂️ Translation cache size managed: removed $entriesToRemove entries');
      }
    } catch (e) {
      print('⚠️ Error managing translation cache size: $e');
    }
  }

  /// Clear all translation cache
  Future<void> clearCache() async {
    try {
      if (_prefs == null) return;

      final keys = _prefs!.getKeys()
          .where((key) => key.startsWith(_cachePrefix))
          .toList();

      for (final key in keys) {
        await _prefs!.remove(key);
      }

      print('🗑️ Translation cache cleared');
    } catch (e) {
      print('⚠️ Error clearing translation cache: $e');
    }
  }

  /// Get cache statistics
  Future<Map<String, dynamic>> getCacheStats() async {
    try {
      if (_prefs == null) {
        return {'error': 'Preferences not initialized'};
      }

      final keys = _prefs!.getKeys()
          .where((key) => key.startsWith(_cachePrefix))
          .toList();

      int validEntries = 0;
      int expiredEntries = 0;
      DateTime? oldestEntry;
      DateTime? newestEntry;

      for (final key in keys) {
        final cached = _prefs!.getString(key);
        if (cached != null) {
          try {
            final data = jsonDecode(cached);
            final timestamp = DateTime.parse(data['timestamp']);
            
            if (DateTime.now().difference(timestamp) > _cacheExpiry) {
              expiredEntries++;
            } else {
              validEntries++;
              
              if (oldestEntry == null || timestamp.isBefore(oldestEntry)) {
                oldestEntry = timestamp;
              }
              if (newestEntry == null || timestamp.isAfter(newestEntry)) {
                newestEntry = timestamp;
              }
            }
          } catch (e) {
            expiredEntries++;
          }
        }
      }

      return {
        'totalEntries': keys.length,
        'validEntries': validEntries,
        'expiredEntries': expiredEntries,
        'oldestEntry': oldestEntry?.toIso8601String(),
        'newestEntry': newestEntry?.toIso8601String(),
        'maxCacheSize': _maxCacheSize,
        'cacheExpiryDays': _cacheExpiry.inDays,
      };
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  /// Batch translate multiple texts
  Future<List<TranslationResult?>> batchTranslate({
    required List<String> texts,
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    final results = <TranslationResult?>[];
    
    for (final text in texts) {
      final result = await translateText(
        text: text,
        targetLanguage: targetLanguage,
        sourceLanguage: sourceLanguage,
      );
      results.add(result);
      
      // Small delay to avoid rate limiting
      await Future.delayed(const Duration(milliseconds: 100));
    }
    
    return results;
  }

  /// Check if translation service is available
  Future<bool> isAvailable() async {
    try {
      final connectivity = await Connectivity().checkConnectivity();
      return connectivity != ConnectivityResult.none;
    } catch (e) {
      return false;
    }
  }

  /// Get supported languages that are available for translation
  List<SupportedLanguage> getSupportedLanguages() {
    return ChatbotLanguages.supported;
  }

  /// Validate language code
  bool isLanguageSupported(String languageCode) {
    return ChatbotLanguages.getByCode(languageCode) != null;
  }
}