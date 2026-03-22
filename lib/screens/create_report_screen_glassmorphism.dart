import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:io';
import '../models/report.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';
import '../services/clustering_service.dart';
import '../services/supabase_service.dart';
import '../utils/theme.dart';
import '../utils/constants.dart';
import '../widgets/glassmorphism_widgets.dart';

class CreateReportScreenGlassmorphism extends StatefulWidget {
  const CreateReportScreenGlassmorphism({super.key});

  @override
  State<CreateReportScreenGlassmorphism> createState() =>
      _CreateReportScreenGlassmorphismState();
}

class _CreateReportScreenGlassmorphismState
    extends State<CreateReportScreenGlassmorphism>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _manualLocationController = TextEditingController();

  late AnimationController _animationController;
  late AnimationController _progressController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _progressAnimation;

  ReportCategory _selectedCategory = ReportCategory.infrastructure;
  Priority _selectedPriority = Priority.medium;
  List<XFile> _selectedImages = [];
  Position? _currentLocation;
  String _currentAddress = '';
  bool _isSubmitting = false;
  bool _isLoadingLocation = false;
  bool _useCurrentLocation = true;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: AppConstants.normalAnimation,
      vsync: this,
    );
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.elasticOut,
          ),
        );
    _progressAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _progressController, curve: Curves.easeInOut),
    );

    _animationController.forward();
    _getCurrentLocation();
    _updateProgress();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _progressController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _manualLocationController.dispose();
    super.dispose();
  }

  void _updateProgress() {
    int completedSteps = 0;
    if (_titleController.text.isNotEmpty) completedSteps++;
    if (_descriptionController.text.isNotEmpty) completedSteps++;
    if (_selectedImages.isNotEmpty) completedSteps++;
    if (_currentLocation != null) completedSteps++;

    final progress = completedSteps / 4;
    _progressController.animateTo(progress);
  }

  Future<void> _getCurrentLocation() async {
    if (!_useCurrentLocation) return;

    setState(() => _isLoadingLocation = true);

    try {
      final locationService = LocationService();
      final position = await locationService.getCurrentLocation();

      if (position != null) {
        final address = await locationService.getAddressFromPosition(position);
        setState(() {
          _currentLocation = position;
          _currentAddress = address;
          _manualLocationController.text = address;
        });
        _updateProgress();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Location error: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      setState(() => _isLoadingLocation = false);
    }
  }

  Future<void> _pickImages() async {
    try {
      final ImagePicker picker = ImagePicker();
      final List<XFile> images = await picker.pickMultiImage(
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (images.isNotEmpty) {
        setState(() {
          _selectedImages.addAll(images);
          if (_selectedImages.length > 5) {
            _selectedImages = _selectedImages.take(5).toList();
          }
        });
        _updateProgress();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error picking images: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  Future<void> _takePhoto() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? photo = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (photo != null) {
        setState(() {
          _selectedImages.add(photo);
          if (_selectedImages.length > 5) {
            _selectedImages = _selectedImages.take(5).toList();
          }
        });
        _updateProgress();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error taking photo: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
    _updateProgress();
  }

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.warning, color: Colors.white),
              SizedBox(width: 8),
              Text('Please add at least one image'),
            ],
          ),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    final manualLocation = _manualLocationController.text.trim();
    if ((_currentLocation == null && _useCurrentLocation) &&
        manualLocation.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.warning, color: Colors.white),
              SizedBox(width: 8),
              Text('Please add location manually or enable current location'),
            ],
          ),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final user = authService.currentUser;

      if (user == null) {
        throw Exception('User not authenticated');
      }

      final resolvedAddress = manualLocation.isNotEmpty
          ? manualLocation
          : _currentAddress;

      final report = Report(
        id: '',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _selectedCategory,
        priority: _selectedPriority,
        status: ReportStatus.submitted,
        userId: user.id,
        userName: user.userMetadata?['full_name'] ?? 'Anonymous',
        userEmail: user.email ?? '',
        location: _currentLocation != null
            ? Location(_currentLocation!.latitude, _currentLocation!.longitude)
            : null,
        address: resolvedAddress,
        imageUrls: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        votes: 0,
        viewCount: 0,
        comments: [],
      );

      final reportId = await SupabaseService.createReport(
        report,
        _selectedImages,
      );
      debugPrint('Report created: $reportId');

      // Process report for clustering
      try {
        final clusteringService = ClusteringService.instance;
        final cluster = await clusteringService.processNewReport(report);

        if (cluster != null) {
          debugPrint(
            '✅ Report added to cluster: ${cluster.clusterTitle} (${cluster.reportCount} reports)',
          );
        } else {
          debugPrint('🆕 New cluster created for report: ${report.title}');
        }
      } catch (e) {
        debugPrint('⚠️ Clustering failed: $e');
        // Don't fail the entire submission if clustering fails
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('Report submitted successfully!'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );

        Future.delayed(const Duration(milliseconds: 900), () {
          if (mounted && Navigator.of(context).canPop()) {
            Navigator.pop(context, true);
          } else if (mounted) {
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil('/', (route) => false);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text('Error submitting report: $e')),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassmorphismBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            'Create Report',
            style: AppTheme.bodyText.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          child: AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              return FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Form(
                    key: _formKey,
                    child: AnimationLimiter(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: AnimationConfiguration.toStaggeredList(
                            duration: AppConstants.normalAnimation,
                            childAnimationBuilder: (widget) => SlideAnimation(
                              horizontalOffset: 20.0,
                              child: FadeInAnimation(child: widget),
                            ),
                            children: [
                              _buildProgressIndicator(),
                              const SizedBox(height: AppTheme.spacingXL),
                              _buildTitleField(),
                              const SizedBox(height: AppTheme.spacingLG),
                              _buildCategorySelector(),
                              const SizedBox(height: AppTheme.spacingLG),
                              _buildPrioritySelector(),
                              const SizedBox(height: AppTheme.spacingLG),
                              _buildDescriptionField(),
                              const SizedBox(height: AppTheme.spacingLG),
                              _buildLocationSection(),
                              const SizedBox(height: AppTheme.spacingLG),
                              _buildImageSection(),
                              const SizedBox(height: AppTheme.spacing2XL),
                              _buildSubmitButton(),
                              const SizedBox(height: AppTheme.spacingXL),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    int completedSteps = 0;
    if (_titleController.text.isNotEmpty) completedSteps++;
    if (_descriptionController.text.isNotEmpty) completedSteps++;
    if (_selectedImages.isNotEmpty) completedSteps++;
    if (_currentLocation != null) completedSteps++;

    return GlassmorphismContainer(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTheme.spacingLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.track_changes,
                color: AppTheme.accentPrimary,
                size: 24,
              ),
              const SizedBox(width: AppTheme.spacingSM),
              Text(
                'Progress',
                style: AppTheme.bodyText.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingSM,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.accentPrimary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                ),
                child: Text(
                  '$completedSteps/4',
                  style: AppTheme.bodyText.copyWith(
                    color: AppTheme.accentPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingMD),
          AnimatedBuilder(
            animation: _progressAnimation,
            builder: (context, child) {
              return Container(
                height: 8,
                decoration: BoxDecoration(
                  color: AppTheme.backgroundInput,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: _progressAnimation.value,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryButtonGradient,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppTheme.spacingSM),
          Text(
            completedSteps == 4
                ? 'Ready to submit!'
                : 'Complete all sections to submit your report',
            style: AppTheme.bodyText.copyWith(
              color: AppTheme.textMuted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Report Title',
          style: AppTheme.bodyText.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: AppTheme.spacingSM),
        GlassmorphismInput(
          placeholder: 'Brief description of the issue',
          icon: Icons.title,
          controller: _titleController,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter a title';
            }
            if (value.trim().length < 10) {
              return 'Title must be at least 10 characters';
            }
            return null;
          },
          onChanged: (_) {
            setState(() {});
            _updateProgress();
          },
        ),
      ],
    );
  }

  Widget _buildCategorySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Department',
          style: AppTheme.bodyText.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: AppTheme.spacingSM),
        GlassmorphismContainer(
          width: double.infinity,
          padding: const EdgeInsets.all(AppTheme.spacingMD),
          child: Column(
            children: [
              // Selected Category Display
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingMD),
                decoration: BoxDecoration(
                  color: AppTheme.accentPrimary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  border: Border.all(
                    color: AppTheme.accentPrimary.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      ReportCategoryHelper.getIcon(_selectedCategory),
                      color: AppTheme.accentPrimary,
                      size: 24,
                    ),
                    const SizedBox(width: AppTheme.spacingSM),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _departmentNameForCategory(_selectedCategory),
                            style: AppTheme.bodyText.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Department for ${ReportCategoryHelper.getDisplayName(_selectedCategory)} issues',
                            style: AppTheme.bodyText.copyWith(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down,
                      color: AppTheme.textMuted,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppTheme.spacingMD),

              // Category Grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 3.5,
                  crossAxisSpacing: AppTheme.spacingSM,
                  mainAxisSpacing: AppTheme.spacingSM,
                ),
                itemCount: ReportCategory.values.length,
                itemBuilder: (context, index) {
                  final category = ReportCategory.values[index];
                  final isSelected = category == _selectedCategory;

                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedCategory = category);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingSM,
                        vertical: AppTheme.spacingXS,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.accentPrimary.withValues(alpha: 0.2)
                            : AppTheme.backgroundInput,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusSmall,
                        ),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.accentPrimary
                              : AppTheme.backgroundBorder,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            ReportCategoryHelper.getIcon(category),
                            color: isSelected
                                ? AppTheme.accentPrimary
                                : AppTheme.textMuted,
                            size: 16,
                          ),
                          const SizedBox(width: AppTheme.spacingXS),
                          Expanded(
                            child: Text(
                              _departmentNameForCategory(category),
                              style: AppTheme.bodyText.copyWith(
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: isSelected
                                    ? AppTheme.textPrimary
                                    : AppTheme.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPrioritySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Priority Level',
          style: AppTheme.bodyText.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: AppTheme.spacingSM),
        GlassmorphismContainer(
          width: double.infinity,
          padding: const EdgeInsets.all(AppTheme.spacingMD),
          child: Row(
            children: Priority.values.map((priority) {
              final isSelected = priority == _selectedPriority;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedPriority = priority),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        vertical: AppTheme.spacingMD,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? PriorityHelper.getColor(
                                priority,
                              ).withValues(alpha: 0.2)
                            : AppTheme.backgroundInput,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusSmall,
                        ),
                        border: Border.all(
                          color: isSelected
                              ? PriorityHelper.getColor(priority)
                              : AppTheme.backgroundBorder,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            PriorityHelper.getIcon(priority),
                            color: PriorityHelper.getColor(priority),
                            size: 24,
                          ),
                          const SizedBox(height: AppTheme.spacingXS),
                          Text(
                            PriorityHelper.getDisplayName(priority),
                            style: AppTheme.bodyText.copyWith(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: isSelected
                                  ? AppTheme.textPrimary
                                  : AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildDescriptionField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Detailed Description',
          style: AppTheme.bodyText.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: AppTheme.spacingSM),
        GlassmorphismContainer(
          width: double.infinity,
          padding: const EdgeInsets.all(AppTheme.spacingMD),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.description,
                    color: AppTheme.accentPrimary,
                    size: 20,
                  ),
                  const SizedBox(width: AppTheme.spacingSM),
                  Text(
                    'Describe the issue in detail',
                    style: AppTheme.bodyText.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingMD),
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.backgroundInput,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  border: Border.all(
                    color: AppTheme.backgroundBorder,
                    width: 1,
                  ),
                ),
                child: TextFormField(
                  controller: _descriptionController,
                  maxLines: 4,
                  style: AppTheme.inputText.copyWith(
                    color: AppTheme.textOnGlass,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Provide detailed information about the issue...',
                    hintStyle: AppTheme.inputText.copyWith(
                      color: AppTheme.textPlaceholder.withValues(alpha: 0.7),
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(AppTheme.spacingMD),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please provide a description';
                    }
                    if (value.trim().length < 20) {
                      return 'Description must be at least 20 characters';
                    }
                    return null;
                  },
                  onChanged: (_) {
                    setState(() {});
                    _updateProgress();
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLocationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Location',
          style: AppTheme.bodyText.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: AppTheme.spacingSM),
        GlassmorphismContainer(
          width: double.infinity,
          padding: const EdgeInsets.all(AppTheme.spacingLG),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.location_on,
                    color: AppTheme.accentPrimary,
                    size: 24,
                  ),
                  const SizedBox(width: AppTheme.spacingSM),
                  Expanded(
                    child: Text(
                      'Use Current Location',
                      style: AppTheme.bodyText.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Switch(
                    value: _useCurrentLocation,
                    onChanged: (value) {
                      setState(() => _useCurrentLocation = value);
                      if (value) {
                        _getCurrentLocation();
                      } else {
                        setState(() {
                          _currentLocation = null;
                          _currentAddress = '';
                        });
                        _updateProgress();
                      }
                    },
                    activeColor: AppTheme.accentPrimary,
                    activeTrackColor: AppTheme.accentPrimary.withValues(
                      alpha: 0.3,
                    ),
                  ),
                ],
              ),

              if (_useCurrentLocation) ...[
                const SizedBox(height: AppTheme.spacingMD),
                if (_isLoadingLocation)
                  Container(
                    padding: const EdgeInsets.all(AppTheme.spacingMD),
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundInput,
                      borderRadius: BorderRadius.circular(
                        AppTheme.radiusMedium,
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppTheme.accentPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingSM),
                        Text(
                          'Getting location...',
                          style: AppTheme.bodyText.copyWith(
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (_currentLocation != null)
                  Container(
                    padding: const EdgeInsets.all(AppTheme.spacingMD),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(
                        AppTheme.radiusMedium,
                      ),
                      border: Border.all(
                        color: Colors.green.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 20,
                        ),
                        const SizedBox(width: AppTheme.spacingSM),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Location Acquired',
                                style: AppTheme.bodyText.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.green,
                                ),
                              ),
                              if (_currentAddress.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  _currentAddress,
                                  style: AppTheme.bodyText.copyWith(
                                    fontSize: 12,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh, color: Colors.green),
                          onPressed: _getCurrentLocation,
                          iconSize: 20,
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(AppTheme.spacingMD),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(
                        AppTheme.radiusMedium,
                      ),
                      border: Border.all(
                        color: Colors.orange.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning,
                          color: Colors.orange,
                          size: 20,
                        ),
                        const SizedBox(width: AppTheme.spacingSM),
                        Expanded(
                          child: Text(
                            'Location not available',
                            style: AppTheme.bodyText.copyWith(
                              color: Colors.orange,
                            ),
                          ),
                        ),
                        GlassmorphismButton(
                          text: 'Retry',
                          onPressed: _getCurrentLocation,
                          width: 60,
                        ),
                      ],
                    ),
                  ),
              ] else
                Container(
                  padding: const EdgeInsets.all(AppTheme.spacingMD),
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundInput,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.edit_location_alt,
                            color: AppTheme.textMuted,
                            size: 20,
                          ),
                          const SizedBox(width: AppTheme.spacingSM),
                          Text(
                            'Enter location manually',
                            style: AppTheme.bodyText.copyWith(
                              color: AppTheme.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.spacingSM),
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.backgroundColor,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMedium,
                          ),
                          border: Border.all(
                            color: AppTheme.backgroundBorder,
                            width: 1,
                          ),
                        ),
                        child: TextFormField(
                          controller: _manualLocationController,
                          style: AppTheme.inputText.copyWith(
                            color: AppTheme.textOnGlass,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Enter area, street or landmark',
                            hintStyle: AppTheme.inputText.copyWith(
                              color: AppTheme.textPlaceholder.withValues(
                                alpha: 0.7,
                              ),
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(
                              AppTheme.spacingMD,
                            ),
                          ),
                          validator: (value) {
                            if (!_useCurrentLocation &&
                                (value == null || value.trim().isEmpty)) {
                              return 'Please enter location';
                            }
                            return null;
                          },
                          onChanged: (_) {
                            setState(() {});
                            _updateProgress();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Evidence Photos',
              style: AppTheme.bodyText.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingSM,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: AppTheme.accentPrimary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
              ),
              child: Text(
                '${_selectedImages.length}/5',
                style: AppTheme.bodyText.copyWith(
                  color: AppTheme.accentPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingSM),
        GlassmorphismContainer(
          width: double.infinity,
          padding: const EdgeInsets.all(AppTheme.spacingLG),
          child: Column(
            children: [
              if (_selectedImages.isEmpty)
                GestureDetector(
                  onTap: _showImagePickerDialog,
                  child: Container(
                    height: 120,
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundInput,
                      borderRadius: BorderRadius.circular(
                        AppTheme.radiusMedium,
                      ),
                      border: Border.all(
                        color: AppTheme.backgroundBorder,
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.add_photo_alternate,
                            size: 48,
                            color: AppTheme.textMuted,
                          ),
                          const SizedBox(height: AppTheme.spacingSM),
                          Text(
                            'Add Photos',
                            style: AppTheme.bodyText.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap to add evidence photos',
                            style: AppTheme.bodyText.copyWith(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Column(
                  children: [
                    SizedBox(
                      height: 100,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount:
                            _selectedImages.length +
                            (_selectedImages.length < 5 ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == _selectedImages.length) {
                            return _buildAddImageButton();
                          }
                          return _buildImageItem(index);
                        },
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSM),
                    Text(
                      'Add clear photos showing the issue. Maximum 5 photos allowed.',
                      style: AppTheme.bodyText.copyWith(
                        fontSize: 12,
                        color: AppTheme.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAddImageButton() {
    return Container(
      width: 90,
      margin: const EdgeInsets.only(right: AppTheme.spacingSM),
      decoration: BoxDecoration(
        color: AppTheme.backgroundInput,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(color: AppTheme.backgroundBorder, width: 2),
      ),
      child: InkWell(
        onTap: _selectedImages.length < 5 ? _showImagePickerDialog : null,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add,
              color: _selectedImages.length < 5
                  ? AppTheme.accentPrimary
                  : AppTheme.textMuted,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              'Add',
              style: AppTheme.bodyText.copyWith(
                fontSize: 12,
                color: _selectedImages.length < 5
                    ? AppTheme.accentPrimary
                    : AppTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageItem(int index) {
    return Container(
      width: 90,
      margin: const EdgeInsets.only(right: AppTheme.spacingSM),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(color: AppTheme.backgroundBorder),
      ),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            child: Image.file(
              File(_selectedImages[index].path),
              width: 90,
              height: 90,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 90,
                  height: 90,
                  color: AppTheme.backgroundInput,
                  child: const Icon(
                    Icons.image_not_supported,
                    color: AppTheme.textMuted,
                  ),
                );
              },
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: () => _removeImage(index),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, color: Colors.white, size: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showImagePickerDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return GlassmorphismContainer(
          width: double.infinity,
          margin: const EdgeInsets.all(AppTheme.spacingLG),
          padding: const EdgeInsets.all(AppTheme.spacingXL),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.textMuted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: AppTheme.spacingLG),
              Text(
                'Add Photos',
                style: AppTheme.bodyText.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppTheme.spacingLG),
              Row(
                children: [
                  Expanded(
                    child: GlassmorphismButton(
                      text: 'Camera',
                      icon: Icons.camera_alt,
                      onPressed: () {
                        Navigator.pop(context);
                        _takePhoto();
                      },
                      width: double.infinity,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingMD),
                  Expanded(
                    child: GlassmorphismButton(
                      text: 'Gallery',
                      icon: Icons.photo_library,
                      onPressed: () {
                        Navigator.pop(context);
                        _pickImages();
                      },
                      width: double.infinity,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingLG),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSubmitButton() {
    final canSubmit =
        _titleController.text.isNotEmpty &&
        _descriptionController.text.isNotEmpty &&
        _selectedImages.isNotEmpty &&
        (_currentLocation != null ||
            _manualLocationController.text.trim().isNotEmpty ||
            !_useCurrentLocation);

    return GlassmorphismButton(
      text: _isSubmitting ? 'Submitting...' : 'Submit Report',
      icon: _isSubmitting ? null : Icons.send,
      onPressed: (_isSubmitting || !canSubmit) ? null : _submitReport,
      isLoading: _isSubmitting,
      width: double.infinity,
    );
  }

  String _departmentNameForCategory(ReportCategory category) {
    switch (category) {
      case ReportCategory.water:
        return 'Water Supply & Sewerage Department';
      case ReportCategory.utilities:
        return 'Electricity Department';
      case ReportCategory.sanitation:
        return 'Sanitation & Waste Management Department';
      case ReportCategory.traffic:
        return 'Traffic Department';
      case ReportCategory.infrastructure:
        return 'Public Works Department (PWD)';
      case ReportCategory.environment:
        return 'Environment & Parks Department';
      case ReportCategory.security:
        return 'Law & Order (Police) Department';
      case ReportCategory.publicSpaces:
        return 'Environment & Parks Department';
      case ReportCategory.transport:
        return 'Traffic Department';
      case ReportCategory.other:
        return 'Public Health Department';
    }
  }
}
