# 🏛️ Civic Voice - Complete Workflow Diagram

## 📋 Project Overview
**Civic Voice** is a comprehensive citizen engagement platform that enables residents to report civic issues, track their resolution, and participate in community governance. The system supports multiple user roles and provides real-time interactions.

---

## 🗺️ Complete System Architecture

```mermaid
graph TB
    %% User Entry Points
    subgraph "🚪 Entry Points"
        A[App Launch] --> B{Authentication Status}
        B -->|Authenticated| C[Home Dashboard]
        B -->|Not Authenticated| D[Login/Register Screen]
    end

    %% Authentication Flow
    subgraph "🔐 Authentication System"
        D --> E[User Login]
        D --> F[User Registration]
        D --> G[Admin Login]
        D --> H[Guest/Anonymous Access]
        
        E --> I{Supabase Auth}
        F --> I
        G --> J{Admin Role Check}
        H --> K[Limited Features]
        
        I -->|Success| L[Session Persistence]
        I -->|Failure| M[Error Handling]
        L --> N[Auto-Login on Restart]
        
        J -->|Super Admin| O[Super Admin Dashboard]
        J -->|Department Admin| P[Department Admin Dashboard]
        J -->|Regular User| Q[Unauthorized Access]
    end

    %% Main User Journey
    subgraph "👤 User Dashboard & Navigation"
        C --> R[Bottom Navigation]
        R --> S[📊 Reports Feed]
        R --> T[🗺️ Maps View]
        R --> U[➕ Create Report]
        R --> V[🔔 Notifications]
        R --> W[👤 Profile]
    end

    %% Report Creation Workflow
    subgraph "📝 Report Creation Flow"
        U --> X[Report Form]
        X --> Y[📸 Photo Capture]
        X --> Z[📍 Location Detection]
        X --> AA[🤖 AI Auto-fill]
        X --> AB[Category Selection]
        X --> AC[Priority Setting]
        
        Y --> AD[Image Processing]
        Z --> AE[GPS Coordinates]
        AA --> AF[AI Description]
        
        AD --> AG[Submit Report]
        AE --> AG
        AF --> AG
        AB --> AG
        AC --> AG
        
        AG --> AH{Validation}
        AH -->|Valid| AI[Supabase Database]
        AH -->|Invalid| AJ[Error Display]
        
        AI --> AK[Real-time Broadcast]
        AK --> AL[Department Notification]
        AK --> AM[Community Feed Update]
    end

    %% Reports Feed & Interaction
    subgraph "📊 Social Feed System"
        S --> AN[Reports List View]
        AN --> AO[Report Cards Display]
        AO --> AP[👍 Like/Unlike]
        AO --> AQ[💬 Comments]
        AO --> AR[📤 Share]
        AO --> AS[👁️ View Details]
        
        AP --> AT[Like Counter Update]
        AQ --> AU[Comment Thread]
        AR --> AV[Share Options]
        AS --> AW[Report Detail Screen]
        
        AU --> AX[Real-time Comments]
        AW --> AY[Full Report View]
        AY --> AZ[Status Updates]
        AY --> BA[Progress Tracking]
    end

    %% Maps Integration
    subgraph "🗺️ Geospatial Features"
        T --> BB[OpenStreetMap View]
        BB --> BC[Report Markers]
        BC --> BD[Cluster by Location]
        BC --> BE[Filter by Distance]
        BC --> BF[Category Filtering]
        
        BD --> BG[10km Radius Filter]
        BE --> BH[Location-based Search]
        BF --> BI[Visual Category Icons]
        
        BG --> BJ[Nearby Reports]
        BH --> BK[Distance Calculation]
        BI --> BL[Map Legend]
    end

    %% Admin Workflows
    subgraph "🛡️ Admin Management System"
        O --> BM[Super Admin Panel]
        P --> BN[Department Admin Panel]
        
        %% Super Admin Features
        BM --> BO[User Management]
        BM --> BP[Admin Approval]
        BM --> BQ[System Analytics]
        BM --> BR[Department Oversight]
        
        BO --> BS[User Roles & Permissions]
        BP --> BT[Admin Registration Approval]
        BQ --> BU[Global Statistics]
        BR --> BV[Department Performance]
        
        %% Department Admin Features
        BN --> BW[Report Management]
        BN --> BX[Team Coordination]
        BN --> BY[Local Analytics]
        BN --> BZ[Status Updates]
        
        BW --> CA[Report Assignment]
        BW --> CB[Status Management]
        BX --> CC[Team Member Access]
        BY --> CD[Department Metrics]
        BZ --> CE[Progress Updates]
    end

    %% Real-time System
    subgraph "⚡ Real-time Features"
        CF[Supabase Real-time] --> CG[Report Updates]
        CF --> CH[New Comments]
        CF --> CI[Status Changes]
        CF --> CJ[Like Updates]
        
        CG --> CK[Live Feed Updates]
        CH --> CL[Comment Notifications]
        CI --> CM[Progress Notifications]
        CJ --> CN[Interaction Updates]
        
        CK --> CO[Auto-refresh UI]
        CL --> CP[Push Notifications]
        CM --> CQ[User Notifications]
        CN --> CR[Live Counters]
    end

    %% Gamification System
    subgraph "🎮 Gamification & Rewards"
        CS[User Actions] --> CT[Points System]
        CT --> CU[Report Submission +10]
        CT --> CV[Comment +2]
        CT --> CW[Like +1]
        CT --> CX[Resolution +15]
        
        CU --> CY[Badge Eligibility]
        CV --> CY
        CW --> CY
        CX --> CY
        
        CY --> CZ[Badge Awards]
        CZ --> DA[Community Recognition]
        CZ --> DB[Profile Display]
        
        DA --> DC[Leaderboards]
        DB --> DD[Achievement Gallery]
    end

    %% Data Flow & Backend
    subgraph "💾 Backend & Data Management"
        DE[Supabase Backend] --> DF[Authentication]
        DE --> DG[Database (PostgreSQL)]
        DE --> DH[Real-time Subscriptions]
        DE --> DI[File Storage]
        DE --> DJ[Row Level Security]
        
        DF --> DK[User Sessions]
        DG --> DL[Reports Table]
        DG --> DM[Comments Table]
        DG --> DN[Users Table]
        DG --> DO[Likes Table]
        DG --> DP[Admin Tables]
        
        DH --> DQ[Live Updates]
        DI --> DR[Image Storage]
        DJ --> DS[Data Privacy]
    end

    %% Analytics & Reporting
    subgraph "📈 Analytics Dashboard"
        DT[Analytics Engine] --> DU[Report Statistics]
        DT --> DV[User Engagement]
        DT --> DW[Resolution Metrics]
        DT --> DX[Department Performance]
        
        DU --> DY[Categories Analysis]
        DU --> DZ[Geographic Distribution]
        DV --> EA[Active Users]
        DV --> EB[Interaction Rates]
        DW --> EC[Resolution Time]
        DW --> ED[Success Rates]
        DX --> EE[Department Efficiency]
        DX --> EF[Workload Distribution]
    end

    %% Notification System
    subgraph "🔔 Notification Framework"
        EG[Notification Service] --> EH[In-App Notifications]
        EG --> EI[Push Notifications]
        EG --> EJ[Email Notifications]
        
        EH --> EK[Report Status Updates]
        EH --> EL[New Comments]
        EI --> EM[Mobile Push]
        EJ --> EN[Email Digest]
        
        EK --> EO[Status Change Alerts]
        EL --> EP[Comment Replies]
        EM --> EQ[Critical Updates]
        EN --> ER[Weekly Summary]
    end

    %% Mobile & Web Support
    subgraph "📱 Platform Support"
        ES[Flutter App] --> ET[iOS App]
        ES --> EU[Android App]
        ES --> EV[Web Application]
        
        ET --> EW[App Store Distribution]
        EU --> EX[Google Play Distribution]
        EV --> EY[Web Browser Access]
        
        EW --> EZ[iOS Features]
        EX --> FA[Android Features]
        EY --> FB[Responsive Web Design]
    end

    %% Security & Privacy
    subgraph "🔒 Security Framework"
        FC[Security Layer] --> FD[Authentication Security]
        FC --> FE[Data Encryption]
        FC --> FF[API Security]
        FC --> FG[Privacy Controls]
        
        FD --> FH[Session Management]
        FD --> FI[Multi-factor Auth]
        FE --> FJ[Data at Rest]
        FE --> FK[Data in Transit]
        FF --> FL[Rate Limiting]
        FF --> FM[Input Validation]
        FG --> FN[GDPR Compliance]
        FG --> FO[User Data Control]
    end

    %% Integration Points
    subgraph "🔗 External Integrations"
        FP[External APIs] --> FQ[OpenStreetMap]
        FP --> FR[Google Maps (Optional)]
        FP --> FS[OpenAI API]
        FP --> FT[Government APIs]
        
        FQ --> FU[Map Rendering]
        FR --> FV[Enhanced Mapping]
        FS --> FW[AI-powered Features]
        FT --> FX[Official Integration]
    end

    %% Performance & Optimization
    subgraph "⚡ Performance Optimization"
        FY[Performance Layer] --> FZ[Caching Strategy]
        FY --> GA[Image Optimization]
        FY --> GB[Database Indexing]
        FY --> GC[Real-time Optimization]
        
        FZ --> GD[Memory Caching]
        FZ --> GE[Network Caching]
        GA --> GF[Image Compression]
        GA --> GG[Lazy Loading]
        GB --> GH[Query Optimization]
        GC --> GI[Efficient Subscriptions]
    end

    %% Offline Features
    subgraph "📱 Offline & Sync System"
        GJ[Offline Mode] --> GK[Local Storage]
        GJ --> GL[Background Sync]
        GJ --> GM[Conflict Resolution]
        GJ --> GN[User Feedback]
        
        GK --> GO[Hive/SQLite Database]
        GK --> GP[Local Image Storage]
        GK --> GQ[Pending Reports Queue]
        
        GL --> GR[Network Detection]
        GL --> GS[Background Service]
        GL --> GT[Priority Sync Queue]
        
        GR --> GU[Online Status Check]
        GS --> GV[WorkManager/Background Service]
        GT --> GW[Emergency Reports First]
        
        GM --> GX[Duplicate Detection]
        GM --> GY[Data Merging]
        GM --> GZ[Conflict Resolution UI]
        
        GN --> HA[Pending Reports Section]
        GN --> HB[Sync Status Indicators]
        GN --> HC[Retry Mechanisms]
        GN --> HD[Success Notifications]
        
        GO --> HE[Report Storage]
        GP --> HF[Image Compression]
        GQ --> HG[Sync Status Tracking]
        
        HE --> HH[sync_status: pending]
        HF --> HI[Optimized Local Storage]
        HG --> HJ[Priority Queue Management]
    end

    %% Styling
    classDef userFlow fill:#e1f5fe,stroke:#01579b,stroke-width:2px
    classDef adminFlow fill:#f3e5f5,stroke:#4a148c,stroke-width:2px
    classDef systemFlow fill:#e8f5e8,stroke:#1b5e20,stroke-width:2px
    classDef dataFlow fill:#fff3e0,stroke:#e65100,stroke-width:2px
    classDef offlineFlow fill:#f1f8e9,stroke:#33691e,stroke-width:2px
    
    class A,B,C,D,E,F,G,H userFlow
    class O,P,BM,BN,BO,BP,BQ,BR adminFlow
    class CF,CG,CH,CI,CJ systemFlow
    class DE,DF,DG,DH,DI dataFlow
    class GJ,GK,GL,GM,GN,GO,GP,GQ offlineFlow
```

