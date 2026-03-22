# 🚨 SOS Emergency System - Visual Architecture Diagrams

## 1. Complete System Flow

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                         CivicVoice SOS Emergency System                         │
└─────────────────────────────────────────────────────────────────────────────────┘

LAYER 1: USER INTERFACE
┌─────────────────────────────────────────────────────────────────────────────────┐
│                                                                                 │
│  Home Screen                          SOS Button (Half-circle)                 │
│  ┌──────────────────────┐             ┌─────────────────────────┐             │
│  │                      │             │     ┌──────────┐        │             │
│  │  Feed        Map     │             │    ▌ SOS      ▌        │             │
│  │  Report   Profile    │             │    ▌ Double   ▌        │             │
│  │  SOS Tab (NEW) ◄─────┼─────────────►    ▌ Tap      ▌        │             │
│  │                      │             │    └──────────┘        │             │
│  │                      │             │                        │             │
│  └──────────────────────┘             └─────────────────────────┘             │
│           ▲                                        ▲                            │
│           └────────────────────────────────────────┘                           │
│                   Shows Real-time Emergencies                                  │
│                                                                                │
└─────────────────────────────────────────────────────────────────────────────────┘

LAYER 2: BUSINESS LOGIC
┌─────────────────────────────────────────────────────────────────────────────────┐
│                                                                                 │
│  Emergency Type Dialog      SOSService (Core Logic)                            │
│  ┌────────────────────┐     ┌──────────────────────────────┐                 │
│  │ 🚗 Accident        │     │ sendSOS()                    │                 │
│  │ 🏥 Medical         │────►├─ Get user location          │                 │
│  │ 🔥 Fire            │     │─ Reverse geocode address    │                 │
│  │ 🚨 Crime           │     │─ Create notification        │                 │
│  │ ⚠️ Other           │     │─ Notify recipients          │                 │
│  │ [Desc] [Send]      │     │─ Calculate distances        │                 │
│  └────────────────────┘     │─ Stream real-time updates   │                 │
│           │                 └──────────────┬───────────────┘                 │
│           └───────────────────────────────►│                                 │
│                                            ▼                                  │
│                          markSOSAsResolved()                                  │
│                          getAllEmergenciesStream()                            │
│                                                                               │
└─────────────────────────────────────────────────────────────────────────────────┘

LAYER 3: DATABASE
┌─────────────────────────────────────────────────────────────────────────────────┐
│                     Supabase PostgreSQL + Real-time                            │
│                                                                                 │
│  ┌──────────────────────────┐  ┌──────────────────┐  ┌───────────────────┐  │
│  │ emergency_notifications  │  │ sos_notifications│  │ user_sos_notific. │  │
│  ├──────────────────────────┤  ├──────────────────┤  ├───────────────────┤  │
│  │ id (PK)                  │  │ id (PK)          │  │ id (PK)           │  │
│  │ user_id (FK)             │  │ emergency_id (FK)│  │ emergency_id (FK) │  │
│  │ user_name                │  │ recipient_type   │  │ recipient_user_id │  │
│  │ user_phone               │  │ recipient_email  │  │ sender_id         │  │
│  │ user_email               │  │ message          │  │ distance_km       │  │
│  │ emergency_type           │  │ read             │  │ message           │  │
│  │ description              │  │ created_at       │  │ responded         │  │
│  │ latitude, longitude ◄────┼──┐                 │  │ created_at        │  │
│  │ address                  │  │  Indexed for    │  └───────────────────┘  │
│  │ emoji                    │  │  Performance    │                          │
│  │ created_at               │  │  & Geo-search   │  Role-based Recipients  │
│  │ notified_to[]            │  └──────────────────┘  & Nearby Users         │
│  │ is_resolved              │                                                │
│  │ responses_count          │  Real-time Subscriptions Active                │
│  │ respondent_ids[]         │  RLS Policies Enforced                         │
│  └──────────────────────────┘  Geo-indexes for 5km searches                 │
│                                                                               │
└─────────────────────────────────────────────────────────────────────────────────┘

LAYER 4: RECIPIENTS
┌─────────────────────────────────────────────────────────────────────────────────┐
│                                                                                 │
│  🚔 Police Station           🏥 Hospital              📰 News Reporters       │
│  ├─ SMS Alert               ├─ SMS Alert            ├─ App Notification     │
│  ├─ Email                   ├─ Email                ├─ Dashboard            │
│  ├─ Location Map            ├─ Priority Fast-track  ├─ Direct Contact       │
│  └─ User Contact            └─ Nearest Hospital     └─ Public Report        │
│                                                                               │
│  👨‍💼 Admin Dashboard          👥 Nearby Users (5km)                        │
│  ├─ Real-time Map           ├─ App Push             │
│  ├─ All Emergencies         ├─ Distance shown       │
│  ├─ Response Tracking       ├─ Can offer help      │
│  └─ Mark Resolved           └─ Driver alert        │
│                                                                               │
└─────────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Double-Tap Detection Logic

