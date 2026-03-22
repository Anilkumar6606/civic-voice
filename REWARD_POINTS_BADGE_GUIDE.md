# 🎖️ Reward Points & Badge System Guide

## Overview
The Civic Voice app now features a comprehensive reward points and badge system to recognize and motivate community members who actively contribute to solving civic issues.

## 🌟 System Features

### 1. **Reward Points**
- Users earn points when their submitted reports are successfully resolved by department officials
- Points are awarded by department admins when marking reports as "Finished/Resolved"
- Point values are flexible and can be adjusted based on problem severity (e.g., 250, 300, 500 points)

### 2. **Badge Tiers (18 Levels)**
Users are automatically assigned badges based on their total accumulated points:

#### 🥉 Bronze Tier (1-150 points)
- **Bronze I**: 1 – 50 Points
- **Bronze II**: 51 – 100 Points
- **Bronze III**: 101 – 150 Points

#### 🥈 Silver Tier (151-300 points)
- **Silver I**: 151 – 200 Points
- **Silver II**: 201 – 250 Points
- **Silver III**: 251 – 300 Points

#### 🥇 Gold Tier (301-450 points)
- **Gold I**: 301 – 350 Points
- **Gold II**: 351 – 400 Points
- **Gold III**: 401 – 450 Points

#### 💎 Platinum Tier (451-700 points)
- **Platinum I**: 451 – 500 Points
- **Platinum II**: 501 – 600 Points
- **Platinum III**: 601 – 700 Points

#### 🔥 Diamond Tier (701-1000 points)
- **Diamond I**: 701 – 800 Points
- **Diamond II**: 801 – 900 Points
- **Diamond III**: 901 – 1000 Points

#### 🌟 Master Tier (1001-1200 points)
- **Master**: 1001 – 1200 Points

#### 👑 Grand Master Tier (1201-1500 points)
- **Grand Master**: 1201 – 1500 Points

#### 🚀 Legend Tier (1500+ points)
- **Legend**: 1500+ Points (No upper limit)

### 3. **Leaderboard**
- Displays top 50 community reporters ranked by total points
- Shows each user's:
  - Rank (with special trophy icons for top 3)
  - Name
  - Total points
  - Current badge
- Highlights current user's position with amber border
- Pull-to-refresh functionality

## 📱 User Interface

### Profile Screen Enhancements
1. **Points & Badge Display** (Top of profile)
   - Current badge icon with emoji
   - Total points earned
   - Badge name and tier
   - Progress bar to next badge
   - Points needed for next tier

2. **Leaderboard Card** (Between "My Reports" and "SOS Emergency")
   - Quick access to full leaderboard
   - Positioned for better visibility and engagement

### Leaderboard Screen
- Beautiful gradient background
- Ranked list with:
  - Gold trophy (🥇) for 1st place
  - Silver trophy (🥈) for 2nd place
  - Bronze trophy (🥉) for 3rd place
  - Numbered ranks for others
- "YOU" indicator for current user
- Badge display for each user

## 🔧 Department Admin Workflow

### Awarding Points
When a department admin marks a report as "Finished/Resolved":

1. Open the report from the department dashboard
2. Tap to update status
3. Select "Work Finished / Resolved"
4. **Reward Points field appears** (highlighted in amber)
5. Enter points to award (default: 250)
   - Adjust based on problem severity
   - Examples: 250 (minor), 300 (moderate), 500 (major)
6. Optionally add a completion message
7. Click "Update Status"

### Point Award Behavior
- Points are **only awarded when status = "Resolved/Finished"**
- User receives a notification: "🎉 Reward Earned! You earned X points..."
- Points are immediately added to user's total
- Badge is automatically updated if new tier reached
- Leaderboard is updated in real-time

## 🗄️ Database Setup

### Run Migration
Execute the SQL migration to add the reward points column:

```bash
psql -h <your-supabase-host> -U postgres -d postgres -f add_reward_points_migration.sql
```

Or run directly in Supabase SQL Editor:
1. Open Supabase Dashboard
2. Go to SQL Editor
3. Paste contents of `add_reward_points_migration.sql`
4. Click "Run"