---

## 🎯 User Journey Workflows

### 1. **👤 Regular User Journey**
```
App Launch → Authentication Check → Login/Register → Home Dashboard
    ↓
Bottom Navigation: [Reports Feed | Maps | Create Report | Notifications | Profile]
    ↓
Create Report → Form Fill → Photo/Location → AI Assistance → Submit
    ↓
Browse Feed → Like/Comment/Share → View Details → Track Progress
    ↓
Maps View → Filter by Location → Explore Nearby Issues
    ↓
Notifications → Status Updates → Comment Replies → System Alerts
    ↓
Profile → Points/Badges → Report History → Settings
```

### 2. **🛡️ Admin User Journey**
```
Admin Login → Role Verification → Admin Dashboard
    ↓
Super Admin: [User Management | Admin Approval | System Analytics | Department Oversight]
Department Admin: [Report Management | Team Coordination | Local Analytics | Status Updates]
    ↓
Report Assignment → Status Management → Progress Tracking → Resolution
    ↓
Team Coordination → Access Control → Performance Monitoring
    ↓
Analytics Review → Department Metrics → System Health → Decision Making
```

### 3. **📱 Guest User Journey**
```
App Launch → Guest Access → Limited Features
    ↓
Browse Reports (Read-only) → View Map → Basic Information
    ↓
Registration Prompt → Account Creation → Full Access
```

