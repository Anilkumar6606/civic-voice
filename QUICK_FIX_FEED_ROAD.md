# ⚡ Quick Fix: Feed Not Working + Road Category (10 Minutes)

## ✅ What's Been Fixed in Code

**Road Problems Category** ✅ Added
- Enum: `ReportCategory.roadProblems`
- Display: "Road Problems"
- Icon: Road icon
- Status: **READY TO USE**

---

## 🔧 Feed Issue - Quick Fix (5 steps)

### Step 1: Check Database (2 min)
Go to **Supabase Dashboard** → **SQL Editor** → Run this:

```sql
-- Ultra-fast diagnostics
SELECT COUNT(*) as reports_count FROM reports;
SELECT rowsecurity FROM pg_tables WHERE tablename = 'reports';
SELECT policyname FROM pg_policies WHERE tablename = 'reports';
```

**What to expect**:
- Reports count: Any number (0+)
- RLS: `true`
- Policies: Several listed

### Step 2: Fix RLS If Needed (1 min - only if empty policies)
If NO policies show, run:

```sql
ALTER TABLE reports ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Enable read for all" ON reports;
DROP POLICY IF EXISTS "Enable insert for authenticated" ON reports;

CREATE POLICY "Enable read for all"
ON reports FOR SELECT USING (true);

CREATE POLICY "Enable insert for authenticated"
ON reports FOR INSERT
WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Enable update for authenticated"
ON reports FOR UPDATE
USING (auth.uid()::text = user_id::text);

-- Verify
SELECT policyname FROM pg_policies WHERE tablename = 'reports';
```

### Step 3: Restart Flutter App (1 min)
```bash
# Terminal
flutter clean
flutter pub get
flutter run
```

### Step 4: Test Feed (1 min)
1. Login
2. Look at feed - should show reports
3. Create new report:
   - Category: **"Road Problems"** ← NEW! ✅
   - Title: "Pothole on Main Street"
   - Submit
4. Feed should auto-update with new report

### Step 5: Test Category Filter (1 min)
1. Go to feed
2. Click filter icon
3. Select category: **"Road Problems"** ← Should appear!
4. Should show only road problem reports

---

## 📊 Expected Results

| Before | After |
|--------|-------|
| ❌ No roads category | ✅ Road Problems added |
| ❌ Feed empty or slow | ✅ Feed loads <3 seconds |
| ❌ New reports don't appear | ✅ Real-time updates |
| ❌ No category filter | ✅ Can filter by Road Problems |

---

## 🎯 Quick Checklist

- [ ] Ran SQL diagnostics
- [ ] Fixed RLS policies (if needed)
- [ ] Restarted app
- [ ] Can see reports in feed
- [ ] "Road Problems" in category dropdown
- [ ] Can create road problem report
- [ ] Can filter by Road Problems

---

## 🆘 If Feed Still Empty

**Check in this order**:

1. **Have you created any reports?**
   - Yes → Go to next
   - No → Create one first!

2. **Check RLS policies exist**
   ```sql
   SELECT COUNT(*) as policy_count FROM pg_policies WHERE tablename = 'reports';
   ```
   Should show: `policy_count: 3` (or more)

3. **Check reports table has data**
   ```sql
   SELECT * FROM reports LIMIT 1;
   ```
   Should return at least one row

4. **Check Flutter logs**
   - Open Debug Console
   - Look for `[FEED]` messages
   - Should see: `✅ [FEED] Initial load: X reports`

5. **Check network**
   - Can you access Supabase? (Test in SQL editor)
   - Is Flutter app authenticated? (Check console login message)

---

## 📱 Test Report Creation

**Steps**:
1. Go to home screen
2. Click FAB "Report" button
3. Select category → **"Road Problems"** ← Look for this!
4. Fill title: "Pothole on Main Street"
5. Add photo (optional)
6. Click Submit
7. Go back to feed
8. New report should appear at top ✅

---

**Total Time**: ~10 minutes  
**Difficulty**: Easy  
**Risk**: None (only fixing + adding category)

