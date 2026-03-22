import 'package:hive/hive.dart';

part 'chat_message.g.dart';

@HiveType(typeId: 4)
enum MessageType {
  @HiveField(0)
  text,
  @HiveField(1)
  voice,
  @HiveField(2)
  translation,
  @HiveField(3)
  system
}

@HiveType(typeId: 5)
enum MessageSender {
  @HiveField(0)
  user,
  @HiveField(1)
  bot,
  @HiveField(2)
  system
}

@HiveType(typeId: 6)
class ChatMessage extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String content;

  @HiveField(2)
  final MessageType type;

  @HiveField(3)
  final MessageSender sender;

  @HiveField(4)
  final DateTime timestamp;

  @HiveField(5)
  final String? originalLanguage;

  @HiveField(6)
  final String? translatedLanguage;

  @HiveField(7)
  final String? translatedContent;

  @HiveField(8)
  final String? audioPath;

  @HiveField(9)
  final double? audioDuration;

  @HiveField(10)
  final bool isTranslated;

  @HiveField(11)
  final Map<String, dynamic>? metadata;

  ChatMessage({
    required this.id,
    required this.content,
    required this.type,
    required this.sender,
    required this.timestamp,
    this.originalLanguage,
    this.translatedLanguage,
    this.translatedContent,
    this.audioPath,
    this.audioDuration,
    this.isTranslated = false,
    this.metadata,
  });

  factory ChatMessage.text({
    required String id,
    required String content,
    required MessageSender sender,
    String? language,
    Map<String, dynamic>? metadata,
  }) {
    return ChatMessage(
      id: id,
      content: content,
      type: MessageType.text,
      sender: sender,
      timestamp: DateTime.now(),
      originalLanguage: language,
      metadata: metadata,
    );
  }

  factory ChatMessage.voice({
    required String id,
    required String content,
    required MessageSender sender,
    required String audioPath,
    required double audioDuration,
    String? language,
    Map<String, dynamic>? metadata,
  }) {
    return ChatMessage(
      id: id,
      content: content,
      type: MessageType.voice,
      sender: sender,
      timestamp: DateTime.now(),
      originalLanguage: language,
      audioPath: audioPath,
      audioDuration: audioDuration,
      metadata: metadata,
    );
  }

  factory ChatMessage.system({
    required String id,
    required String content,
    Map<String, dynamic>? metadata,
  }) {
    return ChatMessage(
      id: id,
      content: content,
      type: MessageType.system,
      sender: MessageSender.system,
      timestamp: DateTime.now(),
      metadata: metadata,
    );
  }

  ChatMessage copyWith({
    String? translatedLanguage,
    String? translatedContent,
    bool? isTranslated,
    Map<String, dynamic>? metadata,
  }) {
    return ChatMessage(
      id: id,
      content: content,
      type: type,
      sender: sender,
      timestamp: timestamp,
      originalLanguage: originalLanguage,
      translatedLanguage: translatedLanguage ?? this.translatedLanguage,
      translatedContent: translatedContent ?? this.translatedContent,
      audioPath: audioPath,
      audioDuration: audioDuration,
      isTranslated: isTranslated ?? this.isTranslated,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'content': content,
      'type': type.name,
      'sender': sender.name,
      'timestamp': timestamp.toIso8601String(),
      'originalLanguage': originalLanguage,
      'translatedLanguage': translatedLanguage,
      'translatedContent': translatedContent,
      'audioPath': audioPath,
      'audioDuration': audioDuration,
      'isTranslated': isTranslated,
      'metadata': metadata,
    };
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'],
      content: json['content'],
      type: MessageType.values.firstWhere((e) => e.name == json['type']),
      sender: MessageSender.values.firstWhere((e) => e.name == json['sender']),
      timestamp: DateTime.parse(json['timestamp']),
      originalLanguage: json['originalLanguage'],
      translatedLanguage: json['translatedLanguage'],
      translatedContent: json['translatedContent'],
      audioPath: json['audioPath'],
      audioDuration: json['audioDuration']?.toDouble(),
      isTranslated: json['isTranslated'] ?? false,
      metadata: json['metadata'],
    );
  }
}

@HiveType(typeId: 7)
class ChatSession extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final DateTime createdAt;

  @HiveField(3)
  final DateTime lastActivity;

  @HiveField(4)
  final String primaryLanguage;

  @HiveField(5)
  final String? secondaryLanguage;

  @HiveField(6)
  final List<String> messageIds;

  @HiveField(7)
  final Map<String, dynamic>? settings;

  ChatSession({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.lastActivity,
    required this.primaryLanguage,
    this.secondaryLanguage,
    required this.messageIds,
    this.settings,
  });

  ChatSession copyWith({
    String? title,
    DateTime? lastActivity,
    String? primaryLanguage,
    String? secondaryLanguage,
    List<String>? messageIds,
    Map<String, dynamic>? settings,
  }) {
    return ChatSession(
      id: id,
      title: title ?? this.title,
      createdAt: createdAt,
      lastActivity: lastActivity ?? this.lastActivity,
      primaryLanguage: primaryLanguage ?? this.primaryLanguage,
      secondaryLanguage: secondaryLanguage ?? this.secondaryLanguage,
      messageIds: messageIds ?? this.messageIds,
      settings: settings ?? this.settings,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'createdAt': createdAt.toIso8601String(),
      'lastActivity': lastActivity.toIso8601String(),
      'primaryLanguage': primaryLanguage,
      'secondaryLanguage': secondaryLanguage,
      'messageIds': messageIds,
      'settings': settings,
    };
  }

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    return ChatSession(
      id: json['id'],
      title: json['title'],
      createdAt: DateTime.parse(json['createdAt']),
      lastActivity: DateTime.parse(json['lastActivity']),
      primaryLanguage: json['primaryLanguage'],
      secondaryLanguage: json['secondaryLanguage'],
      messageIds: List<String>.from(json['messageIds']),
      settings: json['settings'],
    );
  }
}