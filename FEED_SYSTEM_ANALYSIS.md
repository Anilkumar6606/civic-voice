# 🎯 CivicVoice Feed System - Complete Analysis

## 📋 Executive Summary

The **CivicVoice Feed** is a real-time, socially-enabled civic issue reporting platform that displays user-submitted civic reports with interactive features (likes, comments, shares) and intelligent clustering. It uses **Supabase** as the backend, **Flutter** for UI, and implements **real-time streaming** for instant updates.

---

## 🏗️ Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    FEED ARCHITECTURE                         │
├─────────────────────────────────────────────────────────────┤
│                      UI LAYER                                │
│  ┌──────────────┬──────────────┬─────────────────────╗      │
│  │ Reports      │ Report       │ Clustering          │      │
│  │ Feed Screen  │ Detail View  │ Analytics View      │      │
│  └──────────────┴──────────────┴─────────────────────╘      │
│           ▼           ▼              ▼                       │
├─────────────────────────────────────────────────────────────┤
│                  SERVICES LAYER                              │
│  ┌──────────────┬──────────────┬─────────────────────╗      │
│  │ Supabase     │ Realtime     │ Interaction         │      │
│  │ Service      │ Service      │ Service             │      │
│  │ (Data)       │ (Streaming)  │ (Likes/Comments)    │      │
│  └──────────────┴──────────────┴─────────────────────╘      │
│           ▼           ▼              ▼                       │
│  ┌──────────────┬──────────────┬─────────────────────╗      │
│  │ Enhanced     │ Clustering   │ Background          │      │
│  │ Report Svc   │ Service      │ Sync Service        │      │
│  └──────────────┴──────────────┴─────────────────────╘      │
│           ▼           ▼              ▼                       │
├─────────────────────────────────────────────────────────────┤
│                  DATABASE LAYER                              │
│  ┌──────────────┬──────────────┬──────────────┐             │
│  │ reports      │ likes        │ comments     │             │
│  │ (Primary)    │ (Interactions)│ (Discussion) │             │
│  └──────────────┴──────────────┴──────────────┘             │
│           ▼           ▼              ▼                       │
└─────────────────────────────────────────────────────────────┘
                      SUPABASE (Cloud)
```

---

## 🎨 UI Components

### 1. **Reports Feed Screen** (`reports_feed_screen.dart`)
**Main feed interface showing all civic reports**

**Key Features:**
- 📊 Real-time streaming of reports
- 🔍 Search functionality
- 🏷️ Category filtering (`ReportCategory`)
- 📌 Status filtering (`ReportStatus`)
- 🧠 Smart clustering view toggle
- 📊 Search query support

**Layout Structure:**
```dart
ReportsFeedScreen
├── AppBar
│   ├── Search icon → Search dialog
│   ├── Clustering toggle → Smart clustering view
│   └── Filter toggle → Filter section
├── Filter Section (Animated)
│   ├── Status filter dropdown
│   ├── Category filter dropdown
│   └── Dynamic filter chips
└── Main Content
    ├── Standard Reports View (Default)
    │   └── ListView of ReportCards
    └── Clustering View (Toggle)
        └── ListView of ClusterCards
