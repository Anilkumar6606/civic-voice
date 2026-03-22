import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/report.dart';
import '../models/like.dart';
import '../models/comment.dart';
import '../services/supabase_service.dart';
import '../services/interaction_service.dart';
import '../services/share_service.dart';
import '../utils/theme.dart';
import '../utils/constants.dart';

class ReportDetailScreen extends StatefulWidget {
  final String reportId;
  final Report? report;

  const ReportDetailScreen({
    super.key,
    required this.reportId,
    this.report,
  });

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  PageController _imagePageController = PageController();
  
  // State variables
  int _currentImageIndex = 0;
  bool _isLoadingLike = false;
  bool _isLoadingComment = false;
  
  // Real-time data
  LikeCount? _likeCount;
  List<Comment> _comments = [];

  @override
  void initState() {
    super.initState();
    _loadInteractionData();
    _setupRealtimeSubscriptions();
  }

  @override
  void dispose() {
    _imagePageController.dispose();
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Load interaction data (likes and comments)
  void _loadInteractionData() async {
    try {
      // Load like count
      try {
        final likeCount = await InteractionService.getLikeCount(widget.reportId);
        setState(() {
          _likeCount = likeCount;
        });
      } catch (e) {
        print('Failed to load likes, using fallback: $e');
        // Fallback for testing without Supabase setup
        setState(() {
          _likeCount = LikeCount(
            reportId: widget.reportId,
            count: 0,
            isLikedByUser: false,
          );
        });
      }

      // Load comments
      try {
        final comments = await InteractionService.getComments(widget.reportId);
        setState(() {
          _comments = comments;
        });
      } catch (e) {
        print('Failed to load comments, using fallback: $e');
        // Fallback for testing without Supabase setup
        setState(() {
          _comments = [];
        });
      }
    } catch (e) {
      print('Error loading interaction data: $e');
    }
  }

  /// Setup real-time subscriptions for this report
  void _setupRealtimeSubscriptions() {
    // Listen to real-time comments for this specific report
    InteractionService.getCommentsStream(widget.reportId).listen(
      (comments) {
        if (mounted) {
          setState(() {
            _comments = comments;
          });
        }
      },
      onError: (error) {
        print('Error in comments stream: $error');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Report Details'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        controller: _scrollController,
        child: StreamBuilder<Report?>(
          stream: SupabaseService.getReport(widget.reportId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
          
          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('Report not found'));
          }

          final report = snapshot.data!;
          // Debug: Print full report data
          print('📄 Report data loaded: ${report.title}');
          print('📄 Report ID: ${report.id}');
          print('📄 Report imageUrls: ${report.imageUrls}');
          
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Enhanced Image Section
                _buildImageSection(report),
                
                // Title
                Text(
                  report.title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                
                const SizedBox(height: 8),
                
                // Status
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getStatusColor(report.status).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _getStatusColor(report.status)),
                  ),
                  child: Text(
                    report.status.displayName,
                    style: TextStyle(
                      color: _getStatusColor(report.status),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Description
                Text(
                  report.description,
                  style: const TextStyle(fontSize: 16),
                ),
                
                const SizedBox(height: 16),
                
                // User info
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppTheme.primaryColor,
                      child: Text(
                        report.userName.isNotEmpty 
                            ? report.userName[0].toUpperCase()
                            : 'U',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report.userName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          DateFormat('MMM dd, yyyy').format(report.createdAt),
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ],
                ),
                
                const SizedBox(height: 24),
                
                // Action buttons
                _buildActionButtons(report),
                
                const SizedBox(height: 24),
              ],
            ),
          );
        },
        ),
      ),
    );
  }

  /// Build interactive action buttons (like, comment, share)
  Widget _buildActionButtons(Report report) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // Like button
          InkWell(
            onTap: _isLoadingLike ? null : () {
              print('🔥 LIKE BUTTON TAPPED! 🔥');
              _toggleLike(report);
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _isLoadingLike 
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          _likeCount?.isLikedByUser == true 
                              ? Icons.favorite 
                              : Icons.favorite_border,
                          color: _likeCount?.isLikedByUser == true 
                              ? Colors.red 
                              : Colors.grey[600],
                          size: 20,
                        ),
                  const SizedBox(width: 4),
                  Text(
                    '${_likeCount?.count ?? 0}',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Comment button
          InkWell(
            onTap: () {
              print('🔥 COMMENT BUTTON TAPPED! 🔥');
              _showCommentInput();
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.chat_bubble_outline,
                    color: Colors.grey[600],
                    size: 20,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${_comments.length}',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Share button
          InkWell(
            onTap: () {
              print('🔥 SHARE BUTTON TAPPED! 🔥');
              _shareReport(report);
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.share,
                    color: Colors.grey[600],
                    size: 20,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Share',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build comments section with real-time updates
  /// Build comment input field
  Widget _buildCommentInput() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _commentController,
              decoration: InputDecoration(
                hintText: 'Add a comment...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              maxLines: null,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(24),
            ),
            child: IconButton(
              onPressed: _isLoadingComment ? null : _addComment,
              icon: _isLoadingComment
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  /// Build individual comment item
  Widget _buildCommentItem(Comment comment) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User avatar
          CircleAvatar(
            radius: 20,
            backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
            backgroundImage: comment.userPhotoUrl != null 
                ? NetworkImage(comment.userPhotoUrl!) 
                : null,
            child: comment.userPhotoUrl == null 
                ? Text(
                    comment.userName.isNotEmpty 
                        ? comment.userName[0].toUpperCase() 
                        : 'U',
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : null,
          ),
          
          const SizedBox(width: 12),
          
          // Comment content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // User name and time
                Row(
                  children: [
                    Text(
                      comment.userName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _formatCommentTime(comment.createdAt),
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 4),
                
                // Comment text
                Text(
                  comment.content,
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(ReportStatus status) {
    return status.color;
  }

  Widget _buildImageSection(Report report) {
    // Debug: Print report imageUrls
    print('🖼️ Report imageUrls: ${report.imageUrls}');
    print('🖼️ Report imageUrls length: ${report.imageUrls.length}');
    
    if (report.imageUrls.isEmpty) {
      return Container(
        height: 200,
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.image_outlined,
                size: 48,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 8),
              Text(
                'No images available',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          // Main image carousel
          Container(
            height: 250,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: report.imageUrls.length == 1
                  ? _buildSingleImage(report.imageUrls.first)
                  : _buildImageCarousel(report.imageUrls),
            ),
          ),
          
          // Image indicators for multiple images
          if (report.imageUrls.length > 1) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                report.imageUrls.length,
                (index) => Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _currentImageIndex == index
                        ? AppTheme.primaryColor
                        : Colors.grey[300],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${_currentImageIndex + 1} of ${report.imageUrls.length}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSingleImage(String imageUrl) {
    return GestureDetector(
      onTap: () => _showImageFullScreen([imageUrl], 0),
      child: CachedNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        placeholder: (context, url) => Container(
          color: Colors.grey[100],
          child: const Center(
            child: CircularProgressIndicator(),
          ),
        ),
        errorWidget: (context, url, error) => Container(
          color: Colors.grey[100],
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.broken_image,
                  color: Colors.grey[400],
                  size: 48,
                ),
                const SizedBox(height: 8),
                Text(
                  'Failed to load image',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageCarousel(List<String> imageUrls) {
    return PageView.builder(
      controller: _imagePageController,
      itemCount: imageUrls.length,
      onPageChanged: (index) {
        setState(() => _currentImageIndex = index);
      },
      itemBuilder: (context, index) {
        return GestureDetector(
          onTap: () => _showImageFullScreen(imageUrls, index),
          child: CachedNetworkImage(
            imageUrl: imageUrls[index],
            fit: BoxFit.cover,
            width: double.infinity,
            placeholder: (context, url) => Container(
              color: Colors.grey[100],
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
            errorWidget: (context, url, error) => Container(
              color: Colors.grey[100],
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.broken_image,
                      color: Colors.grey[400],
                      size: 48,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Failed to load image',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showImageFullScreen(List<String> imageUrls, int initialIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ImageGalleryScreen(
          imageUrls: imageUrls,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  /// Toggle like for the current report
  void _toggleLike(Report report) async {
    print('🔄 Like button pressed for report: ${report.id}');
    if (_isLoadingLike) return;
    
    setState(() => _isLoadingLike = true);
    
    try {
      final user = _supabase.auth.currentUser;
      print('👤 Current user: ${user?.id}');
      
      if (user == null) {
        print('❌ No user logged in');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please log in to like reports')),
          );
        }
        setState(() => _isLoadingLike = false);
        return;
      }

      // Try to toggle like, with fallback for testing
      bool wasLiked;
      try {
        print('🔄 Attempting to toggle like via Supabase...');
        wasLiked = await InteractionService.toggleLike(report.id);
        print('✅ Supabase like toggle successful: $wasLiked');
      } catch (e) {
        print('❌ Supabase like failed, using fallback: $e');
        // Fallback for testing without Supabase setup
        wasLiked = !(_likeCount?.isLikedByUser ?? false);
        print('🔄 Using fallback like state: $wasLiked');
      }
      
      // Update local state
      if (_likeCount != null) {
        setState(() {
          _likeCount = LikeCount(
            reportId: report.id,
            count: wasLiked ? (_likeCount!.count + 1) : (_likeCount!.count - 1),
            isLikedByUser: wasLiked,
          );
        });
      } else {
        setState(() {
          _likeCount = LikeCount(
            reportId: report.id,
            count: wasLiked ? 1 : 0,
            isLikedByUser: wasLiked,
          );
        });
      }
      
      print('📊 Updated like count: ${_likeCount?.count}, isLiked: ${_likeCount?.isLikedByUser}');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(wasLiked ? 'Report liked! ❤️' : 'Like removed'),
            backgroundColor: AppTheme.primaryColor,
            duration: Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      print('❌ Error toggling like: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoadingLike = false);
    }
  }

  /// Toggle comments section visibility
  /// Show comment input dialog
  void _showCommentInput() {
    print('💬 Opening comment input dialog');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Title
              Text(
                'Add Comment',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              
              // Comment input
              TextField(
                controller: _commentController,
                decoration: InputDecoration(
                  hintText: 'Write your comment...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
                maxLines: 3,
                autofocus: true,
              ),
              const SizedBox(height: 16),
              
              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoadingComment ? null : () {
                        _addComment();
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                      ),
                      child: _isLoadingComment
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Post Comment'),
                    ),
                  ),
                ],
              ),
              
              // Show existing comments
              if (_comments.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  'Comments (${_comments.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _comments.length,
                    itemBuilder: (context, index) {
                      final comment = _comments[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildCommentItem(comment),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Share the current report
  void _shareReport(Report report) async {
    print('📤 Share button pressed for report: ${report.title}');
    try {
      print('🔄 Attempting to share report...');
      await ShareService.shareReport(report);
      print('✅ Share service completed successfully');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Report shared! 📤'),
            backgroundColor: AppTheme.primaryColor,
            duration: Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      print('❌ Error sharing report: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sharing: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Add a new comment
  void _addComment() async {
    print('💬 Add comment button pressed');
    final content = _commentController.text.trim();
    print('💬 Comment content: "$content"');
    
    if (content.isEmpty) {
      print('❌ Comment is empty, returning');
      return;
    }
    
    setState(() => _isLoadingComment = true);
    
    try {
      final user = _supabase.auth.currentUser;
      print('👤 Current user for comment: ${user?.id}');
      
      if (user == null) {
        print('❌ No user logged in for comment');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please log in to comment')),
          );
        }
        setState(() => _isLoadingComment = false);
        return;
      }

      Comment newComment;
      try {
        print('🔄 Attempting to add comment via Supabase...');
        newComment = await InteractionService.addComment(widget.reportId, content);
        print('✅ Supabase comment successful');
      } catch (e) {
        print('❌ Supabase comment failed, using fallback: $e');
        // Fallback for testing without Supabase setup
        newComment = Comment(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          reportId: widget.reportId,
          userId: user.id,
          content: content,
          createdAt: DateTime.now(),
          userName: user.email?.split('@')[0] ?? 'Anonymous',
          userPhotoUrl: null,
        );
      }
      
      setState(() {
        _comments.insert(0, newComment);
        _commentController.clear();
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Comment added! 💬'),
            backgroundColor: AppTheme.primaryColor,
            duration: Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      print('Error adding comment: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error adding comment: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoadingComment = false);
    }
  }

  /// Format comment timestamp
  String _formatCommentTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);
    
    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM d, y').format(time);
    }
  }
}

class ImageGalleryScreen extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;

  const ImageGalleryScreen({
    super.key,
    required this.imageUrls,
    required this.initialIndex,
  });

  @override
  State<ImageGalleryScreen> createState() => _ImageGalleryScreenState();
}

class _ImageGalleryScreenState extends State<ImageGalleryScreen> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(
          '${_currentIndex + 1} of ${widget.imageUrls.length}',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white),
            onPressed: () {
              // Add share functionality here
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Share functionality coming soon!'),
                  backgroundColor: Colors.black54,
                ),
              );
            },
          ),
        ],
        elevation: 0,
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.imageUrls.length,
        onPageChanged: (index) {
          setState(() => _currentIndex = index);
        },
        itemBuilder: (context, index) {
          return Center(
            child: InteractiveViewer(
              child: CachedNetworkImage(
                imageUrl: widget.imageUrls[index],
                fit: BoxFit.contain,
                placeholder: (context, url) => const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                errorWidget: (context, url, error) => const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.image_not_supported,
                        color: Colors.white,
                        size: 64,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Failed to load image',
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}