---

## 🔄 Data Flow Architecture

### **📊 Report Lifecycle**
```
Creation → Validation → Storage → Broadcasting → Assignment → Processing → Resolution → Archive
    ↓
Real-time Updates: Status Changes → Progress Tracking → User Notifications → Analytics Update
```

### **💬 Social Interaction Flow**
```
User Action (Like/Comment) → Validation → Database Update → Real-time Broadcast → UI Update → Notification
```

### **🔔 Notification Pipeline**
```
Event Trigger → Notification Service → User Preferences → Delivery Method → Confirmation → Analytics
```

---

## 🏗️ Technical Architecture

### **Frontend (Flutter)**
- **Screens**: 20+ screens for user, admin, and guest flows
- **Widgets**: Reusable components with glassmorphism design
- **State Management**: Provider pattern for complex state
- **Real-time**: Stream-based updates via Supabase

### **Backend (Supabase)**
- **Authentication**: Email/password with session persistence
- **Database**: PostgreSQL with Row Level Security
- **Real-time**: WebSocket subscriptions for live updates
- **Storage**: Image and file management
- **Functions**: Custom business logic

### **Key Services**
- **AuthService**: Comprehensive authentication management
- **SupabaseService**: Database operations and real-time features
- **RealtimeService**: Live update broadcasting
- **InteractionService**: Social features (likes, comments)
- **LocationService**: GPS and mapping functionality
- **NotificationService**: Push and in-app notifications