```

**Core State Variables:**
```dart
ReportStatus? _selectedStatus;           // Filter by status
ReportCategory? _selectedCategory;       // Filter by category
String _searchQuery = '';                // Search text
bool _showFilters = false;               // Filter visibility
bool _showClustersView = false;          // Clustering toggle
```

**Data Source:** `SupabaseService.getReports(limit: 50)` (Stream)

---

### 2. **Report Card Widget** (`report_card.dart`)
**Individual report display component**

**Card Structure:**
```
┌─────────────────────────────────┐
│ HEADER SECTION                  │
│ ┌─ Avatar ─┐ Name     [PRIORITY]│
│ │◯        │ @user     [HIGH] 🔴│
│ │          │ Date Time          │
│ └──────────┘                    │
├─────────────────────────────────┤
│ IMAGE SECTION                   │
│ ┌───────────────────────────────┐
│ │ [CATEGORY]          [+2 more] │
│ │                                │
│ │    Primary Report Image        │
│ │                                │
│ └───────────────────────────────┘
├─────────────────────────────────┤
│ CONTENT SECTION                 │
│ • Title: "Road Pothole"         │
│ • Description: "Large pothole..." │
│ • Location: "Main St, Line 100" │
├─────────────────────────────────┤
│ INTERACTION ROW                 │
│ [❤️ 45 Likes] [💬 12 Comments]  │
│ [👁️ 234 Views] [↗️ Share]       │
└─────────────────────────────────┘
```

**Interactive Elements:**
```dart
ReportCard(
  report: Report,                 // Report data
  user: AppUser?,                 // Submitter info
  currentUserId: String?,         // For like status
  onTap: () => navigate to detail,
  onLike: () => toggle like,
  onComment: () => open comments,
  onShare: () => share report
)
```

**Like Status Check:**
```dart
final isLiked = currentUserId != null && report.isLikedBy(currentUserId!);
// Updates card UI appearance when liked
```

---

### 3. **Report Detail Screen** (`report_detail_screen.dart`)
**Detailed view with full interactions**

**Sections:**
1. **Image Gallery**
   - Page-scrollable images (PageView)
   - Page indicators
   - Image counter

2. **Report Info**
   - Title & Description
   - Status badge with color coding
   - Priority level
   - Category
   - Location info

3. **User Information**
   - Reporter avatar & name
   - Submission timestamp
   - User stats

4. **Interaction Panel**
   - Like count with toggle button
   - Comments section
   - Comments stream (real-time)
   - Comment input field

5. **Report Progress**
   - Status timeline
   - Updates history
   - Resolution images (if resolved)

**Real-Time Features:**
```dart
StreamBuilder<Report?>(
  stream: SupabaseService.getReport(widget.reportId),
  builder: (context, snapshot) {
    // Updates when report status changes
  }
)

// Real-time comments
InteractionService.getCommentsStream(widget.reportId).listen((comments) {
  setState(() => _comments = comments);
});
```

---

### 4. **Clustering View** (`clustering_manager.dart`, `cluster_card.dart`)
**Intelligent grouping of similar reports**

**Clustering Algorithm:**
```
New Report
    ↓
[Similarity Analysis]
├─ Location proximity (0.5km radius)
├─ Category match
├─ Text similarity (NLP)
└─ Priority alignment
    ↓
Match found? → Add to existing cluster ✅
No match? → Create new cluster 🆕
    ↓
[Cluster Metadata]
├─ Cluster title (from reports)
├─ Report count
├─ Priority level
├─ Location center
└─ Status aggregate
```

**Cluster Card Display:**
```
┌─────────────────────────────────┐
│ CLUSTER: Road Infrastructure    │
│ 🔴 CRITICAL • 8 Reports         │
├─────────────────────────────────┤
│ Location: Main Street Area      │
│ Radius: 0.5 km                  │
│                                  │
│ [Report 1] [Report 2] [Report 3]│
│ [+5 more]                       │
│                                  │
│ Status: 3 Pending, 2 In-Progress│
└─────────────────────────────────┘
```

**Clustering Parameters:**
```dart
const double DEFAULT_LOCATION_RADIUS_KM = 0.5;      // 500 meters
const double DEFAULT_SIMILARITY_THRESHOLD = 0.7;    // 70% match
const int MIN_TEXT_LENGTH = 10;                     // Min description
```

---

## 📊 Data Models

### 1. **Report Model** (`models/report.dart`)

```dart
class Report {
  final String id;                    // Unique identifier
  final String userId;                // Creator's ID
  final String userName;              // Creator's name
  final String userEmail;             // Creator's email
  
  final String title;                 // Report title
  final String description;           // Report description
  
  final ReportCategory category;      // Infrastructure, Water, etc.
  final Priority priority;            // Emergency, High, Medium, Low
  final ReportStatus status;          // Pending, In Progress, Resolved
  
  final List<String> imageUrls;       // Attached images
  final Location? location;           // Geo coordinates
  final String address;               // Location address
  
  final DateTime createdAt;           // Submission time
  final DateTime? updatedAt;          // Last update
  
  final int votes;                    // Upvote count
  final int viewCount;                // View count
  
  final List<String> comments;        // Comment IDs
  final List<String> likedBy;         // User IDs who liked
  final int commentsCount;            // Comment count
  
