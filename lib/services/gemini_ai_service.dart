import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb;
import '../utils/env_config.dart';

class GeminiAIService {
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent';

  String get _apiKey => EnvConfig.geminiApiKey;

  /// Analyzes an image and generates a civic report with title, description, category, and priority
  Future<AIAnalysisResult> analyzeImageForCivicReport(dynamic imageFile) async {
    print('🚀🚀🚀 STARTING AI ANALYSIS - ENTRY POINT 🚀🚀🚀');

    // Declare bytes variable with broader scope for fallback usage
    Uint8List? bytes;

    // Return fallback immediately if there are any issues
    try {
      print('🔍 Starting image analysis with Gemini AI...');

      // For web platform, return mock data for now
      if (kIsWeb) {
        print('🌐 Web platform detected - using mock AI analysis');
        return AIAnalysisResult(
          title: 'Describe the issue in your own words',
          description:
              'AI auto-analysis is unavailable on this platform right now. Please write complete details of what the user reported and what is visible in the image.',
          category: 'INFRASTRUCTURE',
          priority: 'MEDIUM',
          confidence: 0.85,
          suggestions: [
            'Check for safety hazards',
            'Contact local authorities',
            'Document the issue properly',
          ],
        );
      }

      print('🔍 Processing image file: ${imageFile.runtimeType}');

      try {
        // Handle different platforms
        if (kIsWeb) {
          // For web, imageFile should be Uint8List
          if (imageFile is Uint8List) {
            bytes = imageFile;
          } else {
            throw Exception('Invalid image format for web platform');
          }
        } else {
          // For mobile platforms, imageFile should be File
          print('🔍 Reading bytes from file...');
          bytes = await imageFile.readAsBytes();
          print('🔍 Successfully read ${bytes!.length} bytes');
        }
      } catch (e) {
        print('❌ Error reading image bytes: $e');
        throw Exception('Failed to read image file: $e');
      }

      final base64Image = base64Encode(bytes);
      print('🔍 Encoded image to base64, length: ${base64Image.length}');

      final prompt = '''
Analyze this image for civic issues and generate a detailed report. 

Based on what you see, provide:
1. TITLE: A clear, concise title describing the civic issue (max 80 characters)
2. DESCRIPTION: A detailed description of the problem, what needs to be fixed, and potential impact (max 500 characters)
3. CATEGORY: Choose the most appropriate category from: [INFRASTRUCTURE, WASTE_MANAGEMENT, TRAFFIC, UTILITIES, SAFETY, ENVIRONMENT, PUBLIC_FACILITIES, OTHER]
4. PRIORITY: Assess urgency as: [LOW, MEDIUM, HIGH, CRITICAL]

Consider factors like:
- Safety hazards (broken roads, exposed wires, etc.)
- Environmental issues (garbage, pollution, etc.)
- Infrastructure problems (potholes, broken lights, etc.)
- Public facility issues (damaged benches, broken signs, etc.)

Respond in JSON format:
{
  "title": "Brief descriptive title",
  "description": "Detailed description of the civic issue",
  "category": "APPROPRIATE_CATEGORY",
  "priority": "PRIORITY_LEVEL",
  "confidence": 0.85,
  "suggestions": ["suggestion1", "suggestion2"]
}

Be specific about what you observe and focus on actionable civic issues that local authorities can address.
''';

      final requestBody = {
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {
                'inline_data': {'mime_type': 'image/jpeg', 'data': base64Image},
              },
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.3,
          'topK': 32,
          'topP': 1,
          'maxOutputTokens': 1024,
        },
      };

      print('🔍 Sending request to Gemini API...');

      final response = await http.post(
        Uri.parse('$_baseUrl?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(requestBody),
      );

      print('🔍 Received response with status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final responseBody = response.body;
        print('🔍 Gemini API raw response: $responseBody');

        Map<String, dynamic> data;
        try {
          data = json.decode(responseBody);
        } catch (e) {
          print('❌ Failed to parse JSON response: $e');
          throw Exception('Invalid JSON response from Gemini API');
        }

        print('🔍 Parsed response data: $data');

        // Safely navigate the response structure
        dynamic candidates = data['candidates'];
        if (candidates == null || candidates is! List || candidates.isEmpty) {
          print('❌ No candidates in response or invalid structure');
          throw Exception('Invalid response: no candidates found');
        }

        dynamic firstCandidate = candidates[0];
        if (firstCandidate == null) {
          print('❌ First candidate is null');
          throw Exception('First candidate is null');
        }

        // Navigate to content first, then parts
        dynamic content = firstCandidate['content'];
        if (content == null) {
          print('❌ No content in candidate');
          throw Exception('Invalid response: no content found in candidate');
        }

        dynamic parts = content['parts'];
        if (parts == null || parts is! List || parts.isEmpty) {
          print('❌ No parts in content or invalid structure');
          throw Exception('Invalid response: no parts found in content');
        }

        dynamic firstPart = parts[0];
        if (firstPart == null) {
          print('❌ First part is null');
          throw Exception('First part is null');
        }

        dynamic textContent = firstPart['text'];
        if (textContent == null) {
          print('❌ No text content in part');
          throw Exception('No text content found in response');
        }

        final contentText = textContent.toString();
        print('🔍 AI response content: $contentText');

        // Parse the JSON response from Gemini
        final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(contentText);
        if (jsonMatch != null) {
          final jsonStr = jsonMatch.group(0)!;
          print('🔍 Extracted JSON: $jsonStr');

          try {
            final parsedData = json.decode(jsonStr);
            print('🔍 Successfully parsed AI response JSON');
            return AIAnalysisResult.fromJson(parsedData);
          } catch (e) {
            print('❌ Failed to parse extracted JSON: $e');
            throw Exception('Failed to parse AI response JSON: $e');
          }
        } else {
          print('❌ No JSON found in response content');
          throw Exception('No JSON found in AI response: $content');
        }
      } else {
        print('❌ Gemini API error: ${response.statusCode}');
        print('❌ Response body: ${response.body}');
        throw Exception(
          'Gemini API error: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e, stackTrace) {
      print('❌❌❌ GEMINI AI ANALYSIS FAILED ❌❌❌');
      print('Error: $e');
      print('Stack trace: $stackTrace');

      // Try OpenRouter as fallback
      try {
        print('🔄 Attempting OpenRouter fallback...');
        if (bytes == null) {
          throw Exception('Image bytes not available for fallback');
        }
        final base64Image = base64Encode(bytes);
        final openRouterResult = await _analyzeImageWithOpenRouter(base64Image);

        print('✅ OpenRouter fallback succeeded!');
        return openRouterResult;
      } catch (openRouterError) {
        print('❌ OpenRouter fallback also failed: $openRouterError');

        // Return mock data as final fallback
        print(
          '🤖 Both AI services failed, providing fallback data for manual editing',
        );
        return AIAnalysisResult(
          title: 'Civic Issue Detected',
          description:
              'AI analysis failed. Please manually describe the issue you observed in the image.',
          category: 'OTHER',
          priority: 'MEDIUM',
          confidence: 0.0,
          suggestions: [
            'Please review the image carefully',
            'Add a detailed description of the issue',
            'Select the appropriate category',
            'Set the correct priority level',
          ],
        );
      }
    }
  }

  /// Quick category detection for faster feedback
  Future<String> quickCategoryDetection(dynamic imageFile) async {
    print('⚡⚡⚡ STARTING QUICK CATEGORY DETECTION ⚡⚡⚡');

    // Declare bytes variable with broader scope for fallback usage
    Uint8List? bytes;

    try {
      // For web platform, return mock category
      if (kIsWeb) {
        print('🌐 Web platform detected - using mock category detection');
        return 'INFRASTRUCTURE';
      }

      // Handle different platforms
      if (kIsWeb) {
        // For web, imageFile should be Uint8List
        if (imageFile is Uint8List) {
          bytes = imageFile;
        } else {
          throw Exception('Invalid image format for web platform');
        }
      } else {
        // For mobile platforms, imageFile should be File
        bytes = await imageFile.readAsBytes();
      }

      final base64Image = base64Encode(bytes!);

      final prompt = '''
Quickly identify the main civic issue category in this image. 

Respond with ONLY ONE of these categories:
INFRASTRUCTURE, WASTE_MANAGEMENT, TRAFFIC, UTILITIES, SAFETY, ENVIRONMENT, PUBLIC_FACILITIES, OTHER

Look for:
- INFRASTRUCTURE: Roads, bridges, buildings, construction issues
- WASTE_MANAGEMENT: Garbage, overflowing bins, littering
- TRAFFIC: Traffic lights, signs, parking issues
- UTILITIES: Electricity, water, gas, telecommunications
- SAFETY: Hazards, broken equipment, unsafe conditions
- ENVIRONMENT: Pollution, environmental damage
- PUBLIC_FACILITIES: Parks, benches, public toilets, bus stops
- OTHER: If none of the above clearly apply

Respond with just the category name.
''';

      final requestBody = {
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {
                'inline_data': {'mime_type': 'image/jpeg', 'data': base64Image},
              },
            ],
          },
        ],
        'generationConfig': {'temperature': 0.1, 'maxOutputTokens': 50},
      };

      final response = await http.post(
        Uri.parse('$_baseUrl?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        final responseBody = response.body;
        print('🔍 Quick category API raw response: $responseBody');

        Map<String, dynamic> data;
        try {
          data = json.decode(responseBody);
        } catch (e) {
          print('❌ Failed to parse JSON response in quick category: $e');
          return 'OTHER';
        }

        print('🔍 Quick category parsed response data: $data');

        // Safely navigate the response structure
        dynamic candidates = data['candidates'];
        if (candidates == null || candidates is! List || candidates.isEmpty) {
          print(
            '❌ No candidates in quick category response or invalid structure',
          );
          return 'OTHER';
        }

        dynamic firstCandidate = candidates[0];
        if (firstCandidate == null) {
          print('❌ First candidate is null in quick category');
          return 'OTHER';
        }

        // Navigate to content first, then parts
        dynamic content = firstCandidate['content'];
        if (content == null) {
          print('❌ No content in candidate for quick category');
          return 'OTHER';
        }

        dynamic parts = content['parts'];
        if (parts == null || parts is! List || parts.isEmpty) {
          print(
            '❌ No parts in content for quick category or invalid structure',
          );
          return 'OTHER';
        }

        dynamic firstPart = parts[0];
        if (firstPart == null) {
          print('❌ First part is null in quick category');
          return 'OTHER';
        }

        dynamic textContent = firstPart['text'];
        if (textContent == null) {
          print('❌ No text content in part for quick category');
          return 'OTHER';
        }

        final categoryText = textContent.toString().trim().toUpperCase();
        print('🔍 Quick category AI response content: $categoryText');

        // Validate the category
        const validCategories = [
          'INFRASTRUCTURE',
          'WASTE_MANAGEMENT',
          'TRAFFIC',
          'UTILITIES',
          'SAFETY',
          'ENVIRONMENT',
          'PUBLIC_FACILITIES',
          'OTHER',
        ];

        if (validCategories.contains(categoryText)) {
          return categoryText;
        } else {
          return 'OTHER';
        }
      } else {
        print('Failed to get quick category, status: ${response.statusCode}');
        return 'OTHER';
      }
    } catch (e) {
      print('❌ Gemini quick category detection failed: $e');

      // Try OpenRouter as fallback
      try {
        print('🔄 Attempting OpenRouter quick category fallback...');
        if (bytes == null) {
          throw Exception('Image bytes not available for fallback');
        }
        final base64Image = base64Encode(bytes);
        final openRouterCategory = await _quickCategoryDetectionWithOpenRouter(
          base64Image,
        );

        print(
          '✅ OpenRouter quick category fallback succeeded: $openRouterCategory',
        );
        return openRouterCategory;
      } catch (openRouterError) {
        print(
          '❌ OpenRouter quick category fallback also failed: $openRouterError',
        );
        print('🤖 Both quick category services failed, returning OTHER');
        return 'OTHER';
      }
    }
  }

