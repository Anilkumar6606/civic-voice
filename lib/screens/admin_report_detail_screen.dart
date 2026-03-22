import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../models/report.dart';
import '../utils/constants.dart';
import '../services/supabase_service.dart';

class AdminReportDetailScreen extends StatefulWidget {
  final Report report;

  const AdminReportDetailScreen({super.key, required this.report});

  @override
  State<AdminReportDetailScreen> createState() =>
      _AdminReportDetailScreenState();
}

class _AdminReportDetailScreenState extends State<AdminReportDetailScreen> {
  late Report currentReport;
  final TextEditingController _updateMessageController =
      TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  List<XFile> _selectedImages = [];
  bool _isLoading = false;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    currentReport = widget.report;
  }

  @override
  void dispose() {
    _updateMessageController.dispose();
    super.dispose();
  }

  Color _getStatusColor(ReportStatus status) {
    switch (status) {
      case ReportStatus.submitted:
        return Colors.orange;
      case ReportStatus.underReview:
        return Colors.amber;
      case ReportStatus.inProgress:
        return Colors.blue;
      case ReportStatus.resolved:
        return Colors.green;
      case ReportStatus.rejected:
        return Colors.red;
    }
  }

  Color _getPriorityColor(Priority priority) {
    switch (priority) {
      case Priority.low:
        return Colors.green;
      case Priority.medium:
        return Colors.orange;
      case Priority.high:
        return Colors.red;
      case Priority.urgent:
        return Colors.purple;
      case Priority.emergency:
        return Colors.red.shade900;
    }
  }

  String _getStatusDisplayName(ReportStatus status) {
    switch (status) {
      case ReportStatus.submitted:
        return 'Submitted';
      case ReportStatus.underReview:
        return 'Under Review';
      case ReportStatus.inProgress:
        return 'Work Started';
      case ReportStatus.resolved:
        return 'Resolved';
      case ReportStatus.rejected:
        return 'Rejected';
    }
  }

  String _getPriorityDisplayName(Priority priority) {
    switch (priority) {
      case Priority.low:
        return 'Low';
      case Priority.medium:
        return 'Medium';
      case Priority.high:
        return 'High';
      case Priority.urgent:
        return 'Urgent';
      case Priority.emergency:
        return '🚨 EMERGENCY';
    }
  }

  String _getCategoryDisplayName(ReportCategory category) {
    switch (category) {
      case ReportCategory.infrastructure:
        return 'Infrastructure';
      case ReportCategory.environment:
        return 'Environment';
      case ReportCategory.security:
        return 'Security';
      case ReportCategory.transport:
        return 'Transport';
      case ReportCategory.utilities:
        return 'Utilities';
      case ReportCategory.water:
        return 'Water';
      case ReportCategory.sanitation:
        return 'Sanitation';
      case ReportCategory.traffic:
        return 'Traffic';
      case ReportCategory.publicSpaces:
        return 'Public Spaces';
      case ReportCategory.roadProblems:
        return 'Road Problems';
      case ReportCategory.other:
        return 'Other';
    }
  }

  Future<void> _pickImages() async {
    try {
      final List<XFile> images = await _imagePicker.pickMultiImage(
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (images.isNotEmpty) {
        setState(() {
          _selectedImages = images;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error picking images: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _removeImage(int index) async {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  Future<void> _updateReportStatus(ReportStatus newStatus) async {
    // Check if trying to resolve without images
    if (newStatus == ReportStatus.resolved && _selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please upload proof images before marking as resolved',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final message = _updateMessageController.text.trim();
    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add an update message'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _isUploading = true;
    });

    try {
      List<String> uploadedImageUrls = [];

      // Upload images if selected
      if (_selectedImages.isNotEmpty) {
        for (XFile image in _selectedImages) {
          final imageUrl = await SupabaseService.uploadImage(
            kIsWeb ? await image.readAsBytes() : File(image.path),
            'report_updates/${currentReport.id}',
          );
          uploadedImageUrls.add(imageUrl);
        }
      } // Create new update
      final newUpdate = ReportUpdate(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        status: newStatus,
        message: message,
        timestamp: DateTime.now(),
        updatedBy:
            'admin@gmail.com', // Will be replaced with actual user email from context
        imageUrls: uploadedImageUrls.isNotEmpty ? uploadedImageUrls : null,
      );

      // Update report
      final updatedReport = currentReport.copyWith(
        status: newStatus,
        updatedAt: DateTime.now(),
        updates: [...currentReport.updates, newUpdate],
        resolutionImageUrls: newStatus == ReportStatus.resolved
            ? uploadedImageUrls
            : currentReport.resolutionImageUrls,
        isResolved: newStatus == ReportStatus.resolved,
      );

      // Save to database
      await SupabaseService.updateReport(updatedReport);

      setState(() {
        currentReport = updatedReport;
        _selectedImages.clear();
        _updateMessageController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Report status updated to ${_getStatusDisplayName(newStatus)}',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating report: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
        _isUploading = false;
      });
    }
  }

  Widget _buildImageGallery(List<String> imageUrls) {
    if (imageUrls.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: imageUrls.length,
        itemBuilder: (context, index) {
          return Container(
            width: 200,
            margin: const EdgeInsets.only(right: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                imageUrls[index],
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: Colors.grey[300],
                  child: const Icon(Icons.error),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSelectedImages() {
    if (_selectedImages.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Selected Images:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _selectedImages.length,
            itemBuilder: (context, index) {
              return Container(
                width: 100,
                margin: const EdgeInsets.only(right: 8),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: kIsWeb
                          ? FutureBuilder<Uint8List>(
                              future: _selectedImages[index].readAsBytes(),
                              builder: (context, snapshot) {
                                if (snapshot.hasData) {
                                  return Image.memory(
                                    snapshot.data!,
                                    width: 100,
                                    height: 100,
                                    fit: BoxFit.cover,
                                  );
                                }
                                return Container(
                                  width: 100,
                                  height: 100,
                                  color: Colors.grey[300],
                                  child: const CircularProgressIndicator(),
                                );
                              },
                            )
                          : Image.file(
                              File(_selectedImages[index].path),
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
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
                          child: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProgressSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Progress Management',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            // 4-Stage Progress Visualization
            _build4StageProgress(),
            const SizedBox(height: 24),

            // Current Status Info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _getStatusColor(currentReport.status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _getStatusColor(currentReport.status),
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _getStatusIcon(currentReport.status),
                    color: _getStatusColor(currentReport.status),
                    size: 32,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Current Stage: ${_getStatusDisplayName(currentReport.status)}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _getStatusColor(currentReport.status),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Stage ${currentReport.currentStageNumber} of 4 • ${(currentReport.progressPercentage * 100).toInt()}% Complete',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Update Message
            TextField(
              controller: _updateMessageController,
              decoration: const InputDecoration(
                labelText: 'Update Message',
                hintText: 'Enter progress update message...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),

            // Image Upload Section
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: _pickImages,
                  icon: const Icon(Icons.photo_camera),
                  label: Text(
                    _selectedImages.isEmpty
                        ? 'Add Images'
                        : '${_selectedImages.length} selected',
                  ),
                ),
                const SizedBox(width: 12),
                if (currentReport.status != ReportStatus.resolved)
                  const Text(
                    '* Images required for resolution',
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Selected Images Preview
            _buildSelectedImages(),
            const SizedBox(height: 20),

            // Stage-specific Action Buttons
            _buildStageActionButtons(),

            if (_isUploading)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: Row(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(width: 12),
                    Text('Uploading images...'),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _build4StageProgress() {
    final stages = [
      {
        'name': 'Report Submitted',
        'stage': ReportStatus.submitted,
        'icon': Icons.description,
      },
      {
        'name': 'Under Review',
        'stage': ReportStatus.underReview,
        'icon': Icons.search,
      },
      {
        'name': 'Work Started',
        'stage': ReportStatus.inProgress,
        'icon': Icons.build,
      },
      {
        'name': 'Resolved',
        'stage': ReportStatus.resolved,
        'icon': Icons.check_circle,
      },
    ];

    return Column(
      children: [
        // Stage indicators
        Row(
          children: stages.asMap().entries.map((entry) {
            final index = entry.key;
            final stage = entry.value;
            final isCurrent = currentReport.currentStageNumber == index + 1;
            final isCompleted = currentReport.currentStageNumber > index + 1;

            return Expanded(
              child: Column(
                children: [
                  // Stage circle
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isCompleted || isCurrent
                          ? _getStatusColor(stage['stage'] as ReportStatus)
                          : Colors.grey[300],
                      border: Border.all(
                        color: isCurrent
                            ? _getStatusColor(stage['stage'] as ReportStatus)
                            : Colors.grey[400]!,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      isCompleted ? Icons.check : stage['icon'] as IconData,
                      color: isCompleted || isCurrent
                          ? Colors.white
                          : Colors.grey[600],
                      size: 20,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Stage name
                  Text(
                    stage['name'] as String,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isCurrent
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isCurrent
                          ? _getStatusColor(stage['stage'] as ReportStatus)
                          : isCompleted
                          ? Colors.grey[700]
                          : Colors.grey[500],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        // Progress line
        Container(
          height: 4,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            color: Colors.grey[300],
          ),
          child: Row(
            children: [
              Expanded(
                flex: (currentReport.progressPercentage * 100).toInt(),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    color: _getStatusColor(currentReport.status),
                  ),
                ),
              ),
              Expanded(
                flex: 100 - (currentReport.progressPercentage * 100).toInt(),
                child: const SizedBox(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStageActionButtons() {
    if (currentReport.status == ReportStatus.resolved ||
        currentReport.status == ReportStatus.rejected) {
      return const SizedBox.shrink();
    }

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        // Move to next stage button
        if (currentReport.status == ReportStatus.submitted)
          ElevatedButton.icon(
            onPressed: _isLoading
                ? null
                : () => _updateReportStatus(ReportStatus.underReview),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.search, size: 18),
            label: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Move to Review'),
          ),
        if (currentReport.status == ReportStatus.underReview)
          ElevatedButton.icon(
            onPressed: _isLoading
                ? null
                : () => _updateReportStatus(ReportStatus.inProgress),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.build, size: 18),
            label: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Start Work'),
          ),
        if (currentReport.status == ReportStatus.inProgress)
          ElevatedButton.icon(
            onPressed: _isLoading
                ? null
                : () => _updateReportStatus(ReportStatus.resolved),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.check_circle, size: 18),
            label: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Mark Resolved'),
          ),

        // Reject button (available at any stage)
        ElevatedButton.icon(
          onPressed: _isLoading
              ? null
              : () => _updateReportStatus(ReportStatus.rejected),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
          icon: const Icon(Icons.cancel, size: 18),
          label: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Reject'),
        ),
      ],
    );
  }

  IconData _getStatusIcon(ReportStatus status) {
    switch (status) {
      case ReportStatus.submitted:
        return Icons.description;
      case ReportStatus.underReview:
        return Icons.search;
      case ReportStatus.inProgress:
        return Icons.build;
      case ReportStatus.resolved:
        return Icons.check_circle;
      case ReportStatus.rejected:
        return Icons.cancel;
    }
  }

  Widget _buildUpdateHistory() {
    if (currentReport.updates.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Update History',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: currentReport.updates.length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                final update = currentReport.updates[index];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _getStatusColor(update.status),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _getStatusDisplayName(update.status),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          update.timestamp.toString().substring(0, 16),
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                        if (update.updatedBy != null) ...[
                          const SizedBox(width: 12),
                          Text(
                            'by ${update.updatedBy}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(update.message),
                    if (update.imageUrls != null &&
                        update.imageUrls!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 80,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: update.imageUrls!.length,
                          itemBuilder: (context, imgIndex) {
                            return Container(
                              width: 80,
                              margin: const EdgeInsets.only(right: 8),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  update.imageUrls![imgIndex],
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Container(
                                        color: Colors.grey[300],
                                        child: const Icon(Icons.error),
                                      ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Details'),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Report Header
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            currentReport.title,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _getPriorityColor(currentReport.priority),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _getPriorityDisplayName(currentReport.priority),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'ID: ${currentReport.id}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      currentReport.description,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 16),

                    // Category and Location
                    Row(
                      children: [
                        Icon(Icons.category, color: Colors.grey[600], size: 16),
                        const SizedBox(width: 4),
                        Text(_getCategoryDisplayName(currentReport.category)),
                        const SizedBox(width: 16),
                        Icon(
                          Icons.location_on,
                          color: Colors.grey[600],
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Expanded(child: Text(currentReport.address)),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Reporter Info
                    Row(
                      children: [
                        Icon(Icons.person, color: Colors.grey[600], size: 16),
                        const SizedBox(width: 4),
                        Text('Reported by: ${currentReport.userName}'),
                        const SizedBox(width: 16),
                        Icon(
                          Icons.access_time,
                          color: Colors.grey[600],
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          currentReport.createdAt.toString().substring(0, 16),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Stats
                    Row(
                      children: [
                        Icon(Icons.thumb_up, color: Colors.grey[600], size: 16),
                        const SizedBox(width: 4),
                        Text('${currentReport.votes} votes'),
                        const SizedBox(width: 16),
                        Icon(
                          Icons.visibility,
                          color: Colors.grey[600],
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text('${currentReport.viewCount} views'),
                        const SizedBox(width: 16),
                        Icon(Icons.comment, color: Colors.grey[600], size: 16),
                        const SizedBox(width: 4),
                        Text('${currentReport.commentsCount} comments'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Report Images
            if (currentReport.imageUrls.isNotEmpty) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Report Images',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildImageGallery(currentReport.imageUrls),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Progress Management
            _buildProgressSection(),
            const SizedBox(height: 16),

            // Update History
            _buildUpdateHistory(),

            // Resolution Images
            if (currentReport.resolutionImageUrls != null &&
                currentReport.resolutionImageUrls!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Resolution Proof',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildImageGallery(currentReport.resolutionImageUrls!),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
