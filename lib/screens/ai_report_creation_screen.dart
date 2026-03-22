import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:cross_file/cross_file.dart';
import '../services/gemini_ai_service.dart';
import '../services/location_service.dart';
import '../services/auth_service.dart';
import '../services/emergency_service.dart';
import '../services/supabase_service.dart';
import '../models/report.dart';
import '../utils/constants.dart' as constants;

class AIReportCreationScreen extends StatefulWidget {
  const AIReportCreationScreen({super.key});

  @override
  State<AIReportCreationScreen> createState() => _AIReportCreationScreenState();
}

class _AIReportCreationScreenState extends State<AIReportCreationScreen> {
  final _geminiService = GeminiAIService();
  final _locationService = LocationService();
  final _authService = AuthService();
  final _imagePicker = ImagePicker();

  // Form controllers
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _manualLocationController = TextEditingController();

  // State variables
  File? _selectedImage;
  AIAnalysisResult? _aiAnalysis;
  EmergencyAnalysis? _emergencyAnalysis;
  LocationWithAddress? _currentLocation;
  constants.Department? _selectedDepartment;
  ReportPriority _selectedPriority = ReportPriority.medium;
  bool _isAnalyzing = false;
  bool _isSubmitting = false;
  bool _isGettingLocation = false;
  bool _postAnonymously = false;

  // Only these 8 departments should appear in report creation.
  static const List<constants.Department> _allowedDepartments = [
    constants.Department.publicWorks,
    constants.Department.waterResources,
    constants.Department.powerEnergy,
    constants.Department.ruralUrbanDevelopment,
    constants.Department.transportTraffic,
    constants.Department.lawOrder,
    constants.Department.environment,
    constants.Department.healthSanitation,
  ];