---

## 🎯 Feature Highlights

### **🔐 Authentication System**
- Multi-role support (User, Department Admin, Super Admin)
- Session persistence with backup mechanisms
- Real-time admin verification
- Guest access for public viewing

### **📝 Report Management**
- AI-powered auto-fill for descriptions
- Photo capture with automatic compression
- GPS location with address resolution
- Category and priority classification
- Real-time status tracking

### **🗺️ Geospatial Features**
- OpenStreetMap integration
- 10km radius filtering
- Location-based clustering
- Distance calculations
- Interactive markers

### **💬 Social Features**
- Like/unlike functionality
- Threaded comments system
- Share reports via multiple channels
- Real-time interaction updates

### **🎮 Gamification**
- Points system for user engagement
- Badge achievements
- Community leaderboards
- Recognition system

### **📊 Analytics Dashboard**
- Real-time metrics and KPIs
- Department performance tracking
- User engagement analytics
- Geographic distribution analysis

### **📱 Offline Features & Sync System**
- **Local Storage**: Hive/SQLite for offline report storage
- **Background Sync**: Automatic sync when connection is restored
- **Conflict Resolution**: Smart merging and duplicate detection
- **Priority Queue**: Emergency reports synced first
- **User Feedback**: Pending reports status and retry mechanisms
- **Image Optimization**: Compressed local storage for offline images

