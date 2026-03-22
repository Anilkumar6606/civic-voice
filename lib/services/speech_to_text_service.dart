import 'dart:io';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';
import '../models/language.dart';

class SpeechRecognitionResult {
  final String recognizedText;
  final double confidence;
  final String language;
  final bool isFinal;

  SpeechRecognitionResult({
    required this.recognizedText,
    required this.confidence,
    required this.language,
    required this.isFinal,
  });

  Map<String, dynamic> toJson() {
    return {
      'recognizedText': recognizedText,
      'confidence': confidence,
      'language': language,
      'isFinal': isFinal,
      'timestamp': DateTime.now().toIso8601String(),
    };
  }
}

class SpeechToTextService {
  static final SpeechToTextService _instance = SpeechToTextService._internal();
  factory SpeechToTextService() => _instance;
  SpeechToTextService._internal();

  late stt.SpeechToText _speech;
  bool _isInitialized = false;
  bool _isListening = false;
  String _currentLanguage = 'en-US';
  
  // Callbacks
  Function(SpeechRecognitionResult)? onResult;
  Function(String)? onError;
  Function()? onListeningStart;
  Function()? onListeningStop;

  bool get isInitialized => _isInitialized;
  bool get isListening => _isListening;
  String get currentLanguage => _currentLanguage;

  Future<bool> initialize() async {
    try {
      _speech = stt.SpeechToText();
      
      // Request microphone permission
      final hasPermission = await _requestMicrophonePermission();
      if (!hasPermission) {
        print('❌ Microphone permission denied');
        return false;
      }

      // Initialize speech recognition
      final isAvailable = await _speech.initialize(
        onError: (error) {
          print('❌ Speech recognition error: ${error.errorMsg}');
          onError?.call(error.errorMsg);
          _isListening = false;
        },
        onStatus: (status) {
          print('🎤 Speech recognition status: $status');
          
          if (status == 'listening') {
            _isListening = true;
            onListeningStart?.call();
          } else if (status == 'notListening') {
            _isListening = false;
            onListeningStop?.call();
          }
        },
      );

      if (isAvailable) {
        _isInitialized = true;
        print('🎤 Speech-to-text service initialized successfully');
        
        // Log available locales
        final locales = await _speech.locales();
        print('📱 Available speech locales: ${locales.length}');
        for (final locale in locales.take(5)) {
          print('   ${locale.localeId}: ${locale.name}');
        }
        
        return true;
      } else {
        print('❌ Speech recognition not available on this device');
        return false;
      }
    } catch (e) {
      print('❌ Speech-to-text initialization failed: $e');
      return false;
    }
  }

  Future<bool> _requestMicrophonePermission() async {
    try {
      // Check current permission status
      var status = await Permission.microphone.status;
      print('🎤 Current microphone permission status: $status');
      
      if (status == PermissionStatus.granted) {
        print('✅ Microphone permission already granted');
        return true;
      }
      
      if (status == PermissionStatus.denied) {
        print('🔄 Requesting microphone permission...');
        status = await Permission.microphone.request();
      }
      
      if (status == PermissionStatus.granted) {
        print('✅ Microphone permission granted');
        return true;
      } else if (status == PermissionStatus.denied) {
        print('❌ Microphone permission denied by user');
        return false;
      } else if (status == PermissionStatus.permanentlyDenied) {
        print('❌ Microphone permission permanently denied');
        print('💡 User needs to enable permission in device settings');
        // Optionally open app settings
        // await openAppSettings();
        return false;
      } else {
        print('❌ Microphone permission status: $status');
        return false;
      }
    } catch (e) {
      print('❌ Error requesting microphone permission: $e');
      return false;
    }
  }

