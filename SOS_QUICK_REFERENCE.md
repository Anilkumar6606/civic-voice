# 🚨 SOS Feature - Quick Reference Card

## 📱 User Experience

### How to Trigger SOS
```
On Home Screen:
1. Look at RIGHT EDGE of screen → Find red "SOS" button (half-circle)
2. Tap once → See quick menu with emergency types
3. Tap twice quickly (< 500ms) → Full emergency dialog appears
4. Select emergency type
5. (Optional) Add description
6. Click "SEND SOS"
7. ✅ Success: "SOS SENT" confirmation
```

### Emergency Types Available
```
🚗 Accident        → Traffic accidents, collisions
🏥 Medical         → Heart attack, injury, health emergency
🔥 Fire            → Fire, smoke, burning
🚨 Crime           → Robbery, assault, safety threat
⚠️ Other           → General emergency
```

---

## 🎯 Who Gets Notified (Auto-Selected by Type)

### 🚗 Accident
Sends to: 🚔 Police | 🏥 Hospital | 👥 Nearby Users | 👨‍💼 Admin

### 🏥 Medical
Sends to: 🏥 Hospital | 🚔 Police | 👨‍💼 Admin | 👥 Nearby Users

### 🔥 Fire
Sends to: 🚔 Police | 🏥 Hospital | 👨‍💼 Admin | 👥 Nearby Users

### 🚨 Crime
Sends to: 🚔 Police | 👨‍💼 Admin | 👥 Nearby Users

### ⚠️ Other
Sends to: 👨‍💼 Admin | 👥 Nearby Users

---

## 📊 What Information Gets Sent

### Automatic (Always Included)
- ✅ Your name & photo
- ✅ Phone number
- ✅ Email address
- ✅ Current GPS location
- ✅ Full address (reverse geocoded)
- ✅ Emergency type with emoji
- ✅ Timestamp
- ✅ Optional description (if you add it)

### Recipients Get This Data
- 📱 SMS alert (police/hospital)
- 📲 App push notification
- 📍 Location on map (Google Maps link)
- 👤 Your photo & contact info
- ⏰ Time reported
- 🎯 Type of emergency

### Nearby Users Also See
- Distance from their location (in km)
- Your name & emergency type
- Option to respond/help

---

## 📍 Location Information

- 🟢 **GPS Enabled** → Precise location + address
- 🟡 **GPS Disabled** → Last known location
- 🔴 **Never Allowed** → SOS won't send

**Distance Alert**: Nearby users within **5km radius** notified

---

## 🔔 Viewing Emergency Alerts

### Navigation Path
```
Home Screen
   ↓ (Or any screen)
Bottom Navigation Bar
   ↓
Click "SOS" tab (Index 4)
   ↓
Emergency Notifications Screen
   ↓
See all active/resolved emergencies
   ↓
Click any card for details
```

### What You'll See in Emergency Card
```
┌─────────────────────────────────────┐
│ 🚗 ACCIDENT          🚨 ACTIVE    │  ← Type & Status
├─────────────────────────────────────┤
│ [Photo] John Smith                  │  ← Sender Info
│ 📱 +91-9876543210  📧 john@m...   │
├─────────────────────────────────────┤
│ ⏰ 5 minutes ago                    │  ← Time
│ 📍 Main Road, Downtown               │  ← Location  
│ 📝 "Car collision near signal"      │  ← Description
├─────────────────────────────────────┤
│ 📢 Alert Sent To: 🚔 🏥 👥 👨‍💼  │  ← Recipients
├─────────────────────────────────────┤
│ 👥 3 people responded               │  ← Responses
├─────────────────────────────────────┤
│ [📱 Call] [🗺️ Map] [✅ Resolve]   │  ← Actions
└─────────────────────────────────────┘
```

### Action Buttons
- **📱 Call** → Dials the person directly (tap to call)
- **🗺️ Map** → Opens Google Maps with location
- **✅ Resolve** → Mark emergency as resolved (admin only)

---

## 🚨 SOS Button Location

```
Screen Edge View:            Top-Down View:

┌──────────────────┐        ┌──────────────────┐
│                  │        │ SOS ▢ |          │
│   SCREEN         │        │                  │
│                  │ ← √√    │                  │
│              ███ │ SOS     │                  │
│             █   █│ Button  │                  │
│              ███ │         │                  │
│                  │        │                  │
└──────────────────┘        └──────────────────┘

Position: Right screen edge
Size: 130×130 px
Color: Red to Orange gradient
Effect: Glow shadow for urgency
```

---

## ⚡ Quick Actions

### Fastest Way to Send SOS
1. Press home button (goes to home screen)
2. Double-tap SOS button (right edge)
3. Select type in dialog
4. Click SEND
5. ✅ Done!

**Time Required**: ~5 seconds

---

## 🔒 Privacy & Security

- ✅ Only authenticated users can send SOS
- ✅ Location shared only with authorized recipients
- ✅ Real name required (no anonymous)
- ✅ Only admins can mark resolved
- ✅ All actions logged in database
- ✅ SMS to police/hospital (secure channels)
- ✅ Data encrypted in transit

---

## 📊 Emergency Notification Card Features