  final String? assignedTo;           // Assigned admin ID
  final List<ReportUpdate> updates;   // Status updates
  final List<String>? resolutionImageUrls;  // After-fix photos
  final bool isResolved;              // Resolution status
  final String? rejectionReason;      // If rejected
}

// Helper methods
bool isLikedBy(String userId)  // Check if user liked
Map<String, dynamic> toMap()   // Serialize
Report.fromMap(data)           // Deserialize
```

### 2. **Interaction Models**

#### Like Model (`models/like.dart`)
```dart
class Like {
  final String id;                    // Like ID
  final String reportId;              // Which report
  final String userId;                // Who liked
  final DateTime createdAt;           // When liked
}

class LikeCount {
  final String reportId;
  final int count;                    // Total likes
  final bool isLikedByUser;          // Current user's status
}
```

#### Comment Model (`models/comment.dart`)
```dart
class Comment {
  final String id;                    // Comment ID
  final String reportId;              // On which report
  final String userId;                // Author's ID
  final String userName;              // Author's name
  final String? userPhotoUrl;        // Author's avatar
  final String content;               // Comment text
  final DateTime createdAt;
  final List<String> likedBy;        // Users who liked it
  final String? parentCommentId;     // For nested replies
  
  bool isLikedBy(String userId)      // Check if liked
  bool get isReply                   // Is this a reply?
}
```

### 3. **Report Cluster Model** (`models/report_cluster.dart`)

```dart
@HiveType(typeId: 4)
class ReportCluster {
  @HiveField(0)
  final String clusterId;
  
  @HiveField(1)
  final String clusterTitle;         // Generated title
  
  @HiveField(2)
  final List<String> reportIds;     // Reports in cluster
  
  @HiveField(3)
  final double latitude;             // Cluster center
  
  @HiveField(4)
  final double longitude;
  
  @HiveField(5)
  final String category;             // Cluster category
  
  @HiveField(6)
  final Priority priority;           // Highest priority
  
  @HiveField(7)
  final bool isActive;               // Still receiving reports
  
  @HiveField(8)
  final DateTime createdAt;
  
  @HiveField(9)
  final DateTime? lastUpdated;
  
  int get reportCount => reportIds.length;
}
```

---

## 🔌 Services Layer

### 1. **Supabase Service** (`services/supabase_service.dart`)
**Core data access and report management**

**Key Methods:**

#### Fetch Reports (Stream)
```dart
// Get real-time feed of reports
static Stream<List<Report>> getReports({
  int limit = 50,
  String? categoryFilter,
  String? statusFilter,
}) {
  // Query Supabase with filters
  // Return as stream for real-time updates
  // Fallback to mock data if unavailable
}
```

#### Get Single Report
```dart
static Stream<Report?> getReport(String reportId) {
  // Real-time streaming of single report
  // Updates when status/data changes
}
```

#### Create Report
```dart
static Future<String> createReport(
  Report report,
  List<XFile> imageFiles,
) async {
  // 1. Upload images to storage
  // 2. Insert report to database
  // 3. Broadcast via real-time
  // 4. Create notifications
  // 5. Return report ID
}
```

#### Upload Images
```dart
static Future<List<String>> uploadImages(
  List<dynamic> imageFiles,
  String basePath,
) async {
  // Convert to bytes
  // Upload to Supabase Storage
  // Return public URLs
}
```

### 2. **Realtime Service** (`services/realtime_service.dart`)
**Real-time event streaming**

**Streaming Channels:**

#### Reports Channel
```dart
// Listen to new reports
RealtimeService.newReportStream.listen((report) {
  // Update UI instantly
  // Add to feed
});

// Listen to report updates
RealtimeService.reportUpdateStream.listen((report) {
  // Refresh that report's card
  // Update detail view
});
```

#### Comments Channel
```dart
// Real-time comment additions
RealtimeService.newCommentStream.listen((comment) {
  // Add to comments list
  // Update comment count
});
```

#### Notifications Channel
```dart
// Push notifications
RealtimeService.notificationStream.listen((notification) {
  // Show notification badge
  // Update count
});
```

**Implementation:**
```dart
static Future<void> initialize() async {
  await _setupReportsSubscription();      // PostgreSQL listen
  await _setupCommentsSubscription();
  await _setupNotificationsSubscription();
}

