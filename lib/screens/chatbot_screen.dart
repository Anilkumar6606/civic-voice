import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/chat_message.dart';
import '../models/language.dart';
import '../services/chatbot_service.dart';
import '../services/text_to_speech_service.dart';
import '../widgets/chat_message_bubble.dart';
import '../widgets/language_selector.dart';
import '../utils/theme.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({Key? key}) : super(key: key);

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen>
    with TickerProviderStateMixin {
  final ChatbotService _chatbotService = ChatbotService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<ChatMessage> _messages = [];
  bool _isLoading = true;
  bool _isListening = false;
  bool _isSending = false;
  SupportedLanguage _primaryLanguage = ChatbotLanguages.defaultLanguage;
  SupportedLanguage? _secondaryLanguage;

  late AnimationController _voiceAnimationController;
  late AnimationController _typingAnimationController;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeChatbot();
  }

  void _initializeAnimations() {
    _voiceAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _typingAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
  }

  Future<void> _initializeChatbot() async {
    try {
      final initialized = await _chatbotService.initialize();
      if (!initialized) {
        _showError('Failed to initialize chatbot');
        return;
      }

      // Set up callbacks
      _chatbotService.setCallbacks(
        onMessageReceived: _onMessageReceived,
        onError: _showError,
        onListeningStateChanged: _onListeningStateChanged,
      );

      // Create or load session
      await _chatbotService.createNewSession(
        primaryLanguage: _primaryLanguage.code,
      );

      // Load messages
      await _loadMessages();

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Error initializing chatbot: $e');
    }
  }

  Future<void> _loadMessages() async {
    try {
      final session = _chatbotService.currentSession;
      if (session != null) {
        final messages = await _chatbotService.getSessionMessages(session.id);
        setState(() {
          _messages = messages;
        });
        _scrollToBottom();
      }
    } catch (e) {
      print('Error loading messages: $e');
    }
  }

  void _onMessageReceived(ChatMessage message) {
    setState(() {
      final existingIndex = _messages.indexWhere((m) => m.id == message.id);
      if (existingIndex >= 0) {
        _messages[existingIndex] = message;
      } else {
        _messages.add(message);
      }
    });
    _scrollToBottom();
  }

  void _onListeningStateChanged(bool isListening) {
    setState(() {
      _isListening = isListening;
    });

    if (isListening) {
      _voiceAnimationController.repeat();
    } else {
      _voiceAnimationController.stop();
    }
  }

  void _showError(String error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() {
      _isSending = true;
    });

    _messageController.clear();
    _typingAnimationController.forward();

    try {
      await _chatbotService.sendTextMessage(text);
    } catch (e) {
      _showError('Failed to send message: $e');
    } finally {
      setState(() {
        _isSending = false;
      });
      _typingAnimationController.reverse();
    }
  }

  Future<void> _toggleVoiceInput() async {
    try {
      if (_isListening) {
        await _chatbotService.stopVoiceInput();
      } else {
        // Request permission and start listening
        HapticFeedback.lightImpact();
        await _chatbotService.startVoiceInput();
      }
    } catch (e) {
      _showError('Voice input error: $e');
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _showLanguageSettings() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => LanguageSelector(
        primaryLanguage: _primaryLanguage,
        secondaryLanguage: _secondaryLanguage,
        onLanguagesChanged: _onLanguagesChanged,
      ),
    );
  }

  void _onLanguagesChanged(
    SupportedLanguage primary,
    SupportedLanguage? secondary,
  ) {
    setState(() {
      _primaryLanguage = primary;
      _secondaryLanguage = secondary;
    });

    _chatbotService.setPrimaryLanguage(primary.code);
    _chatbotService.setSecondaryLanguage(secondary?.code);
  }

  Future<void> _translateMessage(ChatMessage message) async {
    if (_secondaryLanguage == null) {
      _showError('Please select a secondary language in settings');
      return;
    }

    try {
      await _chatbotService.translateMessage(message, _secondaryLanguage!.code);
    } catch (e) {
      _showError('Translation failed: $e');
    }
  }

  Future<void> _speakMessage(ChatMessage message) async {
    try {
      await _chatbotService.speakMessage(message);
    } catch (e) {
      _showError('Text-to-speech failed: $e');
    }
  }

  @override
  void dispose() {
    _voiceAnimationController.dispose();
    _typingAnimationController.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    _chatbotService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: _buildAppBar(),
      body: _isLoading ? _buildLoadingView() : _buildChatView(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Civic Assistant',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            '${_primaryLanguage.flag} ${_primaryLanguage.nativeName}${_secondaryLanguage != null ? ' • ${_secondaryLanguage!.flag} ${_secondaryLanguage!.nativeName}' : ''}',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.normal,
            ),
          ),
        ],
      ),
      backgroundColor: Colors.white,
      elevation: 0,
      iconTheme: const IconThemeData(color: AppTheme.primaryColor),
      actions: [
        IconButton(
          icon: const Icon(Icons.translate),
          onPressed: _showLanguageSettings,
          tooltip: 'Language Settings',
        ),
        IconButton(
          icon: const Icon(Icons.tune),
          onPressed: _showVoiceSettings,
          tooltip: 'Voice Settings',
        ),
        IconButton(
          icon: const Icon(Icons.volume_up),
          onPressed: _chatbotService.isSpeaking
              ? () => _chatbotService.stopAllAudio()
              : null,
          tooltip: 'Stop Speaking',
        ),
        PopupMenuButton<String>(
          onSelected: (value) {
            switch (value) {
              case 'new_session':
                _startNewSession();
                break;
              case 'clear':
                _clearCurrentSession();
                break;
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'new_session',
              child: ListTile(
                leading: Icon(Icons.add),
                title: Text('New Session'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const PopupMenuItem(
              value: 'clear',
              child: ListTile(
                leading: Icon(Icons.clear_all),
                title: Text('Clear Chat'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLoadingView() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppTheme.primaryColor),
          SizedBox(height: 16),
          Text(
            'Initializing Civic Assistant...',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildChatView() {
    return Column(
      children: [
        Expanded(
          child: _messages.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final message = _messages[index];
                    return ChatMessageBubble(
                      message: message,
                      onTranslate: () => _translateMessage(message),
                      onSpeak: () => _speakMessage(message),
                      showTranslateButton: _secondaryLanguage != null,
                    );
                  },
                ),
        ),
        _buildInputArea(),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.chat_bubble_outline,
              size: 64,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Welcome to Civic Assistant!',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'I can help you with civic issues, translations,\nand voice interactions in multiple languages.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 32),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildSuggestionChip('Report an issue'),
              _buildSuggestionChip('Check report status'),
              _buildSuggestionChip('Translate to Hindi'),
              _buildSuggestionChip('Help'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionChip(String text) {
    return ActionChip(
      label: Text(text),
      onPressed: () {
        _messageController.text = text;
        _sendMessage();
      },
      backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
      labelStyle: const TextStyle(color: AppTheme.primaryColor),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _messageController,
                  decoration: InputDecoration(
                    hintText: 'Type your message...',
                    hintStyle: TextStyle(color: Colors.grey[600]),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            AnimatedBuilder(
              animation: _voiceAnimationController,
              builder: (context, child) {
                return Container(
                  decoration: BoxDecoration(
                    color: _isListening
                        ? Colors.red.withOpacity(0.8)
                        : AppTheme.primaryColor,
                    shape: BoxShape.circle,
                    boxShadow: _isListening
                        ? [
                            BoxShadow(
                              color: Colors.red.withOpacity(0.3),
                              blurRadius: 10 + _voiceAnimationController.value * 5,
                              spreadRadius: _voiceAnimationController.value * 3,
                            ),
                          ]
                        : [],
                  ),
                  child: IconButton(
                    icon: Icon(
                      _isListening ? Icons.mic : Icons.mic_none,
                      color: Colors.white,
                    ),
                    onPressed: _toggleVoiceInput,
                  ),
                );
              },
            ),
            const SizedBox(width: 8),
            AnimatedBuilder(
              animation: _typingAnimationController,
              builder: (context, child) {
                return Container(
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    shape: BoxShape.circle,
                    boxShadow: _isSending
                        ? [
                            BoxShadow(
                              color: AppTheme.primaryColor.withOpacity(0.3),
                              blurRadius: 10 + _typingAnimationController.value * 5,
                              spreadRadius: _typingAnimationController.value * 2,
                            ),
                          ]
                        : [],
                  ),
                  child: IconButton(
                    icon: _isSending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.send, color: Colors.white),
                    onPressed: _isSending ? null : _sendMessage,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startNewSession() async {
    try {
      await _chatbotService.createNewSession(
        primaryLanguage: _primaryLanguage.code,
        secondaryLanguage: _secondaryLanguage?.code,
      );
      await _loadMessages();
    } catch (e) {
      _showError('Failed to create new session: $e');
    }
  }

  Future<void> _clearCurrentSession() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Chat'),
        content: const Text('Are you sure you want to clear this conversation?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final session = _chatbotService.currentSession;
              if (session != null) {
                await _chatbotService.deleteSession(session.id);
                await _startNewSession();
              }
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showVoiceSettings() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                '🎵 Voice Settings',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
            Expanded(
              child: VoiceSettingsPanel(
                chatbotService: _chatbotService,
                onSettingsChanged: () {
                  // Refresh settings or provide feedback
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class VoiceSettingsPanel extends StatefulWidget {
  final ChatbotService chatbotService;
  final VoidCallback onSettingsChanged;

  const VoiceSettingsPanel({
    Key? key,
    required this.chatbotService,
    required this.onSettingsChanged,
  }) : super(key: key);

  @override
  State<VoiceSettingsPanel> createState() => _VoiceSettingsPanelState();
}

class _VoiceSettingsPanelState extends State<VoiceSettingsPanel> {
  double _speechRate = 0.6;
  double _volume = 0.9;
  double _pitch = 1.1;
  String _selectedGender = 'female';

  @override
  void initState() {
    super.initState();
    _loadCurrentSettings();
  }

  void _loadCurrentSettings() {
    final ttsService = widget.chatbotService.textToSpeechService;
    setState(() {
      _speechRate = ttsService.speechRate;
      _volume = ttsService.volume;
      _pitch = ttsService.pitch;
      _selectedGender = ttsService.preferredGender.name;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildVoiceGenderSelector(),
            const SizedBox(height: 16),
            _buildSliderSetting(
              '⚡ Speech Rate',
              _speechRate.toStringAsFixed(1),
              _speechRate,
              (value) {
                setState(() => _speechRate = value);
                widget.chatbotService.textToSpeechService.setSpeechRate(value);
              },
            ),
            const SizedBox(height: 16),
            _buildSliderSetting(
              '🔊 Volume',
              _volume.toStringAsFixed(1),
              _volume,
              (value) {
                setState(() => _volume = value);
                widget.chatbotService.textToSpeechService.setVolume(value);
              },
            ),
            const SizedBox(height: 16),
            _buildSliderSetting(
              '🎵 Pitch',
              _pitch.toStringAsFixed(1),
              _pitch,
              (value) {
                setState(() => _pitch = value);
                widget.chatbotService.textToSpeechService.setPitch(value);
              },
            ),
            const SizedBox(height: 24),
            _buildTestVoiceButton(),
            const SizedBox(height: 16),
            _buildResetButton(),
            const SizedBox(height: 16), // Extra padding at bottom
          ],
        ),
      ),
    );
  }

  Widget _buildVoiceGenderSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '👥 Voice Gender Preference',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildGenderOption('Female', 'female', '👩'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildGenderOption('Male', 'male', '👨'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildGenderOption('Neutral', 'neutral', '🤖'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGenderOption(String label, String value, String emoji) {
    final isSelected = _selectedGender == value;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedGender = value);
        widget.chatbotService.textToSpeechService.setPreferredGender(
          value == 'female' ? VoiceGender.female :
          value == 'male' ? VoiceGender.male : VoiceGender.neutral,
        );
        widget.onSettingsChanged();
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor.withOpacity(0.1) : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? AppTheme.primaryColor : Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSliderSetting(
    String title,
    String value,
    double? sliderValue,
    Function(double)? onChanged, {
    bool isGender = false,
  }) {
    if (isGender) {
      return const SizedBox.shrink(); // Gender is handled separately
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: AppTheme.primaryColor,
            inactiveTrackColor: AppTheme.primaryColor.withOpacity(0.3),
            thumbColor: AppTheme.primaryColor,
            overlayColor: AppTheme.primaryColor.withOpacity(0.2),
          ),
          child: Slider(
            value: sliderValue!,
            min: title.contains('Rate') ? 0.3 : title.contains('Volume') ? 0.5 : 0.8,
            max: title.contains('Rate') ? 1.0 : title.contains('Volume') ? 1.0 : 1.5,
            divisions: 20,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildTestVoiceButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () async {
          await widget.chatbotService.textToSpeechService.speak(
            text: "This is how your enhanced voice sounds! Beautiful and natural speech.",
            useEnhancedVoice: true,
          );
        },
        icon: const Icon(Icons.play_arrow),
        label: const Text('🎤 Test Voice'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildResetButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () {
          setState(() {
            _speechRate = 0.6;
            _volume = 0.9;
            _pitch = 1.1;
            _selectedGender = 'female';
          });
          
          final ttsService = widget.chatbotService.textToSpeechService;
          ttsService.setSpeechRate(_speechRate);
          ttsService.setVolume(_volume);
          ttsService.setPitch(_pitch);
          ttsService.setPreferredGender(VoiceGender.female);
          
          widget.onSettingsChanged();
        },
        icon: const Icon(Icons.refresh),
        label: const Text('Reset to Defaults'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.primaryColor,
          side: const BorderSide(color: AppTheme.primaryColor),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}