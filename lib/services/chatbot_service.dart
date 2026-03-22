import 'dart:convert';
import 'dart:io';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/chat_message.dart';
import '../models/language.dart';
import 'translation_service.dart';
import 'speech_to_text_service.dart';
import 'text_to_speech_service.dart';

class ChatbotService {
  static final ChatbotService _instance = ChatbotService._internal();
  factory ChatbotService() => _instance;
  ChatbotService._internal();

  // Services
  final TranslationService _translationService = TranslationService();
  final SpeechToTextService _speechService = SpeechToTextService();
  final TextToSpeechService _ttsService = TextToSpeechService();

  // Hive boxes
  Box<ChatMessage>? _messagesBox;
  Box<ChatSession>? _sessionsBox;

  // Current session
  ChatSession? _currentSession;
  String _primaryLanguage = 'en';
  String? _secondaryLanguage;

  // State
  bool _isInitialized = false;
  final Uuid _uuid = const Uuid();

  // Callbacks
  Function(ChatMessage)? onMessageReceived;
  Function(String)? onError;
  Function(bool)? onListeningStateChanged;

  bool get isInitialized => _isInitialized;
  ChatSession? get currentSession => _currentSession;
  String get primaryLanguage => _primaryLanguage;
  String? get secondaryLanguage => _secondaryLanguage;
  TextToSpeechService get textToSpeechService => _ttsService;

  Future<bool> initialize() async {
    try {
      print('🤖 Initializing chatbot service...');

      // Initialize Hive boxes with error handling for corrupted data
      try {
        _messagesBox = await Hive.openBox<ChatMessage>('chat_messages');
        _sessionsBox = await Hive.openBox<ChatSession>('chat_sessions');
      } catch (hiveError) {
        print('⚠️ Hive box corrupted, clearing and recreating: $hiveError');
        
        // Clear corrupted boxes
        try {
          await Hive.deleteBoxFromDisk('chat_messages');
          await Hive.deleteBoxFromDisk('chat_sessions');
        } catch (e) {
          print('🔧 Error clearing corrupted boxes: $e');
        }
        
        // Recreate boxes
        _messagesBox = await Hive.openBox<ChatMessage>('chat_messages');
        _sessionsBox = await Hive.openBox<ChatSession>('chat_sessions');
        print('✅ Hive boxes recreated successfully');
      }

      // Initialize services
      await _translationService.initialize();
      await _speechService.initialize();
      await _ttsService.initialize();

      // Set up speech service callbacks
      _speechService.setCallbacks(
        onResult: _handleSpeechResult,
        onError: (error) => onError?.call('Speech recognition error: $error'),
        onListeningStart: () => onListeningStateChanged?.call(true),
        onListeningStop: () => onListeningStateChanged?.call(false),
      );

      _isInitialized = true;
      print('✅ Chatbot service initialized successfully');
      return true;
    } catch (e) {
      print('❌ Chatbot service initialization failed: $e');
      return false;
    }
  }

  Future<ChatSession> createNewSession({
    String? title,
    String? primaryLanguage,
    String? secondaryLanguage,
  }) async {
    try {
      final sessionId = _uuid.v4();
      final now = DateTime.now();

      final session = ChatSession(
        id: sessionId,
        title: title ?? 'Chat ${now.day}/${now.month}',
        createdAt: now,
        lastActivity: now,
        primaryLanguage: primaryLanguage ?? _primaryLanguage,
        secondaryLanguage: secondaryLanguage,
        messageIds: [],
        settings: {
          'autoTranslate': secondaryLanguage != null,
          'voiceEnabled': true,
          'ttsEnabled': true,
        },
      );

      await _sessionsBox?.put(sessionId, session);
      _currentSession = session;
      _primaryLanguage = session.primaryLanguage;
      _secondaryLanguage = session.secondaryLanguage;

      // Add welcome message
      await _addWelcomeMessage();

      print('✅ New chat session created: $sessionId');
      return session;
    } catch (e) {
      print('❌ Error creating new session: $e');
      throw e;
    }
  }