// Uses Supabase Realtime Channels
// PostgresChangeEvent.insert/update/delete
// Automatic reconnection on disconnect
```

### 3. **Interaction Service** (`services/interaction_service.dart`)
**Likes and comments management**

#### Like Operations
```dart
// Toggle like for report
static Future<bool> toggleLike(String reportId) async {
  // Check if already liked
  // If yes → delete like
  // If no → create like
  // Broadcast real-time update
  // Return new state
}

// Get like count
static Future<LikeCount> getLikeCount(String reportId) async {
  // Query total likes
  // Check current user's status
  // Return LikeCount object
}

// Stream of likes
static Stream<Map<String, LikeCount>> get likesStream
```

#### Comment Operations
```dart
// Add comment
static Future<Comment> addComment(
  String reportId,
  String content,
) async {
  // Create comment record
  // Update comments_count
  // Broadcast real-time
  // Return comment object
}

// Get comments for report
static Future<List<Comment>> getComments(String reportId) async {
  // Fetch all comments
  // Sort by date
  // Include nested replies
}

// Stream comments
static Stream<List<Comment>> getCommentsStream(String reportId)
```

**Real-Time Subscriptions:**
```dart
// Likes table changes
supabase.channel('interactions')
  .onPostgresChanges(
    event: PostgresChangeEvent.all,
    table: 'likes',
    callback: (payload) {
      _refreshLikeCount(payload.newRecord['report_id']);
    }
  )

// Comments table changes
  .onPostgresChanges(
    event: PostgresChangeEvent.all,
    table: 'comments',
    callback: (payload) {
      _refreshComments(payload.newRecord['report_id']);
    }
  )
```

### 4. **Enhanced Report Service** (`services/enhanced_report_service.dart`)
**Report creation with online-first approach**

**Key Feature: Online-First Strategy**

```dart
// STRATEGY: Try Supabase first, offline as fallback
static Future<bool> createReport({
  required String title,
  required String description,
  required String category,
  required String priority,
  ...
}) async {
  try {
    // Step 1: ONLINE - Upload to Supabase immediately
    await Supabase.instance.client.from('reports').insert({
      'user_id': userId,
      'title': title,
      'description': description,
      'category': category,        // ← Maps to department!
      'priority': priority.toLowerCase(),
      'status': 'pending',
      'latitude': location?['lat'] ?? 0.0,
      'longitude': location?['lng'] ?? 0.0,
      'address': address ?? '',
      'image_urls': [imagePath] ?? [],
    });
    
    print('✅ Report uploaded to Supabase: $title');
    print('🔔 Department will be notified automatically!');
    return true;
    
  } catch (e) {
    // Step 2: FALLBACK - Save offline if no internet
    print('⚠️ Supabase upload failed: $e');
    print('💾 Saving to offline storage as backup...');
    
    final offlineReport = OfflineReport(
      reportId: reportId,
      title: title,
      category: category,
      userId: userId,
      ...
      syncStatus: SyncStatus.pending,
    );
    
    await OfflineStorageService.saveOfflineReport(offlineReport);
    await BackgroundSyncService.syncNow();
    
    print('📲 Offline report queued for sync');
    return true;
  }
}
```

**Impact:**
| Scenario | Before | After |
|----------|--------|-------|
| Create report online | ❓ Doesn't appear in feed | ✅ Instant in feed |
| Feed queries | Shows nothing | Shows report immediately |
| Department notification | No notification | Auto-notified |
| Other users | Can't see | See instantly |

### 5. **Clustering Service** (`services/clustering_service.dart`)
**Intelligent report clustering**

```dart
class ClusteringService {
  // Initialize clustering storage
  Future<void> initialize() async {
    // Setup Hive box for clusters
    // Load existing clusters
  }

  // Process new report
  Future<ReportCluster?> processNewReport(Report report) async {
    // Find similar clusters
    // If match → add to cluster
    // If no match → create new cluster
  }

  // Calculate similarity
  Future<double> calculateSimilarity(
    Report report,
    ReportCluster cluster
  ) async {
    // Location proximity (0.5km radius)
    // Category match (exact)
    // Text similarity (NLP analysis)
    // Priority alignment
    // Return similarity score (0.0-1.0)
  }