---

## 📱 Offline Feature Implementation

### **🔄 Offline Workflow**
```
Network Lost → Offline Mode Activated → Local Storage Active
    ↓
Report Creation → Save to Local Database → Mark as sync_status: pending
    ↓
Image Capture → Compress & Store Locally → Link to Report
    ↓
User Actions → Queue in Priority Order → Emergency Reports First
    ↓
Network Restored → Background Sync Triggered → Upload to Supabase
    ↓
Conflict Check → Merge if Duplicate → Update sync_status: synced
    ↓
User Notification → Success Confirmation → Remove from Pending Queue
```

### **💾 Local Storage Architecture**
```
Local Database (Hive/SQLite)
├── reports_offline
│   ├── id (local UUID)
│   ├── sync_status (pending/syncing/synced/failed)
│   ├── priority_level (emergency/high/medium/low)
│   ├── created_at_local
│   ├── retry_count
│   └── report_data (full report JSON)
├── images_offline
│   ├── local_path
│   ├── compressed_size
│   ├── linked_report_id
│   └── upload_status
└── user_actions_offline
    ├── action_type (like/comment/share)
    ├── target_id
    ├── action_data
    └── sync_status
```

### **🚀 Background Sync Process**
```dart
// Background Sync Service Implementation
class OfflineSyncService {
  static Future<void> startBackgroundSync() async {
    // 1. Check network connectivity
    final hasConnection = await NetworkHelper.hasInternetConnection();
    if (!hasConnection) return;
    
    // 2. Get pending reports ordered by priority
    final pendingReports = await LocalStorage.getPendingReports(
      orderBy: Priority.emergency,
    );
    
    // 3. Sync each report with conflict handling
    for (final report in pendingReports) {
      try {
        await _syncReport(report);
      } catch (e) {
        await _handleSyncError(report, e);
      }
    }
    
    // 4. Sync pending user actions
    await _syncUserActions();
    
    // 5. Update UI and notify user
    await _notifyUserOfSyncStatus();
  }
  
  static Future<void> _syncReport(OfflineReport report) async {
    // Check for duplicates in Supabase
    final existingReport = await SupabaseService.findSimilarReport(
      location: report.location,
      description: report.description,
      timeWindow: Duration(hours: 24),
    );
    
    if (existingReport != null) {
      // Merge with existing report
      await _mergeReports(existingReport, report);
    } else {
      // Create new report
      await SupabaseService.createReport(report.toReport());
    }
    
    // Update local status
    await LocalStorage.updateReportStatus(
      report.id, 
      SyncStatus.synced,
    );
  }
}
```

### **⚡ Smart Conflict Resolution**
```
Conflict Detection:
├── Location Match (within 100m radius)
├── Description Similarity (>80% match using fuzzy logic)
├── Time Window (within 24 hours)
└── Category Match

Resolution Strategy:
├── Same User → Update existing report with new data
├── Different User → Merge as additional evidence
├── Emergency Reports → Always create new (no merging)
└── Duplicate Prevention → Show user existing report option
```

### **📊 User Experience Features**

#### **Pending Reports Interface**
```
Profile → Pending Reports Section
├── 📤 Reports Waiting to Sync (3)
│   ├── 🚨 Emergency: Road Accident [Retrying...]
│   ├── 🔧 Infrastructure: Broken Pipe [Pending]
│   └── 🚮 Sanitation: Garbage Collection [Failed - Retry]
├── 📊 Sync Statistics
│   ├── Successfully Synced: 15 reports
│   ├── Currently Pending: 3 reports
│   └── Failed (Need Attention): 1 report
└── ⚙️ Sync Settings
    ├── Auto-sync when WiFi available
    ├── Sync over mobile data (emergencies only)
    └── Background sync frequency
```