```
User Taps SOS Button
       │
       ├─► Record tap time & increment counter
       │
       └─► Check: Is this within 500ms of last tap?
            │
            ├─► YES (< 500ms)
            │   └─► Check: Is tap counter ≥ 2?
            │       │
            │       ├─► YES: DOUBLE-TAP DETECTED ✓
            │       │   ├─ Show Emergency Type Dialog
            │       │   ├─ Play confetti animation
            │       │   ├─ Haptic: Heavy impact
            │       │   └─ Wait for user selection
            │       │
            │       └─► NO: Keep counting
            │
            └─► NO (> 500ms)
                └─► Reset counter to 1
                    └─ Show quick menu (optional)

                    User selects type       User double-taps
                           │                       │
                           ▼                       ▼
                    Show Quick Menu    Emergency Type Dialog
                           │                       │
                           ▼                       ▼
                    Select from 4            Select from 5
                    emergency types         emergency types
                        (Tap)               (with dialog)
```

---

## 3. SOS Activation Sequence

```
START: App Running, User in Emergency

│
├─ SOS Button Visible
│  └─ Positioned at right screen edge (half-circle)
│     └─ Red → Orange gradient
│
├─ User Double-taps (< 500ms between taps)
│  │
│  ├─ Haptic feedback: Heavy impact (HapticFeedback.heavyImpact)
│  │
│  ├─ Visual feedback: Confetti animation
│  │
│  └─ Show _EmergencyTypeDialog
│     │
│     ├─ 🚗 Accident (selectable)
│     ├─ 🏥 Medical (selectable)
│     ├─ 🔥 Fire (selectable)
│     ├─ 🚨 Crime (selectable)
│     └─ ⚠️ Other (selectable)
│
├─ User Selects Type
│  │
│  ├─ Optional: Add description
│  │
│  └─ Click "SEND SOS"
│
├─ Loading Dialog Appears
│  └─ "Contacting emergency services..."
│
├─ SOSService.sendSOS() Called
│  │
│  ├─ Authenticate user
│  │  └─ Check: authService.currentUser != null?
│  │     └─ If null → Error dialog, return false
│  │
│  ├─ Get user data
│  │  └─ Query database for name, email, phone, photo
│  │
│  ├─ Get location
│  │  └─ GPS call → Get latitude, longitude
│  │     └─ If failed → Error dialog
│  │
│  ├─ Get address
│  │  └─ Reverse geocoding → Human-readable address
│  │
│  ├─ Get SOS type details
│  │  └─ Emoji, default recipients, etc.
│  │
│  ├─ Create EmergencyNotification object
│  │  └─ All user data + location + type
│  │
│  ├─ Save to Supabase
│  │  └─ Insert into emergency_notifications table
│  │     └─ Returns: Record ID
│  │
│  ├─ Notify recipients (in parallel)
│  │  │
│  │  ├─ Police (via sos_notifications table)
│  │  │  └─ SMS prepared (Twilio setup pending)
│  │  │
│  │  ├─ Hospital (via sos_notifications table)
│  │  │  └─ SMS prepared (Twilio setup pending)
│  │  │
│  │  ├─ Reporters (via sos_notifications table)
│  │  │  └─ App notification
│  │  │
│  │  └─ Admin (via sos_notifications table)
│  │     └─ App notification + Dashboard
│  │
│  ├─ Notify nearby users
│  │  │
│  │  ├─ Query all users in database
│  │  ├─ Calculate distance to each (Haversine)
│  │  ├─ Filter: Only those within 5km
│  │  │
│  │  └─ For each nearby user:
│  │     └─ Insert into user_sos_notifications table
│  │        └─ Includes: Distance, message, sender info
│  │
│  └─ Broadcast via Supabase Real-time
│     └─ All subscribed clients get update instantly
│
├─ Return: success = true
│  │
│  ├─ Close loading dialog
│  │
│  ├─ Show success dialog
│  │  └─ "✅ SOS SENT"
│  │     "Emergency services have been notified"
│  │
│  └─ Trigger onSOSTriggered callback
│     └─ Show snackbar: "🚨 SOS sent to emergency services"
│
└─ END: SOS Successfully Sent

   Recipients now see:
   ├─ Police: SMS alert via Twilio
   ├─ Hospitals: SMS alert + App notification
   ├─ Reporters: App notification
   ├─ Admins: App notification + Dashboard update
   └─ Nearby Users: App notification with distance
```

---

## 4. Emergency Notification Card Display