  // Cluster operations
  Future<void> addReportToCluster(ReportCluster cluster, Report report)
  Future<ReportCluster> createNewCluster(Report report)
  Future<List<ReportCluster>> getAllClusters()
  Future<void> updateClusterTitle(String clusterId, String newTitle)
}
```

---

## 🗄️ Database Schema

### Reports Table
```sql
CREATE TABLE public.reports (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES auth.users(id),
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    category TEXT NOT NULL,            -- Maps to department names
    status TEXT DEFAULT 'pending',     -- pending|in_progress|resolved|rejected
    priority TEXT DEFAULT 'medium',    -- low|medium|high|critical|emergency
    latitude FLOAT,                    -- For geo-fencing
    longitude FLOAT,
    address TEXT,
    image_urls TEXT[],                 -- Multiple images
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ,
    resolved_at TIMESTAMPTZ,
    assigned_to UUID REFERENCES auth.users(id),
    votes_count INTEGER DEFAULT 0,     -- Upvotes
    views_count INTEGER DEFAULT 0      -- View tracking
);

CREATE INDEX idx_reports_category ON reports(category);
CREATE INDEX idx_reports_status ON reports(status);
CREATE INDEX idx_reports_created_at ON reports(created_at DESC);
CREATE INDEX idx_reports_location ON reports(latitude, longitude);
```

### Likes Table
```sql
CREATE TABLE IF NOT EXISTS likes (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  report_id UUID NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(report_id, user_id)          -- Prevent duplicate likes
);

CREATE INDEX idx_likes_report_id ON likes(report_id);
CREATE INDEX idx_likes_user_id ON likes(user_id);
```

### Comments Table
```sql
CREATE TABLE IF NOT EXISTS comments (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  report_id UUID NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  parent_comment_id UUID REFERENCES comments(id) ON DELETE CASCADE,  -- For replies
  liked_by UUID[] DEFAULT '{}'        -- Who liked this comment
);

CREATE INDEX idx_comments_report_id ON comments(report_id);
CREATE INDEX idx_comments_user_id ON comments(user_id);
CREATE INDEX idx_comments_parent_id ON comments(parent_comment_id);
```

### Helper Views
```sql
-- Like counts per report
CREATE VIEW report_like_counts AS
SELECT 
  r.id AS report_id,
  COALESCE(l.like_count, 0) AS like_count
FROM reports r
LEFT JOIN (
  SELECT report_id, COUNT(*) AS like_count
  FROM likes
  GROUP BY report_id
) l ON r.id = l.report_id;

-- Comment counts per report
CREATE VIEW report_comment_counts AS
SELECT 
  r.id AS report_id,
  COALESCE(c.comment_count, 0) AS comment_count
FROM reports r
LEFT JOIN (
  SELECT report_id, COUNT(*) AS comment_count
  FROM comments
  WHERE parent_comment_id IS NULL  -- Only top-level
  GROUP BY report_id
) c ON r.id = c.report_id;
```

---

## 🔐 Row-Level Security (RLS)

### Reports Table Policies
```sql
-- Everyone can view all reports (public feed)
CREATE POLICY "Reports are viewable by everyone"
  ON reports FOR SELECT USING (true);

-- Users can create reports
CREATE POLICY "Users can create reports"
  ON reports FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Users can update their own reports
CREATE POLICY "Users can update own reports"
  ON reports FOR UPDATE USING (auth.uid() = user_id);

-- Department admins can update assigned reports
CREATE POLICY "Admins can update assigned reports"
  ON reports FOR UPDATE USING (
    auth.uid() IN (
      SELECT user_id FROM department_admins 
      WHERE department = reports.category
    )
  );
```

### Likes Policies
```sql
-- Everyone can view likes
CREATE POLICY "Users can view all likes"
  ON likes FOR SELECT USING (true);

-- Users can like
CREATE POLICY "Users can insert their own likes"
  ON likes FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Users can unlike
CREATE POLICY "Users can delete their own likes"
  ON likes FOR DELETE USING (auth.uid() = user_id);