  Future<bool> startListening({
    String? language,
    Duration? timeout,
  }) async {
    try {
      if (!_isInitialized) {
        print('❌ Speech-to-text not initialized');
        return false;
      }

      if (_isListening) {
        print('⚠️ Already listening');
        return false;
      }

      // Set language if provided
      if (language != null) {
        _currentLanguage = _convertLanguageCode(language);
      }

      print('🎤 Starting speech recognition in language: $_currentLanguage');

      await _speech.listen(
        onResult: (result) {
          final recognitionResult = SpeechRecognitionResult(
            recognizedText: result.recognizedWords,
            confidence: result.confidence,
            language: _currentLanguage,
            isFinal: result.finalResult,
          );

          print('🗣️ Speech result: "${result.recognizedWords}" (confidence: ${result.confidence})');
          onResult?.call(recognitionResult);
        },
        localeId: _currentLanguage,
        partialResults: true,
        cancelOnError: true,
        listenMode: stt.ListenMode.confirmation,
      );

      return true;
    } catch (e) {
      print('❌ Error starting speech recognition: $e');
      onError?.call(e.toString());
      return false;
    }
  }

  Future<void> stopListening() async {
    try {
      if (_isListening) {
        await _speech.stop();
        _isListening = false;
        print('🎤 Speech recognition stopped');
      }
    } catch (e) {
      print('❌ Error stopping speech recognition: $e');
    }
  }

  Future<void> cancelListening() async {
    try {
      if (_isListening) {
        await _speech.cancel();
        _isListening = false;
        print('🎤 Speech recognition cancelled');
      }
    } catch (e) {
      print('❌ Error cancelling speech recognition: $e');
    }
  }

  String _convertLanguageCode(String languageCode) {
    // Convert ISO 639-1 codes to speech recognition locale IDs
    final Map<String, String> codeMapping = {
      'en': 'en-US',
      'hi': 'hi-IN',
      'te': 'te-IN',
      'ta': 'ta-IN',
      'bn': 'bn-IN',
      'gu': 'gu-IN',
      'kn': 'kn-IN',
      'ml': 'ml-IN',
      'mr': 'mr-IN',
      'pa': 'pa-IN',
      'or': 'or-IN',
      'as': 'as-IN',
      'ur': 'ur-IN',
      'es': 'es-ES',
      'fr': 'fr-FR',
      'de': 'de-DE',
      'it': 'it-IT',
      'pt': 'pt-PT',
      'ru': 'ru-RU',
      'zh': 'zh-CN',
      'ja': 'ja-JP',
      'ko': 'ko-KR',
      'ar': 'ar-SA',
      'tr': 'tr-TR',
      'nl': 'nl-NL',
      'sv': 'sv-SE',
      'no': 'no-NO',
      'da': 'da-DK',
      'fi': 'fi-FI',
      'pl': 'pl-PL',
      'cs': 'cs-CZ',
      'sk': 'sk-SK',
      'hu': 'hu-HU',
      'ro': 'ro-RO',
      'bg': 'bg-BG',
      'hr': 'hr-HR',
      'sr': 'sr-RS',
      'sl': 'sl-SI',
      'et': 'et-EE',
      'lv': 'lv-LV',
      'lt': 'lt-LT',
    };

    return codeMapping[languageCode] ?? 'en-US';
  }

  Future<List<stt.LocaleName>> getAvailableLanguages() async {
    try {
      if (!_isInitialized) {
        await initialize();
      }
      
      if (_isInitialized) {
        return await _speech.locales();
      }
      
      return [];
    } catch (e) {
      print('❌ Error getting available languages: $e');
      return [];
    }
  }

  bool isLanguageSupported(String languageCode) {
    final localeId = _convertLanguageCode(languageCode);
    // This is a simplified check - in practice, you'd check against actual available locales
    return localeId.isNotEmpty;
  }

  Future<bool> hasPermission() async {
    try {
      final status = await Permission.microphone.status;
      return status == PermissionStatus.granted;
    } catch (e) {
      return false;
    }
  }

  void setCallbacks({
    Function(SpeechRecognitionResult)? onResult,
    Function(String)? onError,
    Function()? onListeningStart,
    Function()? onListeningStop,
  }) {
    this.onResult = onResult;
    this.onError = onError;
    this.onListeningStart = onListeningStart;
    this.onListeningStop = onListeningStop;
  }

  void dispose() {
    if (_isListening) {
      stopListening();
    }
    _isInitialized = false;
  }
}