  Future<void> loadSession(String sessionId) async {
    try {
      final session = _sessionsBox?.get(sessionId);
      if (session != null) {
        _currentSession = session;
        _primaryLanguage = session.primaryLanguage;
        _secondaryLanguage = session.secondaryLanguage;
        print('✅ Chat session loaded: $sessionId');
      } else {
        throw Exception('Session not found: $sessionId');
      }
    } catch (e) {
      print('❌ Error loading session: $e');
      throw e;
    }
  }

  Future<List<ChatSession>> getAllSessions() async {
    try {
      final sessions = _sessionsBox?.values.toList() ?? [];
      sessions.sort((a, b) => b.lastActivity.compareTo(a.lastActivity));
      return sessions;
    } catch (e) {
      print('❌ Error getting all sessions: $e');
      return [];
    }
  }

  Future<void> deleteSession(String sessionId) async {
    try {
      // Delete all messages in the session
      final session = _sessionsBox?.get(sessionId);
      if (session != null) {
        for (final messageId in session.messageIds) {
          await _messagesBox?.delete(messageId);
        }
      }

      // Delete the session
      await _sessionsBox?.delete(sessionId);

      if (_currentSession?.id == sessionId) {
        _currentSession = null;
      }

      print('✅ Chat session deleted: $sessionId');
    } catch (e) {
      print('❌ Error deleting session: $e');
    }
  }

  Future<void> _addWelcomeMessage() async {
    if (_currentSession == null) return;

    final welcomeMessages = {
      'en': 'Hello! I\'m your civic assistant. I can help you with reporting issues, getting information, and communicating in multiple languages. How can I assist you today?',
      'hi': 'नमस्ते! मैं आपका नागरिक सहायक हूं। मैं आपको मुद्दों की रिपोर्ट करने, जानकारी प्राप्त करने और कई भाषाओं में संवाद करने में मदद कर सकता हूं। आज मैं आपकी कैसे सहायता कर सकता हूं?',
      'te': 'నమస్కారం! నేను మీ పౌర సహాయకుడిని. సమస్యలను నివేదించడం, సమాచారం పొందడం మరియు అనేక భాషలలో సంభాషించడంలో నేను మీకు సహాయం చేయగలను. ఈరోజు నేను మీకు ఎలా సహాయం చేయగలను?',
      'ta': 'வணக்கம்! நான் உங்கள் குடிமக்கள் உதவியாளர். பிரச்சினைகளை புகாரளிப்பது, தகவல் பெறுவது மற்றும் பல மொழிகளில் தொடர்புகொள்வதில் நான் உங்களுக்கு உதவ முடியும். இன்று நான் உங்களுக்கு எப்படி உதவ முடியும்?',
    };

    final welcomeText = welcomeMessages[_primaryLanguage] ?? welcomeMessages['en']!;

    final welcomeMessage = ChatMessage.system(
      id: _uuid.v4(),
      content: welcomeText,
      metadata: {'isWelcome': true},
    );

    await _addMessage(welcomeMessage);
  }

  Future<void> sendTextMessage(String text) async {
    try {
      if (_currentSession == null) {
        await createNewSession();
      }

      // Create user message
      final userMessage = ChatMessage.text(
        id: _uuid.v4(),
        content: text,
        sender: MessageSender.user,
        language: _primaryLanguage,
      );

      await _addMessage(userMessage);

      // Generate bot response
      await _generateBotResponse(text);

    } catch (e) {
      print('❌ Error sending text message: $e');
      onError?.call('Failed to send message: $e');
    }
  }

  Future<void> startVoiceInput() async {
    try {
      if (!_speechService.isInitialized) {
        await _speechService.initialize();
      }

      await _speechService.startListening(language: _primaryLanguage);
    } catch (e) {
      print('❌ Error starting voice input: $e');
      onError?.call('Failed to start voice input: $e');
    }
  }

  Future<void> stopVoiceInput() async {
    try {
      await _speechService.stopListening();
    } catch (e) {
      print('❌ Error stopping voice input: $e');
    }
  }

  void _handleSpeechResult(SpeechRecognitionResult result) {
    if (result.isFinal && result.recognizedText.isNotEmpty) {
      sendTextMessage(result.recognizedText);
    }
  }