  // OpenRouter AI Service Methods (Fallback)

  /// Calls OpenRouter API for image analysis as a fallback when Gemini fails
  Future<AIAnalysisResult> _analyzeImageWithOpenRouter(
    String base64Image,
  ) async {
    print('🔄🔄🔄 STARTING OPENROUTER FALLBACK ANALYSIS 🔄🔄🔄');

    try {
      final apiKey = EnvConfig.openRouterApiKey;
      final baseUrl = EnvConfig.openRouterBaseUrl;
      final model = EnvConfig.openRouterModel;

      if (apiKey.isEmpty) {
        throw Exception('OpenRouter API key not configured');
      }

      print('🔄 Using OpenRouter model: $model');

      final prompt =
          '''Analyze this image for civic issues and generate a detailed report. 

Based on what you see, provide:
1. TITLE: A clear, concise title describing the civic issue (max 80 characters)
2. DESCRIPTION: A detailed description of the problem, what needs to be fixed, and potential impact (max 500 characters)
3. CATEGORY: Choose the most appropriate category from: [INFRASTRUCTURE, WASTE_MANAGEMENT, TRAFFIC, UTILITIES, SAFETY, ENVIRONMENT, PUBLIC_FACILITIES, OTHER]
4. PRIORITY: Assess urgency as: [LOW, MEDIUM, HIGH, CRITICAL]

Consider factors like:
- Safety hazards (broken roads, exposed wires, etc.)
- Environmental issues (garbage, pollution, etc.)
- Infrastructure problems (potholes, broken lights, etc.)
- Public facility issues (damaged benches, broken signs, etc.)

Respond ONLY in JSON format:
{
  "title": "Brief descriptive title",
  "description": "Detailed description of the civic issue",
  "category": "APPROPRIATE_CATEGORY",
  "priority": "PRIORITY_LEVEL",
  "confidence": 0.85,
  "suggestions": ["suggestion1", "suggestion2"]
}

Be specific about what you observe and focus on actionable civic issues that local authorities can address.''';

      final requestBody = {
        "model": model,
        "messages": [
          {
            "role": "user",
            "content": [
              {"type": "text", "text": prompt},
              {
                "type": "image_url",
                "image_url": {"url": "data:image/jpeg;base64,$base64Image"},
              },
            ],
          },
        ],
        "max_tokens": 1024,
        "temperature": 0.3,
      };

      print('🔄 Sending request to OpenRouter API...');

      final response = await http.post(
        Uri.parse('$baseUrl/chat/completions'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
          'HTTP-Referer': 'https://civic-voice.app',
          'X-Title': 'CivicVoice AI Analysis',
        },
        body: json.encode(requestBody),
      );

      print('🔄 OpenRouter response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final responseBody = response.body;
        print('🔄 OpenRouter raw response: $responseBody');

        Map<String, dynamic> data;
        try {
          data = json.decode(responseBody);
        } catch (e) {
          print('❌ Error parsing OpenRouter response JSON: $e');
          throw Exception('Failed to parse OpenRouter response: $e');
        }

        print('🔄 Parsed OpenRouter response data: $data');

        // Extract content from OpenRouter response format
        final choices = data['choices'] as List?;
        if (choices?.isNotEmpty != true) {
          print('❌ No choices in OpenRouter response');
          throw Exception('No choices in OpenRouter response');
        }

        final firstChoice = choices![0] as Map<String, dynamic>?;
        final message = firstChoice?['message'] as Map<String, dynamic>?;
        final content = message?['content'] as String?;

        if (content == null || content.isEmpty) {
          print('❌ No content in OpenRouter response');
          throw Exception('No content in OpenRouter response');
        }

        print('🔄 OpenRouter content: $content');

        // Parse the JSON response from OpenRouter
        Map<String, dynamic> aiResponse;
        try {
          // Try to extract JSON from the content
          String jsonContent = content.trim();

          // Remove code blocks if present
          if (jsonContent.startsWith('```json')) {
            jsonContent = jsonContent
                .replaceFirst('```json', '')
                .replaceFirst('```', '')
                .trim();
          } else if (jsonContent.startsWith('```')) {
            jsonContent = jsonContent
                .replaceFirst('```', '')
                .replaceFirst('```', '')
                .trim();
          }

          aiResponse = json.decode(jsonContent);
        } catch (e) {
          print('❌ Error parsing AI response JSON: $e');
          throw Exception('Failed to parse AI response: $e');
        }

        print('🔄 Parsed AI response: $aiResponse');

        // Create AIAnalysisResult from OpenRouter response
        return AIAnalysisResult.fromJson(aiResponse);
      } else {
        final errorBody = response.body;
        print(
          '❌ OpenRouter API error: Status ${response.statusCode}, Body: $errorBody',
        );
        throw Exception(
          'OpenRouter API error: ${response.statusCode} - $errorBody',
        );
      }
    } catch (e, stackTrace) {
      print('❌ Error in OpenRouter analysis: $e');
      print('❌ Stack trace: $stackTrace');
      throw Exception('OpenRouter analysis failed: $e');
    }
  }