```

### Comments Policies
```sql
-- Everyone can view comments
CREATE POLICY "Users can view all comments"
  ON comments FOR SELECT USING (true);

-- Users can comment
CREATE POLICY "Users can insert comments"
  ON comments FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Users can edit own comments
CREATE POLICY "Users can update their own comments"
  ON comments FOR UPDATE USING (auth.uid() = user_id);

-- Users can delete own comments
CREATE POLICY "Users can delete their own comments"
  ON comments FOR DELETE USING (auth.uid() = user_id);
```

---

## 📱 Feed Workflow

### User Flow Diagram
```
USER INTERFACE
│
├─ [Create Report]
│  ├─ Capture image
│  ├─ AI Analysis → Auto-fill category/priority
│  ├─ Submit
│  └─ Enhanced Service
│     ├─ Try: Upload to Supabase
│     │  └─ Success → Feed updates instantly ✅
│     └─ Catch: Save offline
│        └─ Queue for sync
│
├─ [View Feed]
│  ├─ Supabase Service
│  │  └─ Stream<List<Report>> getReports()
│  ├─ Real-time Channel
│  │  ├─ New reports insert
│  │  └─ Status updates
│  └─ Display
│     ├─ Report cards
│     ├─ Filter/search
│     └─ Clustering view
│
├─ [Interact with Report]
│  ├─ [Like]
│  │  ├─ Interaction Service
│  │  ├─ Insert/delete from likes table
│  │  ├─ Real-time update
│  │  └─ Card refreshes
│  │
│  ├─ [Comment]
│  │  ├─ Interaction Service
│  │  ├─ Insert into comments table
│  │  ├─ Real-time stream
│  │  └─ Comments list updates
│  │
│  └─ [Share]
│     └─ Share Service → External share
│
├─ [View Details]
│  ├─ Report Detail Screen
│  ├─ Supabase Service
│  │  └─ Stream<Report?> getReport(id)
│  ├─ Interaction Service
│  │  ├─ Like count
│  │  ├─ Comments list
│  │  └─ Real-time streams
│  └─ Display
│     ├─ Full images
│     ├─ Status timeline
│     ├─ Comments section
│     └─ Recent updates
│
└─ [Department View]
   ├─ Filter by assigned category
   ├─ Priority-based view
   └─ Status management
```

---

## ⚡ Real-Time Data Flow

### Example: New Report Creation

```
User submits: "Pothole on Main St"
    │
    ▼
EnhancedReportService.createReport()
    │
    ├─ [Online Path] ✅
    │  ├─ Upload images to Storage
    │  ├─ Insert into `reports` table
    │  │  CREATE_AT: NOW()
    │  │  category: "Traffic" ← Triggers notification
    │  │  status: "pending"
    │  │  priority: "high"
    │  │
    │  ├─ PostgreSQL Trigger Fires
    │  │  └─ Create notifications for dept admins
    │  │
    │  ├─ Supabase Realtime PostgresChangeEvent.INSERT
    │  │  ├─ Broadcast via newReportStream
    │  │  └─ All connected clients receive update
    │  │
    │  └─ Connected Users' Feeds
    │     ├─ ReportsFeedScreen stream updates
    │     ├─ AllReportsFeedScreen gets new report
    │     ├─ UI rebuilds
    │     └─ Report card appears at top ✨
    │
    ├─ [Offline Path] (No internet)
    │  ├─ Save to Hive (local storage)
    │  ├─ Queue for sync: syncStatus = "pending"
    │  └─ Later: BackgroundSyncService
    │     └─ When online → Upload and follow online path
    │
    ▼
[Real-time propagation complete]
```

### Example: User Likes Report

```
User taps ❤️ on report
    │
    ▼
ReportCardWidget.onLike()
    │
    ▼
InteractionService.toggleLike(reportId)
    │
    ├─ Check existing like
    │  SELECT * FROM likes 
    │  WHERE report_id = ? AND user_id = ?
    │
    ├─ No like exists → INSERT
    │  INSERT INTO likes (report_id, user_id, created_at)
    │  VALUES (?, ?, NOW())
    │
    ├─ PostgresChangeEvent.INSERT on likes table
    │
    ├─ Supabase Realtime Channel broadcasts
    │  └─ _refreshLikeCount(reportId)
    │
    ├─ Connected clients receive update
    │  ├─ Like count increments
    │  ├─ UI updates immediately
    │  └─ Button shows filled heart ❤️
    │
    ▼