| Feature | What It Does |
|---------|-------------|
| **Emoji** | Quick visual identification of emergency type |
| **Status Badge** | Shows if emergency is ACTIVE or RESOLVED |
| **Sender Avatar** | Person's profile photo for recognition |
| **Recipient Badges** | Shows who was notified (police, hospital, etc.) |
| **Time Display** | "5m ago", "2h ago", etc. for quick reference |
| **Location** | Full address with map link |
| **Description** | Optional details about the emergency |
| **Call Button** | Direct phone call to person |
| **Map Button** | Open location in Google Maps |
| **Response Count** | How many people offered to help |

---

## 🛠️ Settings & Configuration

### Current Settings (Can Be Changed)
- ✅ Nearby user radius: **5km** (can be adjusted)
- ✅ Double-tap window: **500ms** (can be adjusted)
- ✅ Emergency types: **5 types** (can add more)
- ✅ Recipients: **5 types** (can customize per type)

### Where to Change
1. **Radius**: `lib/services/sos_service.dart` → `nearbyRadiusKm`
2. **Types**: `lib/models/emergency_notification.dart` → `SOSTypes`
3. **Tap window**: `lib/widgets/sos_button_widget.dart` → `500` ms
4. **Recipients**: `SOSTypes` class → `defaultNotifyTo`

---

## 📱 Bottom Navigation Updated

```
New Tab Layout:
┌────────────────────────────────────────┐
│ Feed | Map | Report | Alerts | SOS | Profile
│                                   ↑
│                        Emergency Notifications
│                           (Index 4)
└────────────────────────────────────────┘
```

**SOS Tab**: Quick access to all emergency notifications

---

## 🐛 If SOS Doesn't Work

| Problem | Solution |
|---------|----------|
| Button not showing | Restart app, check imports |
| Double-tap not working | Tap within 500ms, check device |
| Dialog doesn't appear | Make sure you're authenticated |
| Location error | Enable GPS, check permissions |
| Notifications not loading | Check database (SQL migration) |
| Contact buttons fail | Ensure phone/email saved in profile |

---

## 📞 Contact Recipients

### Police 🚔
- Email: `police@civic.local`
- Alert Type: SMS + App
- Gets notified for: Accident, Medical, Fire, Crime

### Hospitals 🏥
- Email: `hospital@civic.local`
- Alert Type: SMS + App
- Gets notified for: Medical, Accident, Fire

### Reporters 📰
- Email: `reporter@civic.local`
- Alert Type: App only
- Gets notified for: Accident, Fire (major incidents)

### Admins 👨‍💼
- Email: `admin@civic.local`
- Alert Type: App + Dashboard
- Gets notified for: All types

### Nearby Users 👥
- All authenticated users within 5km
- Alert Type: App only
- Gets notified for: All types
- Can see: Distance from location

---

## ⏱️ Response Times

- **SOS Button visible**: Always
- **Dialog appears**: Instantly after double-tap
- **Recipients notified**: < 2 seconds
- **Users see notification**: < 5 seconds (real-time)
- **Map/Call available**: < 1 second

---

## 🎯 Emergency Priorities (Auto-Assigned)

```
Highest Priority (Immediate Response)
├─ 🚗 Accident + 🏥 Hospital → 5 min response target
├─ 🏥 Medical Emergency → 3 min response target
├─ 🔥 Fire → 5 min response target
└─ 🚨 Crime → 5 min response target

Lower Priority (Documented Response)
└─ ⚠️ Other → Admin review needed
```

---

## 💡 Tips & Tricks

1. **Add Description**: More details = faster response
2. **Have Phone Number**: Enables direct call back
3. **Clear Location**: GPS ensures accuracy
4. **No Spam**: Only real emergencies (abuse reported)
5. **Mobile Data**: Ensure internet for real-time updates
6. **Confirm Location**: Check address before sending

---

## 🚀 Advanced Features (Coming Soon)

- [ ] Voice call auto-connect to police
- [ ] WhatsApp alerts to nearby users
- [ ] Photo-based incident detection (AI)
- [ ] Siren sound alerts for high-priority
- [ ] Incident follow-up messages
- [ ] Multi-language emergency instructions
- [ ] Incident historical analytics
- [ ] SOS pattern heatmaps

---

## 📋 Quick Checklist Before Using

- ✅ Location enabled on phone
- ✅ Internet connection (WiFi or mobile)
- ✅ Logged into app
- ✅ Profile has phone number (recommended)
- ✅ Notifications enabled in app settings
- ✅ Know nearby emergency services location

---

## 🎨 Visual Element Reference

### Colors
- **Primary**: Red (#FF0000) - Urgency
- **Secondary**: Orange (#FF9800) - Attention
- **Success**: Green (#4CAF50) - Resolved
- **Status**: Blue (#2196F3) - Information

### Emojis Used
- 🚨 General Alert
- 🚗 Accident/Traffic
- 🏥 Medical/Hospital
- 🔥 Fire
- 🚔 Police
- 👥 Nearby Users
- 👨‍💼 Admin
- 📰 Reporters
- ✅ Resolved
- ⏰ Time

---

## 📞 Support

For issues or questions:
1. Check `SOS_SETUP_CHECKLIST.md`
2. Review `SOS_FEATURE_GUIDE.md`
3. See `SOS_TECHNICAL_ARCHITECTURE.md`

---

**🚨 SOS System Ready for Use!**

Keep this card handy for quick reference. 
Report emergencies quickly and accurately!