  // Current step in the workflow
  int _currentStep = 0;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _manualLocationController.dispose();
    super.dispose();
  }

  // Map category string detected by AI to Department
  constants.Department? _mapCategoryStringToDepartment(String categoryString) {
    final normalized = categoryString.toLowerCase().trim();

    if (normalized.contains('water')) {
      return constants.Department.waterResources;
    } else if (normalized.contains('traffic') || normalized.contains('road')) {
      return constants.Department.transportTraffic;
    } else if (normalized.contains('sanitation') ||
        normalized.contains('health')) {
      return constants.Department.healthSanitation;
    } else if (normalized.contains('power') ||
        normalized.contains('energy') ||
        normalized.contains('electric')) {
      return constants.Department.powerEnergy;
    } else if (normalized.contains('security') ||
        normalized.contains('safety')) {
      return constants.Department.lawOrder;
    } else if (normalized.contains('environment')) {
      return constants.Department.environment;
    } else if (normalized.contains('infrastructure') ||
        normalized.contains('public') ||
        normalized.contains('transport')) {
      return constants.Department.publicWorks;
    } else if (normalized.contains('development') ||
        normalized.contains('urban') ||
        normalized.contains('rural')) {
      return constants.Department.ruralUrbanDevelopment;
    }
    return null;
  }

  // Map Department back to ReportCategory for emergency analysis
  constants.ReportCategory? _mapDepartmentToCategory(
    constants.Department? dept,
  ) {
    if (dept == null) return null;
    switch (dept) {
      case constants.Department.waterResources:
        return constants.ReportCategory.water;
      case constants.Department.transportTraffic:
        return constants.ReportCategory.traffic;
      case constants.Department.healthSanitation:
        return constants.ReportCategory.sanitation;
      case constants.Department.powerEnergy:
        return constants.ReportCategory.utilities;
      case constants.Department.lawOrder:
        return constants.ReportCategory.security;
      case constants.Department.environment:
        return constants.ReportCategory.environment;
      case constants.Department.publicWorks:
        return constants.ReportCategory.infrastructure;
      case constants.Department.ruralUrbanDevelopment:
        return constants.ReportCategory.other;
    }
  }

  // Map ReportPriority to Priority enum
  constants.Priority _mapReportPriorityToPriority(
    ReportPriority reportPriority,
    constants.Priority? suggestedEmergencyPriority,
  ) {
    // Use suggested emergency priority if available
    if (suggestedEmergencyPriority != null) {
      return suggestedEmergencyPriority;
    }

    // Map gemini ReportPriority to Priority
    switch (reportPriority) {
      case ReportPriority.critical:
        return constants.Priority.emergency;
      case ReportPriority.high:
        return constants.Priority.high;
      case ReportPriority.medium:
        return constants.Priority.medium;
      case ReportPriority.low:
        return constants.Priority.low;
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isGettingLocation = true);

    try {
      _currentLocation = await _locationService.getCurrentLocationWithAddress();
      setState(() {});
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to get location: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isGettingLocation = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
          _currentStep = 1; // Move to analysis step
        });

        await _analyzeImageWithAI();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to pick image: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _analyzeImageWithAI() async {
    if (_selectedImage == null) return;

    setState(() => _isAnalyzing = true);

    try {
      _aiAnalysis = await _geminiService.analyzeImageForCivicReport(
        _selectedImage!,
      );

      // Auto-fill form fields
      _titleController.text = _aiAnalysis!.title;
      _descriptionController.text = _aiAnalysis!.description;

      // Try to map the detected category string to a department
      _selectedDepartment = _mapCategoryStringToDepartment(
        _aiAnalysis!.category,
      );
      _emergencyAnalysis = EmergencyService.analyzeReport(
        title: _aiAnalysis!.title,
        description: _aiAnalysis!.description,
        category:
            _mapDepartmentToCategory(_selectedDepartment) ??
            constants.ReportCategory.other,
      );

      // Override priority if emergency detected
      if (_emergencyAnalysis!.isEmergency) {
        _selectedPriority = ReportPriority.fromString(
          _emergencyAnalysis!.suggestedPriority
              .toString()
              .split('.')
              .last
              .toUpperCase(),
        );

        // Show emergency alert
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.emergency, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '🚨 EMERGENCY DETECTED! Priority set to ${_emergencyAnalysis!.suggestedPriority.displayName}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }

      setState(() {
        _currentStep = 2; // Move to review step
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('AI analysis complete! Review and submit your report.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('AI analysis failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isAnalyzing = false);
    }
  }

  Future<void> _submitReport() async {
    final manualLocation = _manualLocationController.text.trim();
    final hasGpsLocation = _currentLocation != null;
    final hasManualLocation = manualLocation.isNotEmpty;

    // Validate inputs
    if (_selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add a problem image before submitting.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!hasGpsLocation && !hasManualLocation) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Location is missing. Enable GPS or enter location manually.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_titleController.text.trim().isEmpty ||
        _descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Please enter title and description details!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final enteredTitle = _titleController.text.trim();
    final enteredDescription = _descriptionController.text.trim();
    if (_isGenericPlaceholderContent(enteredTitle, enteredDescription)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please edit the title/description with your actual issue details before submitting.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_selectedDepartment == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Please select a department!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // Run emergency detection if not already done
      _emergencyAnalysis ??= EmergencyService.analyzeReport(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        category:
            _mapDepartmentToCategory(_selectedDepartment) ??
            constants.ReportCategory.other,
      );

      // Get current user information
      final user = _authService.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Get user metadata
      final userMetadata = user.userMetadata;
      final metadataName =
          (userMetadata?['full_name'] ?? userMetadata?['name'] ?? '')
              .toString()
              .trim();
      final emailPrefix = (user.email ?? '').split('@').first.trim();
      final realUserName = metadataName.isNotEmpty
          ? metadataName
          : (emailPrefix.isNotEmpty ? emailPrefix : 'Citizen');
      final realUserEmail = user.email ?? '';

      final userName = _postAnonymously ? 'Anonymous' : realUserName;
      final userEmail = _postAnonymously ? '' : realUserEmail;

      // Determine priority
      final priority = _emergencyAnalysis!.isEmergency
          ? _emergencyAnalysis!.suggestedPriority
                .toString()
                .split('.')
                .last
                .toUpperCase()
          : _selectedPriority.value;

      print('☁️ Creating report in Supabase cloud...');
      if (_currentLocation != null) {
        print(
          '📍 Location: ${_currentLocation!.latitude}, ${_currentLocation!.longitude}',
        );
      } else {
        print('📍 Location: manual-only ($manualLocation)');
      }
      print('👤 User: $userName ($userEmail)');
      print('🔄 Priority: $priority');

      // Use manual location when provided, otherwise fallback to GPS address.
      final finalAddress = hasManualLocation
          ? manualLocation
          : (_currentLocation?.address ?? 'Location not provided');

      // Keep submission possible when GPS fetch fails but manual location is given.
      final resolvedLocation = (_currentLocation != null)
          ? Location(_currentLocation!.latitude, _currentLocation!.longitude)
          : const Location(0, 0);

      // Create report object for direct Supabase upload
      final reportCategory =
          _mapDepartmentToCategory(_selectedDepartment) ??
          constants.ReportCategory.other;

      // Convert ReportPriority to Priority enum
      final priorityEnum = _mapReportPriorityToPriority(
        _selectedPriority,
        _emergencyAnalysis!.isEmergency
            ? _emergencyAnalysis!.suggestedPriority
            : null,
      );

      final report = Report(
        id: '',
        title: enteredTitle,
        description: enteredDescription,
        category: reportCategory,
        priority: priorityEnum,
        status: constants.ReportStatus.submitted,
        userId: user.id,
        userName: userName,
        userEmail: userEmail,
        location: resolvedLocation,
        address: finalAddress,
        imageUrls: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        votes: 0,
        viewCount: 0,
        comments: [],
        assignedTo: _selectedDepartment?.displayName,
        isAnonymous: _postAnonymously,
      );

      // Upload directly to Supabase (NOT to local storage)
      // Convert File to XFile for Supabase service
      final xFile = XFile(_selectedImage!.path);
      final reportId = await SupabaseService.createReport(report, [xFile]);

      print('✅ Report uploaded directly to Supabase: $reportId');
      final success = reportId.isNotEmpty;

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _emergencyAnalysis!.isEmergency
                    ? '🚨 Emergency report submitted and saved to database!'
                    : '✅ Report submitted and saved to database!',
              ),
              backgroundColor: _emergencyAnalysis!.isEmergency
                  ? Colors.orange
                  : Colors.green,
              duration: const Duration(seconds: 4),
            ),
          );

          print('✅ Report successfully saved to Supabase cloud');
        } else {
          throw Exception('Failed to save report to Supabase');
        }

        // Navigate back safely with a delay to show the success message
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (mounted && Navigator.of(context).canPop()) {
            Navigator.of(context).pop(); // Return to previous screen
          } else if (mounted) {
            // If can't pop, navigate to home screen
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil('/', (route) => false);
          }
        });
      }
    } catch (e) {
      print('❌ Error submitting report: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save report: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  bool _isGenericPlaceholderContent(String title, String description) {
    final normalizedTitle = title.trim().toLowerCase();
    final normalizedDescription = description.trim().toLowerCase();

    const genericTitles = <String>{
      'road infrastructure issue',
      'civic issue detected',
      'civic issue detected in image',
      'issue detected',
    };

    final hasGenericDescription =
        normalizedDescription.contains(
          'civic issue detected requiring attention',
        ) ||
        normalizedDescription.contains(
          'please review and provide additional details',
        ) ||
        normalizedDescription.contains('ai analysis failed');

    return genericTitles.contains(normalizedTitle) || hasGenericDescription;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              Expanded(child: _buildCurrentStep()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI-Powered Report',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _getStepTitle(),
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
          if (_currentLocation != null)
            const Icon(Icons.location_on, color: Colors.green, size: 20),
        ],
      ),
    );
  }

  String _getStepTitle() {
    switch (_currentStep) {
      case 0:
        return 'Step 1: Take or select photo';
      case 1:
        return 'Step 2: AI analyzing image...';
      case 2:
        return 'Step 3: Review and submit';
      default:
        return 'Create Report';
    }
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildImageSelectionStep();
      case 1:
        return _buildAnalysisStep();
      case 2:
        return _buildReviewStep();
      default:
        return _buildImageSelectionStep();
    }
  }

  Widget _buildImageSelectionStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Step indicator
          _buildStepIndicator(),
          const SizedBox(height: 32),

          // Main instruction
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                const Icon(Icons.camera_alt, size: 64, color: Colors.white),
                const SizedBox(height: 16),
                const Text(
                  'Capture the Issue',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Take a photo of the civic issue and our AI will automatically analyze it to fill out the report details.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Camera buttons
          Row(
            children: [
              Expanded(
                child: _buildImageSourceButton(
                  icon: Icons.camera_alt,
                  label: 'Take Photo',
                  onTap: () => _pickImage(ImageSource.camera),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildImageSourceButton(
                  icon: Icons.photo_library,
                  label: 'Choose from Gallery',
                  onTap: () => _pickImage(ImageSource.gallery),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Location status
          _buildLocationStatus(),
        ],
      ),
    );
  }

  Widget _buildImageSourceButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalysisStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildStepIndicator(),
          const SizedBox(height: 32),

          // Selected image
          if (_selectedImage != null)
            Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                image: DecorationImage(
                  image: FileImage(_selectedImage!),
                  fit: BoxFit.cover,
                ),
              ),
            ),

          const SizedBox(height: 24),

          // Analysis progress
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                if (_isAnalyzing) ...[
                  const CircularProgressIndicator(color: Colors.white),
                  const SizedBox(height: 16),
                  const Text(
                    'AI is analyzing your image...',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This may take a few seconds',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ] else ...[
                  const Icon(Icons.auto_awesome, color: Colors.white, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'Analysis Complete!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Retry button
          if (!_isAnalyzing)
            ElevatedButton.icon(
              onPressed: () => setState(() => _currentStep = 0),
              icon: const Icon(Icons.camera_alt),
              label: const Text('Take Another Photo'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReviewStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildStepIndicator(),
          const SizedBox(height: 24),

          // Emergency Alert
          if (_emergencyAnalysis?.isEmergency == true) _buildEmergencyAlert(),

          // Image preview
          if (_selectedImage != null)
            Container(
              height: 150,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                image: DecorationImage(
                  image: FileImage(_selectedImage!),
                  fit: BoxFit.cover,
                ),
              ),
            ),

          const SizedBox(height: 24),

          // AI Analysis confidence
          if (_aiAnalysis != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.psychology, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'AI Confidence: ${(_aiAnalysis!.confidence * 100).toInt()}%',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 16),

          // Form fields
          _buildFormFields(),

          const SizedBox(height: 24),

          // Submit button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submitReport,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Submit Report',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title field
        _buildFormField(
          label: 'Title',
          controller: _titleController,
          maxLines: 1,
          icon: Icons.title,
        ),

        const SizedBox(height: 16),

        // Description field
        _buildFormField(
          label: 'Description',
          controller: _descriptionController,
          maxLines: 3,
          icon: Icons.description,
        ),

        const SizedBox(height: 16),

        // Category selection
        _buildCategorySelection(),

        const SizedBox(height: 16),

        // Priority selection
        _buildPrioritySelection(),

        const SizedBox(height: 16),

        // Reporter visibility
        _buildVisibilitySelection(),

        const SizedBox(height: 16),

        // Location display
        _buildLocationDisplay(),
      ],
    );
  }

  Widget _buildVisibilitySelection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.visibility, color: Colors.white70),
              const SizedBox(width: 8),
              const Text(
                'Reporter Visibility',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            value: _postAnonymously,
            activeColor: Colors.orange,
            contentPadding: EdgeInsets.zero,
            title: Text(
              _postAnonymously ? 'Anonymous enabled' : 'Show name & email',
              style: const TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              _postAnonymously
                  ? 'Your report will be shown as anonymous.'
                  : 'Your name and email will be visible in report feed.',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            onChanged: (value) {
              setState(() => _postAnonymously = value);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFormField({
    required String label,
    required TextEditingController controller,
    required int maxLines,
    required IconData icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        style: const TextStyle(color: Colors.black87),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.black54),
          prefixIcon: Icon(icon, color: Colors.black54),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }

  Widget _buildCategorySelection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.apartment, color: Colors.white70),
              const SizedBox(width: 8),
              const Text(
                'Department',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Select exactly one department',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _allowedDepartments.map((department) {
              final isSelected = _selectedDepartment == department;
              return GestureDetector(
                onTap: () => setState(() => _selectedDepartment = department),
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width - 96,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? department.primaryColor.withOpacity(0.3)
                        : Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected
                          ? department.primaryColor
                          : Colors.white.withValues(alpha: 0.3),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        department.icon,
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          department.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.white70,
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          if (_selectedDepartment == null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '⚠️ Please select a department',
                style: TextStyle(
                  color: Colors.yellow[200],
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPrioritySelection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.priority_high, color: Colors.white70),
              const SizedBox(width: 8),
              const Text(
                'Priority',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final fourColumnWidth = (constraints.maxWidth - 24) / 4;
              final useTwoColumns = fourColumnWidth < 90;
              final itemWidth = useTwoColumns
                  ? (constraints.maxWidth - 8) / 2
                  : fourColumnWidth;

              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ReportPriority.values.map((priority) {
                  final isSelected = _selectedPriority == priority;
                  return SizedBox(
                    width: itemWidth,
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedPriority = priority),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Color(
                                  priority.colorValue,
                                ).withValues(alpha: 0.3)
                              : Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? Color(priority.colorValue)
                                : Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          priority.displayName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLocationDisplay() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on, color: Colors.white70),
              const SizedBox(width: 8),
              const Text(
                'Location',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              if (_isGettingLocation)
                const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _currentLocation?.address ?? 'Getting location...',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextFormField(
              controller: _manualLocationController,
              style: const TextStyle(color: Colors.black87),
              decoration: const InputDecoration(
                hintText: 'Or enter location manually',
                hintStyle: TextStyle(color: Colors.black45),
                prefixIcon: Icon(Icons.edit_location, color: Colors.black54),
                border: InputBorder.none,
                contentPadding: EdgeInsets.all(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationStatus() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _currentLocation != null
            ? Colors.green.withValues(alpha: 0.2)
            : Colors.orange.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _currentLocation != null
              ? Colors.green.withValues(alpha: 0.5)
              : Colors.orange.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Icon(
            _currentLocation != null
                ? Icons.location_on
                : Icons.location_searching,
            color: Colors.white,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _currentLocation != null
                      ? 'Location Ready'
                      : 'Getting Location...',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_currentLocation != null)
                  Text(
                    _currentLocation!.address,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          if (_currentLocation == null)
            TextButton(
              onPressed: _getCurrentLocation,
              child: const Text('Retry', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Row(
      children: [
        _buildStepCircle(0, 'Photo'),
        _buildStepLine(0),
        _buildStepCircle(1, 'AI Analysis'),
        _buildStepLine(1),
        _buildStepCircle(2, 'Review'),
      ],
    );
  }

  Widget _buildStepCircle(int step, String label) {
    final isActive = _currentStep >= step;
    final isCurrent = _currentStep == step;

    return Expanded(
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isActive
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.3),
              shape: BoxShape.circle,
              border: isCurrent
                  ? Border.all(color: Colors.white, width: 3)
                  : null,
            ),
            child: Center(
              child: isActive
                  ? Icon(
                      step == 0
                          ? Icons.camera_alt
                          : step == 1
                          ? Icons.auto_awesome
                          : Icons.check,
                      color: Colors.deepPurple,
                      size: 20,
                    )
                  : Text(
                      '${step + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: isActive ? Colors.white : Colors.white60,
              fontSize: 12,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepLine(int step) {
    final isActive = _currentStep > step;

    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 24),
        color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.3),
      ),
    );
  }

  Widget _buildEmergencyAlert() {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.1),
        border: Border.all(color: Colors.red, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.emergency, color: Colors.red, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '🚨 EMERGENCY DETECTED',
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Text(
            'Priority: ${_emergencyAnalysis!.suggestedPriority.displayName}',
            style: TextStyle(
              color: Colors.red[700],
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Confidence: ${(_emergencyAnalysis!.confidence * 100).toStringAsFixed(1)}%',
            style: TextStyle(color: Colors.red[600], fontSize: 14),
          ),

          if (_emergencyAnalysis!.detectedKeywords.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Keywords detected: ${_emergencyAnalysis!.detectedKeywords.join(", ")}',
              style: TextStyle(
                color: Colors.red[600],
                fontSize: 14,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],

          if (_emergencyAnalysis!.recommendations.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Emergency Recommendations:',
                    style: TextStyle(
                      color: Colors.red[700],
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...(_emergencyAnalysis!.recommendations.map(
                    (rec) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $rec',
                        style: TextStyle(color: Colors.red[600], fontSize: 13),
                      ),
                    ),
                  )),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.orange[700], size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Authorities will be automatically notified when this report is submitted.',
                    style: TextStyle(
                      color: Colors.orange[700],
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