[Update completes in ~50-200ms]
```

---

## 🎯 Key Features

### 1. **Social Interactions**
- ❤️ **Like System** - Track engagement
- 💬 **Comments** - Community discussion
- 🔗 **Nested Replies** - Thread conversations
- ↗️ **Share** - Spread awareness

### 2. **Intelligent Clustering**
- 📍 **Location-based** - 500m radius
- 🏷️ **Category matching** - Same type issues
- 📝 **Text similarity** - Similar descriptions
- 🎯 **Priority aggregation** - Highest priority shown

### 3. **Real-Time Updates**
- 📡 **Live streaming** - Instant report display
- 🔔 **Push notifications** - Department alerts
- ⚡ **Instant UI refresh** - No polling
- 📊 **Auto-updating metrics** - Live counts

### 4. **Offline Support**
- 💾 **Local storage** - Create offline
- 🔄 **Auto-sync** - Sync when online
- ⏳ **Queue management** - Track pending
- ✅ **Confirmation** - Sync status updates

### 5. **Search & Filter**
- 🔍 **Full-text search** - Search by title/description
- 🏷️ **Category filter** - Infrastructure, Water, etc.
- 📌 **Status filter** - Pending, In-Progress, Resolved
- 📊 **Clustering view** - Grouped by similarity

---

## 🔄 Sync Architecture

### Background Sync Service
```
┌──────────────────────────────────┐
│ Background Sync Service          │
├──────────────────────────────────┤
│                                  │
│ 1. Check pending reports         │
│    └─ OfflineStorageService     │
│       .getPendingReports()       │
│                                  │
│ 2. For each pending:             │
│    ├─ Upload images             │
│    ├─ Insert to Supabase         │
│    ├─ Update sync status         │
│    └─ Remove from pending        │
│                                  │
│ 3. Handle failures               │
│    ├─ Retry on network error     │
│    ├─ Keep in pending            │
│    └─ Notify user                │
│                                  │
│ 4. Repeat on intervals:          │
│    ├─ When online detected       │
│    ├─ Every 30 minutes           │
│    └─ On app launch              │
│                                  │
└──────────────────────────────────┘
```

---

## 📊 Feed Statistics

### Available Metrics
```dart
// Per Report
- votes_count       // Upvotes received
- views_count       // Times viewed
- comments_count    // Total comments
- likes_count       // (via view: report_like_counts)

// Engagement
- Like rate         // Likes / views
- Comment rate      // Comments / views
- Share rate        // Shares (tracked via analytics)

// Clustering
- cluster_size      // Reports in cluster
- similarity_score  // Match percentage
- cluster_age       // Time since creation
```

### Dashboard Stats (Real-time)
```dart
// Triggers automatic updates
- New reports today
- Pending vs resolved
- Department-wise distribution
- Priority distribution
- Engagement metrics
```

---

## 🛡️ Error Handling

### Network Errors
```dart
// Failed upload
✗ Network error → Save offline → Queue for sync

// Failed fetch
✗ API error → Show cached data → Retry

// Failed like/comment
✗ Interaction error → Optimistic UI rollback
```

### Data Validation
```dart
// Report creation
✓ Title length: 5-256 chars
✓ Description length: 10-5000 chars
✓ Category: Must match enum
✓ Priority: Must match enum
✓ Location: Valid lat/long

// Comments
✓ Content: 1-500 chars
✓ Not spam: Cooldown between posts
```

### Fallback Strategies
```
Supabase unavailable?
└─ Use mock data service
   └─ Sample reports
   └─ Demo interactions

Network offline?
└─ Load cached data
└─ Enable offline mode
└─ Queue for sync later

Database error?
└─ Roll back UI state
└─ Show error message
└─ Suggest retry
```

---

## 🚀 Performance Optimizations

### Database Performance
```sql
-- Strategic Indexes
CREATE INDEX idx_reports_category ON reports(category);
CREATE INDEX idx_reports_created_at ON reports(created_at DESC);
CREATE INDEX idx_reports_status ON reports(status);
CREATE INDEX idx_likes_report_id ON likes(report_id);
CREATE INDEX idx_comments_report_id ON comments(report_id);

