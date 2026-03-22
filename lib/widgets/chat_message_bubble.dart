import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/chat_message.dart';
import '../utils/theme.dart';

class ChatMessageBubble extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback? onTranslate;
  final VoidCallback? onSpeak;
  final bool showTranslateButton;

  const ChatMessageBubble({
    Key? key,
    required this.message,
    this.onTranslate,
    this.onSpeak,
    this.showTranslateButton = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isUser = message.sender == MessageSender.user;
    final isSystem = message.sender == MessageSender.system;

    if (isSystem) {
      return _buildSystemMessage(context);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) _buildAvatar(context),
          if (!isUser) const SizedBox(width: 8),
          Flexible(
            child: _buildMessageBubble(context, isUser),
          ),
          if (isUser) const SizedBox(width: 8),
          if (isUser) _buildAvatar(context),
        ],
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    final isUser = message.sender == MessageSender.user;
    
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: isUser ? AppTheme.primaryColor : Colors.grey[300],
        shape: BoxShape.circle,
      ),
      child: Icon(
        isUser ? Icons.person : Icons.support_agent,
        color: isUser ? Colors.white : Colors.grey[600],
        size: 18,
      ),
    );
  }

  Widget _buildSystemMessage(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            message.content,
            style: TextStyle(
              color: Colors.grey[700],
              fontSize: 13,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(BuildContext context, bool isUser) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.75,
      ),
      decoration: BoxDecoration(
        color: isUser ? AppTheme.primaryColor : Colors.grey[100],
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: isUser ? const Radius.circular(16) : const Radius.circular(4),
          bottomRight: isUser ? const Radius.circular(4) : const Radius.circular(16),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMessageContent(context, isUser),
          if (message.isTranslated) _buildTranslatedContent(context, isUser),
          _buildMessageFooter(context, isUser),
        ],
      ),
    );
  }

  Widget _buildMessageContent(BuildContext context, bool isUser) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (message.type == MessageType.voice) _buildVoiceIndicator(isUser),
          Text(
            message.content,
            style: TextStyle(
              color: isUser ? Colors.white : Colors.black87,
              fontSize: 16,
              height: 1.4,
            ),
          ),
          if (message.originalLanguage != null) _buildLanguageTag(isUser),
        ],
      ),
    );
  }

  Widget _buildVoiceIndicator(bool isUser) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.mic,
            size: 16,
            color: isUser ? Colors.white70 : Colors.grey[600],
          ),
          const SizedBox(width: 4),
          Text(
            'Voice message',
            style: TextStyle(
              color: isUser ? Colors.white70 : Colors.grey[600],
              fontSize: 12,
              fontStyle: FontStyle.italic,
            ),
          ),
          if (message.audioDuration != null) ...[
            const SizedBox(width: 8),
            Text(
              '${message.audioDuration!.toInt()}s',
              style: TextStyle(
                color: isUser ? Colors.white70 : Colors.grey[600],
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLanguageTag(bool isUser) {
    if (message.originalLanguage == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: (isUser ? Colors.white : AppTheme.primaryColor).withOpacity(0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          message.originalLanguage!.toUpperCase(),
          style: TextStyle(
            color: isUser ? Colors.white70 : AppTheme.primaryColor,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildTranslatedContent(BuildContext context, bool isUser) {
    if (!message.isTranslated || message.translatedContent == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: (isUser ? Colors.white : AppTheme.primaryColor).withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: (isUser ? Colors.white : AppTheme.primaryColor).withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.translate,
                size: 14,
                color: isUser ? Colors.white70 : AppTheme.primaryColor,
              ),
              const SizedBox(width: 4),
              Text(
                'Translation',
                style: TextStyle(
                  color: isUser ? Colors.white70 : AppTheme.primaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (message.translatedLanguage != null) ...[
                const SizedBox(width: 4),
                Text(
                  '(${message.translatedLanguage!.toUpperCase()})',
                  style: TextStyle(
                    color: isUser ? Colors.white70 : AppTheme.primaryColor,
                    fontSize: 10,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            message.translatedContent!,
            style: TextStyle(
              color: isUser ? Colors.white : Colors.black87,
              fontSize: 15,
              height: 1.3,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageFooter(BuildContext context, bool isUser) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            DateFormat('HH:mm').format(message.timestamp),
            style: TextStyle(
              color: isUser ? Colors.white70 : Colors.grey[600],
              fontSize: 12,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onSpeak != null)
                InkWell(
                  onTap: onSpeak,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.volume_up,
                      size: 16,
                      color: isUser ? Colors.white70 : Colors.grey[600],
                    ),
                  ),
                ),
              if (showTranslateButton && onTranslate != null) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: onTranslate,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      message.isTranslated ? Icons.translate : Icons.translate_outlined,
                      size: 16,
                      color: isUser ? Colors.white70 : Colors.grey[600],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}