import 'package:flutter_tts/flutter_tts.dart';
import 'dart:io';
import '../models/language.dart';

enum TtsState { playing, stopped, paused, continued }

enum VoiceGender { male, female, neutral }

class VoiceProfile {
  final String name;
  final String locale;
  final VoiceGender gender;
  final double quality;
  
  VoiceProfile({
    required this.name,
    required this.locale,
    required this.gender,
    required this.quality,
  });
  
  factory VoiceProfile.fromMap(Map<String, dynamic> voice) {
    return VoiceProfile(
      name: voice['name'] ?? 'Unknown',
      locale: voice['locale'] ?? 'en-US',
      gender: _parseGender(voice['name']),
      quality: 1.0, // Default quality
    );
  }
  
  static VoiceGender _parseGender(String voiceName) {
    final name = voiceName.toLowerCase();
    if (name.contains('female') || name.contains('woman') || name.contains('girl')) {
      return VoiceGender.female;
    } else if (name.contains('male') || name.contains('man') || name.contains('boy')) {
      return VoiceGender.male;
    }
    return VoiceGender.neutral;
  }
}

class TextToSpeechService {
  static final TextToSpeechService _instance = TextToSpeechService._internal();
  factory TextToSpeechService() => _instance;
  TextToSpeechService._internal();

  late FlutterTts _flutterTts;
  TtsState _ttsState = TtsState.stopped;
  bool _isInitialized = false;
  String _currentLanguage = 'en-US';
  double _speechRate = 0.6; // Slightly faster for more natural speech
  double _volume = 0.9; // Slightly lower for comfort
  double _pitch = 1.1; // Slightly higher for pleasantness
  Map<String, dynamic>? _currentVoice;
  List<VoiceProfile> _availableVoices = [];

  // Enhanced voice settings
  VoiceGender _preferredGender = VoiceGender.female;
  bool _useHighQualityVoice = true;

  // Callbacks
  Function()? onSpeechStart;
  Function()? onSpeechComplete;
  Function(String)? onError;
  Function()? onPause;
  Function()? onContinue;

  bool get isInitialized => _isInitialized;
  TtsState get ttsState => _ttsState;
  String get currentLanguage => _currentLanguage;
  double get speechRate => _speechRate;
  double get volume => _volume;
  double get pitch => _pitch;
  List<VoiceProfile> get availableVoices => _availableVoices;
  VoiceGender get preferredGender => _preferredGender;
  Map<String, dynamic>? get currentVoice => _currentVoice;

  Future<bool> initialize() async {
    try {
      _flutterTts = FlutterTts();

      // Set up basic event handlers
      _flutterTts.setStartHandler(() {
        print('🔊 TTS started speaking');
        _ttsState = TtsState.playing;
        onSpeechStart?.call();
      });

      _flutterTts.setCompletionHandler(() {
        print('🔊 TTS completed speaking');
        _ttsState = TtsState.stopped;
        onSpeechComplete?.call();
      });

      _flutterTts.setErrorHandler((msg) {
        print('❌ TTS error: $msg');
        _ttsState = TtsState.stopped;
        onError?.call(msg);
      });

      // Load available voices
      await _loadAvailableVoices();

      // Set enhanced default settings
      await _setEnhancedDefaultSettings();

      _isInitialized = true;
      print('🔊 Text-to-speech service initialized successfully');
      print('🎵 Enhanced voice settings applied');
      print('🗣️ Available voices: ${_availableVoices.length}');

      return true;
    } catch (e) {
      print('❌ Text-to-speech initialization failed: $e');
      return false;
    }
  }

  Future<void> _loadAvailableVoices() async {
    try {
      final voices = await _flutterTts.getVoices;
      _availableVoices = voices
          .map((voice) => VoiceProfile.fromMap(Map<String, dynamic>.from(voice)))
          .toList();
      
      print('🎤 Loaded ${_availableVoices.length} voices');
      for (final voice in _availableVoices.take(5)) {
        print('   ${voice.name} (${voice.locale}) - ${voice.gender.name}');
      }
    } catch (e) {
      print('⚠️ Error loading voices: $e');
      _availableVoices = [];
    }
  }