-- Query Hints
SELECT * FROM reports 
ORDER BY created_at DESC 
LIMIT 50;  -- Pagination

SELECT report_id, COUNT(*) as like_count
FROM likes
GROUP BY report_id;  -- Aggregation
```

### UI Performance
```dart
// Image caching
CachedNetworkImage(
  imageUrl: url,
  cacheManager: customCacheManager,  // Custom TTL
)

// Pagination
StreamBuilder<List<Report>>(
  stream: SupabaseService.getReports(limit: 50),
  // Only load what's visible
)

// Lazy loading
// Load details only when tapped
// Comments load on demand
```

### Network Optimization
```dart
// Batch operations
// Upload 5 reports once → Not one at a time

// Compression
// Images optimized before upload
// Payloads gzipped

// Caching headers
// 304 Not Modified responses
// ETag validation
```

---

## 🔍 Debugging & Testing

### Diagnostic Methods

#### View Feed Stream
```dart
// Monitor real-time stream
SupabaseService.getReports().listen((reports) {
  print('📊 Feed updated with ${reports.length} reports');
  for (final report in reports) {
    print('  • ${report.title} - ${report.category}');
  }
});
```

#### Check Likes
```dart
// Verify like system
InteractionService.getLikeCount(reportId).then((count) {
  print('❤️ Like count: ${count.count}');
  print('📌 User liked: ${count.isLikedByUser}');
});
```

#### Monitor Clustering
```dart
// Check clustering status
final clusters = await ClusteringService.instance.getClusters();
for (final cluster in clusters) {
  print('🧠 ${cluster.clusterTitle}: ${cluster.reportCount} reports');
}
```

### Common Issues & Solutions

| Issue | Symptom | Solution |
|-------|---------|----------|
| **Feed shows nothing** | Empty list, no loading | Check Supabase connection, verify RLS policies, check sample data |
| **Offline reports not syncing** | Reports in "My Reports" but not feed | Run BackgroundSyncService.syncNow(), check internet connection |
| **Likes not updating** | Like count doesn't change | Verify likes table exists, check RLS policies, check user authentication |
| **Comments missing** | Comments don't appear | Verify comments table, check user_id in auth, refresh stream |
| **Images not loading** | Broken image icons | Verify Storage bucket permissions, check image URLs, check CDN cache |
| **Clustering not working** | Reports not grouped | Verify Hive box initialized, check similarity threshold, see report locations |

---

## 📝 Summary

The **CivicVoice Feed System** is a comprehensive real-time civic engagement platform featuring:

✅ **Real-Time Streaming** - Instant updates via Supabase Realtime  
✅ **Social Interactions** - Likes, comments, replies, shares  
✅ **Intelligent Clustering** - Automatic issue grouping  
✅ **Offline Support** - Works without internet, syncs later  
✅ **Advanced Filtering** - Search, status, category filters  
✅ **Department Integration** - Auto-routes to relevant admins  
✅ **Performance** - Optimized queries, caching, pagination  
✅ **Security** - RLS policies, user authentication  

**Data Flow:**
```
Create Report → Supabase (or offline) → Real-time broadcast → Feed updates
                          ↓
                    Like/Comment → Database → Real-time → UI refreshes
                          ↓
                    View Details → Stream single report → Full interaction
```

This architecture ensures **scalable**, **responsive**, and **engaging** civic engagement experience! 🎉

---

## 📚 File Reference

| File | Purpose |
|------|---------|
| `reports_feed_screen.dart` | Main feed UI |
| `report_card.dart` | Individual report display |
| `report_detail_screen.dart` | Detailed view |
| `supabase_service.dart` | Data access |
| `realtime_service.dart` | Real-time streaming |
| `interaction_service.dart` | Likes/comments |
| `clustering_service.dart` | Report clustering |
| `enhanced_report_service.dart` | Report creation |
| `supabase_interactions_schema.sql` | DB schema |
| `report.dart` | Report model |
| `like.dart` | Like model |
| `comment.dart` | Comment model |
| `report_cluster.dart` | Cluster model |