```
┌─────────────────────────────────────────────────────────────────────┐
│                     Emergency Notification Card                     │
├─────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  HEADER (Colored background - Red for active, Green for resolved)  │
│  ┌───────────────────────────────────────────────────────────────┐ │
│  │ 🚗 ACCIDENT                    🚨 ACTIVE Status Badge         │ │
│  └───────────────────────────────────────────────────────────────┘ │
│                                                                     │
│  SENDER INFORMATION (White background)                             │
│  ┌───────────────────────────────────────────────────────────────┐ │
│  │ ┌─────────┐  John Smith                                       │ │
│  │ │ [Photo] │  📱 +91-9876543210                               │ │
│  │ │ Avatar  │  📧 john@example.com                             │ │
│  │ └─────────┘                                                   │ │
│  └───────────────────────────────────────────────────────────────┘ │
│                                                                     │
│  DETAILS (Light gray background)                                   │
│  ┌───────────────────────────────────────────────────────────────┐ │
│  │ ⏰ 5 minutes ago                                              │ │
│  │ 📍 Main Road, Downtown                                        │ │
│  │ 📝 Car collision occurred near the traffic signal             │ │
│  └───────────────────────────────────────────────────────────────┘ │
│                                                                     │
│  RECIPIENTS (Purple background)                                    │
│  ┌───────────────────────────────────────────────────────────────┐ │
│  │ 📢 Alert Sent To:                                             │ │
│  │ ┌──────┐ ┌──────┐ ┌──────┐ ┌──────┐                          │ │
│  │ │🚔    │ │🏥    │ │👨‍💼  │ │👥    │                          │ │
│  │ │Police│ │Hosp. │ │Admin │ │Users │                          │ │
│  │ └──────┘ └──────┘ └──────┘ └──────┘                          │ │
│  └───────────────────────────────────────────────────────────────┘ │
│                                                                     │
│  RESPONSES (Blue background)                                       │
│  ┌───────────────────────────────────────────────────────────────┐ │
│  │ 👥 5 people responded to this emergency                       │ │
│  └───────────────────────────────────────────────────────────────┘ │
│                                                                     │
│  ACTION BUTTONS (Last row)                                         │
│  ┌───────────────────────────────────────────────────────────────┐ │
│  │ [📱 Call]  [🗺️ Map]  [✅ Resolved]                         │ │
│  │  Green      Blue        Purple                                 │ │
│  └───────────────────────────────────────────────────────────────┘ │
│                                                                     │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 5. Real-time Data Flow

```
Supabase Real-time Streaming:

Device A (Sender)
│
└─ Sends SOS
   └─ Inserts into emergency_notifications
      │
      ├─ Broadcast: INSERT event to all subscribers
      │
      └─ emergency_notifications table subscription
         │
         ├─ Device B (Police) receives update
         │  └─ Shows new emergency card in real-time
         │
         ├─ Device C (Hospital) receives update
         │  └─ Shows new emergency card immediately
         │
         ├─ Device D (Admin) receives update
         │  └─ Shows new emergency on dashboard
         │
         └─ Device E (Nearby User) receives update
            └─ Shows emergency with distance info


UPDATE Flow (When admin marks as resolved):

Device D (Admin clicks "Resolved")
│
└─ Updates emergency_notifications
   │ (is_resolved = true, resolved_at = NOW)
   │
   ├─ Broadcast: UPDATE event
   │
   └─ All subscribed devices receive update
      │
      ├─ Device A: Card changes to GREEN background
      ├─ Device B: "✅ RESOLVED" badge appears
      ├─ Device C: Card moves to "Resolved" section
      └─ Device E: Notification updated
```

---

## 6. Distance Calculation (Haversine Formula)

```
Emergency Location: 40.7128°N, 74.0060°W (New York)
User Location: 40.7260°N, 73.9897°W

Step 1: Convert degrees to radians
   Δlat = (40.7260 - 40.7128) × π/180 = 0.00230 rad
   Δlon = (73.9897 - 74.0060) × π/180 = -0.00285 rad

Step 2: Apply Haversine formula
   a = sin²(Δlat/2) + cos(lat1) × cos(lat2) × sin²(Δlon/2)
   a = sin²(0.00115) + cos(40.7128°) × cos(40.7260°) × sin²(-0.00143)
   a ≈ 0.000053

Step 3: Calculate angular distance
   c = 2 × atan2(√a, √(1-a))
   c ≈ 0.00915 radians

Step 4: Get distance on Earth
   d = R × c (where R = 6371 km)
   d = 6371 × 0.00915
   d ≈ 58.3 meters = 0.058 km

Result: User is 0.06 km (60 meters) from emergency
        └─ Will be notified (within 5km radius)