### Database Schema
```sql
-- profiles table
ALTER TABLE profiles 
ADD COLUMN reward_points INTEGER DEFAULT 0 NOT NULL;

CREATE INDEX idx_profiles_reward_points ON profiles(reward_points DESC);
```

## 🎯 Implementation Details

### Core Files

#### 1. `lib/utils/badge_system.dart`
- Badge tier definitions
- Point-to-badge calculation logic
- Badge widget builder
- Progress tracking utilities

#### 2. `lib/services/supabase_service.dart`
- `updateReportStatus()` - Enhanced to accept `rewardPoints` parameter
- `_awardPointsToUser()` - Awards points and updates database
- Creates reward notification

#### 3. `lib/screens/profile_screen.dart`
- `_buildPointsBadgeDisplay()` - Shows points and badge in profile
- Leaderboard card repositioned between My Reports and SOS

#### 4. `lib/screens/leaderboard_screen.dart`
- Full leaderboard UI
- Top 50 users display
- Real-time ranking
- Pull-to-refresh

#### 5. `lib/screens/department_dashboard_screen.dart`
- Status update dialog enhanced with points input
- Points field appears only when status = "Resolved"
- Success message shows points awarded

## 📊 Usage Statistics & Analytics

### Tracking Engagement
Monitor these metrics to assess system effectiveness:
- Average points per user
- Top performers (leaderboard)
- Badge distribution across tiers
- Report resolution rates

### Queries for Analytics

```sql
-- Total points awarded
SELECT SUM(reward_points) FROM profiles;

-- Badge distribution
SELECT 
    CASE 
        WHEN reward_points <= 50 THEN 'Bronze I'
        WHEN reward_points <= 100 THEN 'Bronze II'
        -- ... (add all tiers)
        WHEN reward_points > 1500 THEN 'Legend'
    END as badge,
    COUNT(*) as user_count
FROM profiles
GROUP BY badge
ORDER BY MIN(reward_points);

-- Top 10 users
SELECT full_name, email, reward_points 
FROM profiles 
ORDER BY reward_points DESC 
LIMIT 10;
```

## 🚀 Future Enhancements

### Potential Features
1. **Achievement Badges** - Special badges for milestones (First Report, 10 Reports, etc.)
2. **Streak Bonuses** - Extra points for consecutive days of activity
3. **Department-Specific Badges** - Badges for helping specific departments
4. **Point Multipliers** - Bonus points during special events
5. **Reward Redemption** - Exchange points for real-world benefits
6. **Social Sharing** - Share badge achievements on social media
7. **Weekly/Monthly Challenges** - Themed challenges with bonus points

## 🎓 Best Practices

### For Department Admins
- **Be Consistent**: Use similar point values for similar problems
- **Be Fair**: Award points promptly after resolution
- **Be Generous**: Recognize significant community contributions
- **Communicate**: Use the update message to explain point award

### Suggested Point Scale
- **50-150 points**: Minor issues (street light, small pothole)
- **200-300 points**: Moderate issues (drainage, road damage)
- **400-500 points**: Major issues (infrastructure, safety hazards)
- **600+ points**: Critical issues (emergency fixes, major projects)

## 🐛 Troubleshooting

### Points Not Appearing
1. Verify `reward_points` column exists in profiles table
2. Check Supabase logs for errors
3. Ensure department admin selected "Resolved" status
4. Verify points value was entered (default: 250)

### Leaderboard Empty
1. Ensure profiles table has `reward_points` column
2. Check if any reports have been marked as resolved with points
3. Verify network connection
4. Try pull-to-refresh

### Badge Not Updating
1. Close and reopen profile screen
2. Check total points in database
3. Verify BadgeSystem logic in `badge_system.dart`

## 📞 Support

For issues or questions:
1. Check this guide
2. Review SQL migration logs
3. Check Supabase logs
4. Examine Flutter console for errors

## 🎉 Conclusion

The reward points and badge system gamifies community engagement, encouraging users to actively participate in civic improvement. By recognizing contributions with points and badges, the app fosters a sense of achievement and healthy competition among community members.

**Happy Civic Reporting! 🏆**