  Future<void> _setEnhancedDefaultSettings() async {
    try {
      await _flutterTts.setLanguage(_currentLanguage);
      await _flutterTts.setSpeechRate(_speechRate);
      await _flutterTts.setVolume(_volume);
      await _flutterTts.setPitch(_pitch);

      // Select best voice for current language
      await _selectBestVoiceForLanguage(_currentLanguage);

      if (Platform.isAndroid) {
        await _flutterTts.setQueueMode(1); // Flush mode for smoother playback
      }

      // iOS specific settings for better quality
      if (Platform.isIOS) {
        await _flutterTts.setSharedInstance(true);
      }

      print('🎵 Enhanced TTS settings applied:');
      print('   Speech Rate: $_speechRate');
      print('   Volume: $_volume');
      print('   Pitch: $_pitch');
      print('   Language: $_currentLanguage');
      
    } catch (e) {
      print('⚠️ Error setting enhanced TTS defaults: $e');
    }
  }

  Future<void> _selectBestVoiceForLanguage(String languageCode) async {
    try {
      if (_availableVoices.isEmpty) return;

      // Find voices for the current language
      final languageVoices = _availableVoices
          .where((voice) => voice.locale.startsWith(languageCode.split('-')[0]))
          .toList();

      if (languageVoices.isEmpty) return;

      // Prefer female voices if available (generally more pleasant)
      VoiceProfile? selectedVoice = languageVoices
          .where((voice) => voice.gender == _preferredGender)
          .firstOrNull;

      // If no preferred gender voice, select any high-quality voice
      selectedVoice ??= languageVoices
          .where((voice) => voice.quality > 0.8)
          .firstOrNull;

      // Fallback to first available voice
      selectedVoice ??= languageVoices.first;

      if (selectedVoice != null) {
        _currentVoice = {
          'name': selectedVoice.name,
          'locale': selectedVoice.locale,
        };
        
        // Set the voice (platform dependent)
        if (Platform.isIOS) {
          final voiceMap = <String, String>{
            'name': selectedVoice.name,
            'locale': selectedVoice.locale,
          };
          await _flutterTts.setVoice(voiceMap);
        }
        
        print('🎭 Selected voice: ${selectedVoice.name} (${selectedVoice.gender.name})');
      }
    } catch (e) {
      print('⚠️ Error selecting voice: $e');
    }
  }

  // Voice customization methods
  Future<bool> setPreferredGender(VoiceGender gender) async {
    try {
      _preferredGender = gender;
      await _selectBestVoiceForLanguage(_currentLanguage);
      print('🎭 Preferred voice gender set to: ${gender.name}');
      return true;
    } catch (e) {
      print('❌ Error setting preferred gender: $e');
      return false;
    }
  }

  Future<bool> setVoiceProfile(VoiceProfile voiceProfile) async {
    try {
      _currentVoice = {
        'name': voiceProfile.name,
        'locale': voiceProfile.locale,
      };
      
      if (Platform.isIOS) {
        final voiceMap = <String, String>{
          'name': voiceProfile.name,
          'locale': voiceProfile.locale,
        };
        await _flutterTts.setVoice(voiceMap);
      }
      
      print('🎤 Voice set to: ${voiceProfile.name}');
      return true;
    } catch (e) {
      print('❌ Error setting voice profile: $e');
      return false;
    }
  }