  /// Quick category detection using OpenRouter as fallback
  Future<String> _quickCategoryDetectionWithOpenRouter(
    String base64Image,
  ) async {
    print('⚡⚡⚡ STARTING OPENROUTER QUICK CATEGORY DETECTION ⚡⚡⚡');

    try {
      final apiKey = EnvConfig.openRouterApiKey;
      final baseUrl = EnvConfig.openRouterBaseUrl;
      final model = EnvConfig.openRouterModel;

      if (apiKey.isEmpty) {
        throw Exception('OpenRouter API key not configured');
      }

      final prompt =
          '''Look at this image and identify the PRIMARY civic issue category. 

Choose ONE category from: INFRASTRUCTURE, WASTE_MANAGEMENT, TRAFFIC, UTILITIES, SAFETY, ENVIRONMENT, PUBLIC_FACILITIES, OTHER

Respond with ONLY the category name, nothing else.''';

      final requestBody = {
        "model": model,
        "messages": [
          {
            "role": "user",
            "content": [
              {"type": "text", "text": prompt},
              {
                "type": "image_url",
                "image_url": {"url": "data:image/jpeg;base64,$base64Image"},
              },
            ],
          },
        ],
        "max_tokens": 50,
        "temperature": 0.1,
      };

      final response = await http.post(
        Uri.parse('$baseUrl/chat/completions'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
          'HTTP-Referer': 'https://civic-voice.app',
          'X-Title': 'CivicVoice Quick Category',
        },
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final choices = data['choices'] as List?;
        if (choices?.isNotEmpty == true) {
          final content = choices![0]['message']['content'] as String?;
          return content?.trim().toUpperCase() ?? 'OTHER';
        } else {
          return 'OTHER';
        }
      } else {
        print(
          'Failed to get quick category from OpenRouter, status: ${response.statusCode}',
        );
        return 'OTHER';
      }
    } catch (e) {
      print('Error in OpenRouter quick category detection: $e');
      return 'OTHER';
    }
  }
}