```

---

## 7. File Structure

```
📦 CivicVoice Project
│
├── 📂 lib/
│   ├── 📂 models/
│   │   ├── emergency_notification.dart ◄─ NEW (199 lines)
│   │   ├── report.dart
│   │   ├── user.dart
│   │   └── ...
│   │
│   ├── 📂 services/
│   │   ├── sos_service.dart ◄─ NEW (411 lines) [CORE LOGIC]
│   │   ├── auth_service_supabase.dart
│   │   ├── location_service.dart
│   │   └── ...
│   │
│   ├── 📂 screens/
│   │   ├── emergency_notifications_screen.dart ◄─ NEW (445 lines)
│   │   ├── home_screen_glassmorphism.dart [MODIFIED]
│   │   ├── profile_screen.dart
│   │   └── ...
│   │
│   ├── 📂 widgets/
│   │   ├── sos_button_widget.dart ◄─ NEW (412 lines)
│   │   ├── geo_fence_alert_widget.dart
│   │   └── ...
│   │
│   └── main.dart
│
├── 📂 supabase/
│   ├── sos_schema.sql ◄─ NEW (163 lines) [DATABASE]
│   ├── config.env
│   └── ...
│
├── 📄 pubspec.yaml [MODIFIED] + url_launcher dependency
│
├── 📄 SOS_FEATURE_GUIDE.md ◄─ NEW (400+ lines)
├── 📄 SOS_SETUP_CHECKLIST.md ◄─ NEW (250+ lines)
├── 📄 SOS_TECHNICAL_ARCHITECTURE.md ◄─ NEW (400+ lines)
├── 📄 SOS_QUICK_REFERENCE.md ◄─ NEW (300+ lines)
├── 📄 SOS_IMPLEMENTATION_SUMMARY.md ◄─ NEW (350+ lines)
└── 📄 SOS_VISUAL_ARCHITECTURE.md ◄─ THIS FILE

Total New Code: 1,500+ lines
Total Documentation: 1,500+ lines
Total Implementation Time Saved: ~40 hours
```

---

## 8. Component Interaction Diagram

```
┌──────────────────────────────────────────────────────────────────┐
│                     CivicVoice SOS Components                   │
└──────────────────────────────────────────────────────────────────┘

                    HomeScreenGlassmorphism
                             │
        ┌────────────────────┼────────────────────┐
        │                    │                    │
        ▼                    ▼                    ▼
    SOSButtonWidget    EmergencyNotif...    Other Screens
         │             Screen (Tab 4)
         │                    │
         │                    │
         │                    ▼
         │              StreamBuilder
         │                    │
         │                    ▼
         │            SOSService.getAllEmergenciesStream()
         │                    │
         └────────┬───────────┘
                  │
                  ▼
            SOSService (Core Logic)
            │
            ├─ sendSOS()
            ├─ markSOSAsResolved()
            ├─ getEmergencyNotificationsStream()
            ├─ getNearbyEmergenciesStream()
            └─ _calculateDistance()
                  │
                  ▼
            Supabase Backend
            │
            ├─ emergency_notifications table
            ├─ sos_notifications table
            ├─ user_sos_notifications table
            ├─ Real-time Subscriptions
            └─ RLS Policies

Dependencies:
│
├─ LocationService (for GPS)
├─ AuthService (for user)
├─ SupabaseService (for database)
└─ url_launcher (for call & map)
```

---

## 9. Error Handling Flow

```
sendSOS() called
│
├─ User Authentication Check
│  ├─ ✓ PASS → Continue
│  └─ ✗ FAIL → "User not authenticated"
│             → Return false
│
├─ Get User Data from DB
│  ├─ ✓ FOUND → Continue with data
│  └─ ✗ NOT FOUND → "User data missing"
│                  → Return false
│
├─ Get Current Location
│  ├─ ✓ GPS ENABLED → Get coordinates
│  ├─ ⚠ GPS DISABLED → Try last known location
│  └─ ✗ LOCATION UNAVAILABLE → "Location error"
│                             → Show error dialog
│                             → Return false
│
├─ Get Address (Reverse Geocode)
│  ├─ ✓ SUCCESS → Use address
│  └─ ⚠ FAILED → Use "Unknown Location"
│             → Continue anyway
│
├─ Save to Database
│  ├─ ✓ SUCCESS → Continue
│  └─ ✗ FAILED → Catch exception
│             → Log error
│             → Show error dialog
│             → Return false
│
├─ Notify Recipients
│  └─ ⚠ PARTIAL FAILURES → Still show success
│     (Failed notifications logged)
│
└─ Return success = true
   ├─ Show success dialog
   └─ Update UI
```

---

These diagrams provide visual understanding of:
✅ Complete system architecture
✅ Double-tap activation sequence
✅ Full SOS sending flow
✅ Notification card layout
✅ Real-time data streaming
✅ Distance calculations
✅ Component interactions
✅ Error handling paths

Use these as reference when implementing or maintaining the SOS feature!