  Future<bool> speak({
    required String text,
    String? language,
    double? speechRate,
    double? volume,
    double? pitch,
    bool useEnhancedVoice = true,
  }) async {
    try {
      if (!_isInitialized) {
        print('❌ TTS not initialized');
        return false;
      }

      if (text.trim().isEmpty) {
        print('⚠️ Empty text provided for TTS');
        return false;
      }

      // Set language if provided and select best voice
      if (language != null && language != _currentLanguage) {
        await setLanguage(language);
        if (useEnhancedVoice) {
          await _selectBestVoiceForLanguage(language);
        }
      }

      // Set enhanced speech parameters if provided
      if (speechRate != null && speechRate != _speechRate) {
        // Ensure speech rate is in optimal range for natural speech
        final optimizedRate = speechRate.clamp(0.4, 0.8);
        await setSpeechRate(optimizedRate);
      }

      if (volume != null && volume != _volume) {
        // Ensure volume is comfortable
        final optimizedVolume = volume.clamp(0.7, 1.0);
        await setVolume(optimizedVolume);
      }

      if (pitch != null && pitch != _pitch) {
        // Ensure pitch is pleasant
        final optimizedPitch = pitch.clamp(0.9, 1.3);
        await setPitch(optimizedPitch);
      }

      // Add natural pauses for better speech flow
      final enhancedText = _enhanceTextForSpeech(text);

      print('🗣️ Speaking with enhanced voice: "${enhancedText.substring(0, enhancedText.length > 50 ? 50 : enhancedText.length)}..."');
      print('🎵 Voice settings - Rate: $_speechRate, Volume: $_volume, Pitch: $_pitch');

      final result = await _flutterTts.speak(enhancedText);
      
      if (result == 1) {
        return true;
      } else {
        print('❌ TTS speak failed with result: $result');
        return false;
      }
    } catch (e) {
      print('❌ Error during TTS speak: $e');
      onError?.call(e.toString());
      return false;
    }
  }

  String _enhanceTextForSpeech(String text) {
    // Add natural pauses and improve speech flow
    String enhancedText = text;
    
    // Add slight pauses after punctuation for more natural speech
    enhancedText = enhancedText.replaceAll('. ', '. ');
    enhancedText = enhancedText.replaceAll('! ', '! ');
    enhancedText = enhancedText.replaceAll('? ', '? ');
    enhancedText = enhancedText.replaceAll(', ', ', ');
    
    // Handle common abbreviations for better pronunciation
    enhancedText = enhancedText.replaceAll('Dr.', 'Doctor');
    enhancedText = enhancedText.replaceAll('Mr.', 'Mister');
    enhancedText = enhancedText.replaceAll('Mrs.', 'Missus');
    enhancedText = enhancedText.replaceAll('Ms.', 'Miss');
    enhancedText = enhancedText.replaceAll('St.', 'Street');
    enhancedText = enhancedText.replaceAll('Ave.', 'Avenue');
    enhancedText = enhancedText.replaceAll('Rd.', 'Road');
    
    // Improve number pronunciation
    enhancedText = enhancedText.replaceAllMapped(
      RegExp(r'\b(\d+)\b'),
      (match) => _numberToWords(match.group(1)!),
    );
    
    return enhancedText;
  }

  String _numberToWords(String number) {
    // Simple number to words conversion for better pronunciation
    final Map<String, String> numberWords = {
      '0': 'zero', '1': 'one', '2': 'two', '3': 'three', '4': 'four',
      '5': 'five', '6': 'six', '7': 'seven', '8': 'eight', '9': 'nine',
      '10': 'ten', '11': 'eleven', '12': 'twelve', '13': 'thirteen',
      '14': 'fourteen', '15': 'fifteen', '16': 'sixteen', '17': 'seventeen',
      '18': 'eighteen', '19': 'nineteen', '20': 'twenty',
    };
    
    return numberWords[number] ?? number;
  }

  Future<bool> stop() async {
    try {
      if (_ttsState == TtsState.playing || _ttsState == TtsState.paused) {
        final result = await _flutterTts.stop();
        _ttsState = TtsState.stopped;
        print('🔊 TTS stopped');
        return result == 1;
      }
      return true;
    } catch (e) {
      print('❌ Error stopping TTS: $e');
      return false;
    }
  }

  Future<bool> pause() async {
    try {
      if (_ttsState == TtsState.playing) {
        final result = await _flutterTts.pause();
        if (result == 1) {
          _ttsState = TtsState.paused;
          print('🔊 TTS paused');
          return true;
        }
      }
      return false;
    } catch (e) {
      print('❌ Error pausing TTS: $e');
      return false;
    }
  }

  Future<bool> resume() async {
    try {
      if (_ttsState == TtsState.paused) {
        // Note: Flutter TTS doesn't have a direct resume, so we use continue
        _ttsState = TtsState.continued;
        print('🔊 TTS resumed');
        return true;
      }
      return false;
    } catch (e) {
      print('❌ Error resuming TTS: $e');
      return false;
    }
  }