class AIAnalysisResult {
  final String title;
  final String description;
  final String category;
  final String priority;
  final double confidence;
  final List<String> suggestions;

  AIAnalysisResult({
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    required this.confidence,
    required this.suggestions,
  });

  factory AIAnalysisResult.fromJson(Map<String, dynamic> json) {
    return AIAnalysisResult(
      title: json['title'] ?? 'Civic Issue Detected',
      description:
          json['description'] ?? 'Please describe the issue you observed.',
      category: json['category'] ?? 'OTHER',
      priority: json['priority'] ?? 'MEDIUM',
      confidence: (json['confidence'] ?? 0.5).toDouble(),
      suggestions: List<String>.from(json['suggestions'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'category': category,
      'priority': priority,
      'confidence': confidence,
      'suggestions': suggestions,
    };
  }
}

enum ReportCategory {
  infrastructure('INFRASTRUCTURE', 'Infrastructure', '🏗️'),
  wasteManagement('WASTE_MANAGEMENT', 'Waste Management', '🗑️'),
  traffic('TRAFFIC', 'Traffic', '🚦'),
  utilities('UTILITIES', 'Utilities', '⚡'),
  safety('SAFETY', 'Safety', '⚠️'),
  environment('ENVIRONMENT', 'Environment', '🌱'),
  publicFacilities('PUBLIC_FACILITIES', 'Public Facilities', '🏛️'),
  other('OTHER', 'Other', '📋');

  const ReportCategory(this.value, this.displayName, this.icon);

  final String value;
  final String displayName;
  final String icon;

  static ReportCategory fromString(String value) {
    return ReportCategory.values.firstWhere(
      (category) => category.value == value.toUpperCase(),
      orElse: () => ReportCategory.other,
    );
  }
}

enum ReportPriority {
  low('LOW', 'Low', 0xFF4CAF50),
  medium('MEDIUM', 'Medium', 0xFFFF9800),
  high('HIGH', 'High', 0xFFFF5722),
  critical('CRITICAL', 'Critical', 0xFFF44336);

  const ReportPriority(this.value, this.displayName, this.colorValue);

  final String value;
  final String displayName;
  final int colorValue;

  static ReportPriority fromString(String value) {
    return ReportPriority.values.firstWhere(
      (priority) => priority.value == value.toUpperCase(),
      orElse: () => ReportPriority.medium,
    );
  }
}