  Future<void> _generateBotResponse(String userInput) async {
    try {
      // Simulate AI response based on user input
      String response = await _generateContextualResponse(userInput);

      // Translate if secondary language is set
      if (_secondaryLanguage != null && _secondaryLanguage != _primaryLanguage) {
        final translationResult = await _translationService.translateText(
          text: response,
          targetLanguage: _secondaryLanguage!,
          sourceLanguage: _primaryLanguage,
        );

        if (translationResult != null) {
          response = translationResult.translatedText;
        }
      }

      // Create bot message
      final botMessage = ChatMessage.text(
        id: _uuid.v4(),
        content: response,
        sender: MessageSender.bot,
        language: _secondaryLanguage ?? _primaryLanguage,
      );

      await _addMessage(botMessage);

      // Speak the response if TTS is enabled
      final session = _currentSession;
      if (session?.settings?['ttsEnabled'] == true) {
        await _ttsService.speak(
          text: response,
          language: _secondaryLanguage ?? _primaryLanguage,
        );
      }

    } catch (e) {
      print('❌ Error generating bot response: $e');
      onError?.call('Failed to generate response: $e');
    }
  }

  Future<String> _generateContextualResponse(String userInput) async {
    // This is a simplified response generator. In a real app, you'd integrate with
    // OpenAI, Gemini, or another AI service for more sophisticated responses.
    
    final lowerInput = userInput.toLowerCase();
    
    // Civic-related responses
    if (lowerInput.contains('report') || lowerInput.contains('issue') || lowerInput.contains('problem')) {
      return 'I can help you report civic issues! You can create a new report by going to the "Create Report" section. What type of issue would you like to report - road damage, waste management, infrastructure, or something else?';
    }
    
    if (lowerInput.contains('road') || lowerInput.contains('pothole') || lowerInput.contains('traffic')) {
      return 'Road and traffic issues are important for public safety. You can report potholes, traffic signal problems, or road damage through our reporting system. Make sure to include your location and photos if possible.';
    }
    
    if (lowerInput.contains('waste') || lowerInput.contains('garbage') || lowerInput.contains('trash')) {
      return 'Waste management issues affect community health. You can report overflowing bins, illegal dumping, or missed collections. The local authorities will be notified automatically.';
    }
    
    if (lowerInput.contains('water') || lowerInput.contains('leak') || lowerInput.contains('drain')) {
      return 'Water and drainage issues need quick attention. Report any water leaks, blocked drains, or sewage problems. Include photos and exact location details for faster resolution.';
    }
    
    if (lowerInput.contains('light') || lowerInput.contains('street') || lowerInput.contains('electricity')) {
      return 'Street lighting and electrical issues are safety concerns. Report broken street lights, power outages, or faulty electrical installations in public areas.';
    }
    
    // Translation and language help
    if (lowerInput.contains('translate') || lowerInput.contains('language')) {
      return 'I can help translate between multiple languages! You can change the chat language in settings, or I can translate specific messages. What language would you like to use?';
    }
    
    // Help and guidance
    if (lowerInput.contains('help') || lowerInput.contains('how') || lowerInput.contains('what')) {
      return 'I\'m here to help! You can:\n• Report civic issues with photos and location\n• Get updates on your reports\n• Translate conversations to your preferred language\n• Get information about local services\n• Use voice commands for easier interaction\n\nWhat would you like to do?';
    }
    
    // Status and updates
    if (lowerInput.contains('status') || lowerInput.contains('update') || lowerInput.contains('progress')) {
      return 'You can check the status of your reports in the "My Reports" section. Reports are tracked from submission to resolution, with real-time updates from authorities.';
    }
    
    // Greetings
    if (lowerInput.contains('hello') || lowerInput.contains('hi') || lowerInput.contains('hey')) {
      return 'Hello! I\'m your civic assistant. I can help you report issues, track reports, translate conversations, and provide information about local services. How can I assist you today?';
    }
    
    if (lowerInput.contains('thank') || lowerInput.contains('thanks')) {
      return 'You\'re welcome! I\'m always here to help with your civic needs. Feel free to ask if you need assistance with reporting issues or using any features.';
    }
    
    // Default response
    return 'I understand you\'re asking about civic services. I can help you with:\n• Reporting issues (roads, waste, water, electricity)\n• Tracking report status\n• Language translation\n• General civic information\n\nCould you please be more specific about what you need help with?';
  }