#### **Offline Indicators**
```
UI Elements:
├── 📶 Connection Status Indicator
├── 📱 "Offline Mode" Banner
├── 🔄 Sync Progress Indicators
├── ⚠️ "Saved Locally" Badges on Reports
└── 📊 Pending Upload Counter
```

### **🔧 Technical Implementation Stack**

#### **Local Storage Options**
```dart
// Option 1: Hive (Recommended for Flutter)
@HiveType(typeId: 0)
class OfflineReport extends HiveObject {
  @HiveField(0)
  String id;
  
  @HiveField(1)
  SyncStatus syncStatus;
  
  @HiveField(2)
  Priority priority;
  
  @HiveField(3)
  Map<String, dynamic> reportData;
  
  @HiveField(4)
  DateTime createdAtLocal;
  
  @HiveField(5)
  int retryCount;
}

// Option 2: SQLite (For complex queries)
class DatabaseHelper {
  static Future<Database> database = _initDatabase();
  
  static Future<Database> _initDatabase() async {
    return openDatabase(
      'civic_voice_offline.db',
      version: 1,
      onCreate: (db, version) {
        return db.execute('''
          CREATE TABLE offline_reports(
            id TEXT PRIMARY KEY,
            sync_status TEXT NOT NULL,
            priority TEXT NOT NULL,
            report_data TEXT NOT NULL,
            created_at_local TEXT NOT NULL,
            retry_count INTEGER DEFAULT 0
          )
        ''');
      },
    );
  }
}
```

#### **Background Services**
```dart
// Using WorkManager for background sync
class BackgroundSyncTask {
  static void initialize() {
    Workmanager().initialize(callbackDispatcher);
    
    // Schedule periodic sync
    Workmanager().registerPeriodicTask(
      "sync-reports",
      "syncOfflineReports",
      frequency: Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
    );
  }
  
  static void callbackDispatcher() {
    Workmanager().executeTask((task, inputData) async {
      switch (task) {
        case "syncOfflineReports":
          await OfflineSyncService.startBackgroundSync();
          return Future.value(true);
      }
      return Future.value(false);
    });
  }
}
```

### **🎯 Emergency Report Priority System**
```
Priority Queue System:
1. 🚨 Emergency (Medical, Accidents, Security)
   - Immediate sync attempt when connection available
   - Retry every 30 seconds until successful
   - Push notification to user if sync fails

2. 🔴 High Priority (Infrastructure failures, Safety hazards)
   - Sync within 5 minutes of connection
   - Retry every 2 minutes

3. 🟡 Medium Priority (General maintenance, Quality of life)
   - Sync within 15 minutes of connection
   - Retry every 10 minutes

4. 🟢 Low Priority (Suggestions, Non-urgent improvements)
   - Sync when convenient (background only)
   - Retry every 30 minutes
```

### **📈 Analytics for Offline Usage**
```
Offline Metrics Dashboard:
├── Offline Report Creation Rate
├── Sync Success/Failure Rates
├── Average Time to Sync
├── Most Common Offline Scenarios
├── Geographic Offline Usage Patterns
└── Emergency Report Response Times
```

---

## 🔧 Development Stack

**Frontend**: Flutter (Dart) - Cross-platform mobile and web
**Backend**: Supabase (PostgreSQL + Real-time + Auth + Storage)
**Maps**: OpenStreetMap with Flutter Map
**AI**: OpenAI integration for smart features
**Notifications**: Flutter Local Notifications + Firebase (optional)
**State Management**: Provider pattern
**Design**: Material Design 3 with Glassmorphism
**Security**: Row Level Security (RLS) + JWT tokens

---

This comprehensive workflow diagram represents the complete architecture and user journeys within your Civic Voice application. The system is designed for scalability, real-time interactions, and multi-role access patterns.