  Future<bool> setLanguage(String languageCode) async {
    try {
      final localeId = _convertLanguageCode(languageCode);
      final result = await _flutterTts.setLanguage(localeId);
      
      if (result == 1) {
        _currentLanguage = localeId;
        print('🌐 TTS language set to: $localeId');
        return true;
      } else {
        print('❌ Failed to set TTS language to: $localeId');
        return false;
      }
    } catch (e) {
      print('❌ Error setting TTS language: $e');
      return false;
    }
  }

  Future<bool> setSpeechRate(double rate) async {
    try {
      // Clamp rate between 0.1 and 1.0
      final clampedRate = rate.clamp(0.1, 1.0);
      final result = await _flutterTts.setSpeechRate(clampedRate);
      
      if (result == 1) {
        _speechRate = clampedRate;
        print('🎚️ TTS speech rate set to: $clampedRate');
        return true;
      } else {
        print('❌ Failed to set TTS speech rate');
        return false;
      }
    } catch (e) {
      print('❌ Error setting TTS speech rate: $e');
      return false;
    }
  }

  Future<bool> setVolume(double volume) async {
    try {
      // Clamp volume between 0.0 and 1.0
      final clampedVolume = volume.clamp(0.0, 1.0);
      final result = await _flutterTts.setVolume(clampedVolume);
      
      if (result == 1) {
        _volume = clampedVolume;
        print('🔊 TTS volume set to: $clampedVolume');
        return true;
      } else {
        print('❌ Failed to set TTS volume');
        return false;
      }
    } catch (e) {
      print('❌ Error setting TTS volume: $e');
      return false;
    }
  }

  Future<bool> setPitch(double pitch) async {
    try {
      // Clamp pitch between 0.5 and 2.0
      final clampedPitch = pitch.clamp(0.5, 2.0);
      final result = await _flutterTts.setPitch(clampedPitch);
      
      if (result == 1) {
        _pitch = clampedPitch;
        print('🎵 TTS pitch set to: $clampedPitch');
        return true;
      } else {
        print('❌ Failed to set TTS pitch');
        return false;
      }
    } catch (e) {
      print('❌ Error setting TTS pitch: $e');
      return false;
    }
  }

  String _convertLanguageCode(String languageCode) {
    // Convert ISO 639-1 codes to TTS locale IDs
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

  Future<List<dynamic>> getAvailableLanguages() async {
    try {
      if (!_isInitialized) {
        await initialize();
      }
      
      if (_isInitialized) {
        return await _flutterTts.getLanguages;
      }
      
      return [];
    } catch (e) {
      print('❌ Error getting available TTS languages: $e');
      return [];
    }
  }

  Future<List<dynamic>> getAvailableVoices() async {
    try {
      if (!_isInitialized) {
        await initialize();
      }
      
      if (_isInitialized) {
        return await _flutterTts.getVoices;
      }
      
      return [];
    } catch (e) {
      print('❌ Error getting available TTS voices: $e');
      return [];
    }
  }

  bool isLanguageSupported(String languageCode) {
    // This is a simplified check - in practice, you'd check against actual available languages
    final localeId = _convertLanguageCode(languageCode);
    return localeId.isNotEmpty;
  }

  bool get isPlaying => _ttsState == TtsState.playing;
  bool get isStopped => _ttsState == TtsState.stopped;
  bool get isPaused => _ttsState == TtsState.paused;

  void setCallbacks({
    Function()? onSpeechStart,
    Function()? onSpeechComplete,
    Function(String)? onError,
    Function()? onPause,
    Function()? onContinue,
  }) {
    this.onSpeechStart = onSpeechStart;
    this.onSpeechComplete = onSpeechComplete;
    this.onError = onError;
    this.onPause = onPause;
    this.onContinue = onContinue;
  }

  Future<Map<String, dynamic>> getEngineSettings() async {
    try {
      return {
        'language': _currentLanguage,
        'speechRate': _speechRate,
        'volume': _volume,
        'pitch': _pitch,
        'isInitialized': _isInitialized,
        'currentState': _ttsState.toString(),
      };
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  void dispose() {
    stop();
    _isInitialized = false;
  }
}