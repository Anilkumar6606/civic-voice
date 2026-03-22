# 🗄️ Supabase Database Setup Instructions

## Complete Setup for Like, Comments, and Share Features

Follow these steps to enable full functionality for your social interaction features:

### 📋 **Step 1: Access Supabase Dashboard**
1. Go to [https://supabase.com/dashboard](https://supabase.com/dashboard)
2. Sign in to your account
3. Select your project: `riwqqsfbtsagorhuqtos.supabase.co`

### 🔧 **Step 2: Run Database Schema**
1. In your Supabase dashboard, navigate to **SQL Editor** (left sidebar)
2. Click **+ New Query**
3. Copy the entire content from `supabase_complete_schema.sql`
4. Paste it into the SQL editor
5. Click **Run** button

### ✅ **Step 3: Verify Installation**
After running the SQL script, you should see these new tables in your **Table Editor**:
- ✅ `likes` - For user likes on reports
- ✅ `comments` - For user comments on reports  
- ✅ `profiles` - For user profile information
- ✅ `reports` table updated with `comments_count` and `likes_count` columns

### 🔄 **Step 4: Test Real-time Features**
1. Go back to your running Flutter app
2. Try clicking the **Like button** ❤️ - should work without errors
3. Try adding a **Comment** 💬 - should save to database
4. Try **Sharing** 📤 - should work with native sharing

### 📊 **What This Setup Includes:**

#### 🔹 **Database Tables:**
- **likes**: Stores user likes with automatic count updates
- **comments**: Stores comments with threading support
- **profiles**: User profile information for avatars and names

#### 🔹 **Security (RLS Policies):**
- Users can only manage their own likes and comments
- All users can view public likes and comments
- Secure user authentication integration

#### 🔹 **Real-time Features:**
- Live updates when users like/unlike reports
- Instant comment updates across all connected clients
- Real-time notification system

#### 🔹 **Performance Optimizations:**
- Database indexes for fast queries
- Automatic count triggers
- Efficient foreign key relationships

### 🚨 **Troubleshooting:**

#### If you see errors like:
- `"Could not find the table 'public.likes'"` → Run the SQL schema
- `"Could not find the 'comments_count' column"` → Update reports table
- `"Could not find a relationship between 'comments' and 'profiles'"` → Create profiles table

#### Common Issues:
1. **SQL Permission Errors**: Make sure you're logged in as the project owner
2. **Table Already Exists**: The script uses `IF NOT EXISTS` so it's safe to re-run
3. **Foreign Key Errors**: Ensure your `reports` table exists before running

### 🎯 **Expected Results:**
After setup, your app will have:
- ✅ Working like buttons with real counts
- ✅ Comment system with user profiles
- ✅ Real-time updates across devices
- ✅ Native sharing functionality
- ✅ Proper security and permissions

### 📱 **Testing Steps:**
1. Like a report → Should see immediate UI update + database save
2. Add a comment → Should appear in comments list + save to database
3. Share a report → Should open native sharing dialog
4. Open app in another browser → Should see real-time updates

---

💡 **Need Help?** If you encounter any issues, check the Supabase logs in your dashboard under **Logs** → **API** for detailed error messages.