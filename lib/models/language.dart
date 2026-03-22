class SupportedLanguage {
  final String code;
  final String name;
  final String nativeName;
  final String flag;
  final bool isTTSSupported;
  final bool isSTTSupported;

  const SupportedLanguage({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.flag,
    this.isTTSSupported = true,
    this.isSTTSupported = true,
  });

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'name': name,
      'nativeName': nativeName,
      'flag': flag,
      'isTTSSupported': isTTSSupported,
      'isSTTSupported': isSTTSupported,
    };
  }

  factory SupportedLanguage.fromJson(Map<String, dynamic> json) {
    return SupportedLanguage(
      code: json['code'],
      name: json['name'],
      nativeName: json['nativeName'],
      flag: json['flag'],
      isTTSSupported: json['isTTSSupported'] ?? true,
      isSTTSupported: json['isSTTSupported'] ?? true,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SupportedLanguage &&
          runtimeType == other.runtimeType &&
          code == other.code;

  @override
  int get hashCode => code.hashCode;
}

class ChatbotLanguages {
  static const List<SupportedLanguage> supported = [
    // Indian Languages
    SupportedLanguage(
      code: 'hi',
      name: 'Hindi',
      nativeName: 'हिन्दी',
      flag: '🇮🇳',
    ),
    SupportedLanguage(
      code: 'en',
      name: 'English',
      nativeName: 'English',
      flag: '🇺🇸',
    ),
    SupportedLanguage(
      code: 'te',
      name: 'Telugu',
      nativeName: 'తెలుగు',
      flag: '🇮🇳',
    ),
    SupportedLanguage(
      code: 'ta',
      name: 'Tamil',
      nativeName: 'தமிழ்',
      flag: '🇮🇳',
    ),
    SupportedLanguage(
      code: 'bn',
      name: 'Bengali',
      nativeName: 'বাংলা',
      flag: '🇮🇳',
    ),
    SupportedLanguage(
      code: 'gu',
      name: 'Gujarati',
      nativeName: 'ગુજરાતી',
      flag: '🇮🇳',
    ),
    SupportedLanguage(
      code: 'kn',
      name: 'Kannada',
      nativeName: 'ಕನ್ನಡ',
      flag: '🇮🇳',
    ),
    SupportedLanguage(
      code: 'ml',
      name: 'Malayalam',
      nativeName: 'മലയാളം',
      flag: '🇮🇳',
    ),
    SupportedLanguage(
      code: 'mr',
      name: 'Marathi',
      nativeName: 'मराठी',
      flag: '🇮🇳',
    ),
    SupportedLanguage(
      code: 'pa',
      name: 'Punjabi',
      nativeName: 'ਪੰਜਾਬੀ',
      flag: '🇮🇳',
    ),
    SupportedLanguage(
      code: 'or',
      name: 'Odia',
      nativeName: 'ଓଡ଼ିଆ',
      flag: '🇮🇳',
    ),
    SupportedLanguage(
      code: 'as',
      name: 'Assamese',
      nativeName: 'অসমীয়া',
      flag: '🇮🇳',
    ),
    SupportedLanguage(
      code: 'ur',
      name: 'Urdu',
      nativeName: 'اردو',
      flag: '🇮🇳',
    ),
    
    // Major International Languages
    SupportedLanguage(
      code: 'es',
      name: 'Spanish',
      nativeName: 'Español',
      flag: '🇪🇸',
    ),
    SupportedLanguage(
      code: 'fr',
      name: 'French',
      nativeName: 'Français',
      flag: '🇫🇷',
    ),
    SupportedLanguage(
      code: 'de',
      name: 'German',
      nativeName: 'Deutsch',
      flag: '🇩🇪',
    ),
    SupportedLanguage(
      code: 'it',
      name: 'Italian',
      nativeName: 'Italiano',
      flag: '🇮🇹',
    ),
    SupportedLanguage(
      code: 'pt',
      name: 'Portuguese',
      nativeName: 'Português',
      flag: '🇵🇹',
    ),
    SupportedLanguage(
      code: 'ru',
      name: 'Russian',
      nativeName: 'Русский',
      flag: '🇷🇺',
    ),
    SupportedLanguage(
      code: 'zh',
      name: 'Chinese',
      nativeName: '中文',
      flag: '🇨🇳',
    ),
    SupportedLanguage(
      code: 'ja',
      name: 'Japanese',
      nativeName: '日本語',
      flag: '🇯🇵',
    ),
    SupportedLanguage(
      code: 'ko',
      name: 'Korean',
      nativeName: '한국어',
      flag: '🇰🇷',
    ),
    SupportedLanguage(
      code: 'ar',
      name: 'Arabic',
      nativeName: 'العربية',
      flag: '🇸🇦',
    ),
    SupportedLanguage(
      code: 'tr',
      name: 'Turkish',
      nativeName: 'Türkçe',
      flag: '🇹🇷',
    ),
    SupportedLanguage(
      code: 'nl',
      name: 'Dutch',
      nativeName: 'Nederlands',
      flag: '🇳🇱',
    ),
    SupportedLanguage(
      code: 'sv',
      name: 'Swedish',
      nativeName: 'Svenska',
      flag: '🇸🇪',
    ),
    SupportedLanguage(
      code: 'no',
      name: 'Norwegian',
      nativeName: 'Norsk',
      flag: '🇳🇴',
    ),
    SupportedLanguage(
      code: 'da',
      name: 'Danish',
      nativeName: 'Dansk',
      flag: '🇩🇰',
    ),
    SupportedLanguage(
      code: 'fi',
      name: 'Finnish',
      nativeName: 'Suomi',
      flag: '🇫🇮',
    ),
    SupportedLanguage(
      code: 'pl',
      name: 'Polish',
      nativeName: 'Polski',
      flag: '🇵🇱',
    ),
    SupportedLanguage(
      code: 'cs',
      name: 'Czech',
      nativeName: 'Čeština',
      flag: '🇨🇿',
    ),
    SupportedLanguage(
      code: 'sk',
      name: 'Slovak',
      nativeName: 'Slovenčina',
      flag: '🇸🇰',
    ),
    SupportedLanguage(
      code: 'hu',
      name: 'Hungarian',
      nativeName: 'Magyar',
      flag: '🇭🇺',
    ),
    SupportedLanguage(
      code: 'ro',
      name: 'Romanian',
      nativeName: 'Română',
      flag: '🇷🇴',
    ),
    SupportedLanguage(
      code: 'bg',
      name: 'Bulgarian',
      nativeName: 'Български',
      flag: '🇧🇬',
    ),
    SupportedLanguage(
      code: 'hr',
      name: 'Croatian',
      nativeName: 'Hrvatski',
      flag: '🇭🇷',
    ),
    SupportedLanguage(
      code: 'sr',
      name: 'Serbian',
      nativeName: 'Српски',
      flag: '🇷🇸',
    ),
    SupportedLanguage(
      code: 'sl',
      name: 'Slovenian',
      nativeName: 'Slovenščina',
      flag: '🇸🇮',
    ),
    SupportedLanguage(
      code: 'et',
      name: 'Estonian',
      nativeName: 'Eesti',
      flag: '🇪🇪',
    ),
    SupportedLanguage(
      code: 'lv',
      name: 'Latvian',
      nativeName: 'Latviešu',
      flag: '🇱🇻',
    ),
    SupportedLanguage(
      code: 'lt',
      name: 'Lithuanian',
      nativeName: 'Lietuvių',
      flag: '🇱🇹',
    ),
  ];

  static SupportedLanguage? getByCode(String code) {
    try {
      return supported.firstWhere((lang) => lang.code == code);
    } catch (e) {
      return null;
    }
  }

  static List<SupportedLanguage> get indianLanguages {
    return supported.where((lang) => lang.flag == '🇮🇳').toList();
  }

  static List<SupportedLanguage> get internationalLanguages {
    return supported.where((lang) => lang.flag != '🇮🇳').toList();
  }

  static SupportedLanguage get defaultLanguage {
    return getByCode('en') ?? supported.first;
  }

  static List<SupportedLanguage> searchLanguages(String query) {
    final lowerQuery = query.toLowerCase();
    return supported.where((lang) {
      return lang.name.toLowerCase().contains(lowerQuery) ||
             lang.nativeName.toLowerCase().contains(lowerQuery) ||
             lang.code.toLowerCase().contains(lowerQuery);
    }).toList();
  }
}