  Future<void> translateMessage(ChatMessage message, String targetLanguage) async {
    try {
      if (message.content.isEmpty) return;

      final translationResult = await _translationService.translateText(
        text: message.content,
        targetLanguage: targetLanguage,
        sourceLanguage: message.originalLanguage,
      );

      if (translationResult != null) {
        final updatedMessage = message.copyWith(
          translatedLanguage: targetLanguage,
          translatedContent: translationResult.translatedText,
          isTranslated: true,
        );

        await _messagesBox?.put(message.id, updatedMessage);
        onMessageReceived?.call(updatedMessage);
      }
    } catch (e) {
      print('❌ Error translating message: $e');
      onError?.call('Translation failed: $e');
    }
  }

  Future<void> speakMessage(ChatMessage message) async {
    try {
      final textToSpeak = message.isTranslated && message.translatedContent != null
          ? message.translatedContent!
          : message.content;

      final language = message.isTranslated && message.translatedLanguage != null
          ? message.translatedLanguage!
          : message.originalLanguage ?? _primaryLanguage;

      await _ttsService.speak(
        text: textToSpeak,
        language: language,
      );
    } catch (e) {
      print('❌ Error speaking message: $e');
      onError?.call('Text-to-speech failed: $e');
    }
  }

  Future<void> _addMessage(ChatMessage message) async {
    try {
      // Save message to Hive
      await _messagesBox?.put(message.id, message);

      // Update session
      if (_currentSession != null) {
        final updatedSession = _currentSession!.copyWith(
          lastActivity: DateTime.now(),
          messageIds: [..._currentSession!.messageIds, message.id],
        );

        await _sessionsBox?.put(_currentSession!.id, updatedSession);
        _currentSession = updatedSession;
      }

      // Notify listeners
      onMessageReceived?.call(message);

      print('✅ Message added: ${message.content.substring(0, message.content.length > 30 ? 30 : message.content.length)}...');
    } catch (e) {
      print('❌ Error adding message: $e');
    }
  }

  Future<List<ChatMessage>> getSessionMessages(String sessionId) async {
    try {
      final session = _sessionsBox?.get(sessionId);
      if (session == null) return [];

      final messages = <ChatMessage>[];
      for (final messageId in session.messageIds) {
        final message = _messagesBox?.get(messageId);
        if (message != null) {
          messages.add(message);
        }
      }

      return messages;
    } catch (e) {
      print('❌ Error getting session messages: $e');
      return [];
    }
  }

  Future<void> setPrimaryLanguage(String languageCode) async {
    try {
      _primaryLanguage = languageCode;

      if (_currentSession != null) {
        final updatedSession = _currentSession!.copyWith(
          primaryLanguage: languageCode,
        );

        await _sessionsBox?.put(_currentSession!.id, updatedSession);
        _currentSession = updatedSession;
      }

      print('✅ Primary language set to: $languageCode');
    } catch (e) {
      print('❌ Error setting primary language: $e');
    }
  }

  Future<void> setSecondaryLanguage(String? languageCode) async {
    try {
      _secondaryLanguage = languageCode;

      if (_currentSession != null) {
        final updatedSession = _currentSession!.copyWith(
          secondaryLanguage: languageCode,
          settings: {
            ..._currentSession!.settings ?? {},
            'autoTranslate': languageCode != null,
          },
        );

        await _sessionsBox?.put(_currentSession!.id, updatedSession);
        _currentSession = updatedSession;
      }

      print('✅ Secondary language set to: ${languageCode ?? 'none'}');
    } catch (e) {
      print('❌ Error setting secondary language: $e');
    }
  }

  void setCallbacks({
    Function(ChatMessage)? onMessageReceived,
    Function(String)? onError,
    Function(bool)? onListeningStateChanged,
  }) {
    this.onMessageReceived = onMessageReceived;
    this.onError = onError;
    this.onListeningStateChanged = onListeningStateChanged;
  }

  bool get isListening => _speechService.isListening;
  bool get isSpeaking => _ttsService.isPlaying;

  Future<void> stopAllAudio() async {
    await _speechService.stopListening();
    await _ttsService.stop();
  }

  void dispose() {
    stopAllAudio();
    _speechService.dispose();
    _ttsService.dispose();
  }
}