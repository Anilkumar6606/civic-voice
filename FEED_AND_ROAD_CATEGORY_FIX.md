# 🔧 Feed System Diagnostics & Fix + Road Problem Category Added ✅

## ✅ PART 1: Road Problem Category - DONE!

**What was added**:
- ✅ `ReportCategory.roadProblems` enum value
- ✅ Display name: "Road Problems"
- ✅ Icon: `Icons.roads`

**Where it appears**:
- ✅ Create report screen dropdown
- ✅ Feed filter options
- ✅ Report detail view

**Users can now report**: Potholes, damaged roads, road hazards, etc.

---

## 🔍 PART 2: Feed System Issues - Diagnosis & Fix

### Common Feed Issues & Solutions

#### **Issue 1: Feed Appears Empty**
```
✗ No reports showing
✗ "No data" message displayed
```

**Likely Causes**:
1. RLS policies blocking SELECT on reports table
2. No reports created yet
3. Query filter is too restrictive
4. Network connectivity issue

**Fix**:
```sql
-- Run in Supabase SQL Editor

-- Check RLS on reports table
SELECT rowsecurity FROM pg_tables WHERE tablename = 'reports';

-- Should return TRUE. If FALSE, enable RLS:
ALTER TABLE reports ENABLE ROW LEVEL SECURITY;

-- Check existing policies
SELECT policyname, permissive, cmd FROM pg_policies 
WHERE tablename = 'reports'
ORDER BY policyname;

-- If no policies exist, create basic ones:
DROP POLICY IF EXISTS "Enable read for all authenticated users" ON reports;
DROP POLICY IF EXISTS "Enable insert for authenticated users" ON reports;
DROP POLICY IF EXISTS "Enable update for authenticated users" ON reports;

CREATE POLICY "Enable read for all authenticated users"
ON reports FOR SELECT
USING (true);

CREATE POLICY "Enable insert for authenticated users"
ON reports FOR INSERT
WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Enable update for authenticated users"
ON reports FOR UPDATE
USING (auth.uid()::text = user_id::text);

-- Verify policies
SELECT policyname FROM pg_policies WHERE tablename = 'reports';
```

---

#### **Issue 2: Feed Loads Slowly or Times Out**
```
✗ Feed takes 10+ seconds to load
✗ Eventually shows error
```

**Likely Causes**:
1. Too many reports being fetched
2. Real-time subscription not working
3. Image processing delay
4. Query parsing error

**Fix**:

**Step 1**: Check database query performance
```sql
-- Check reports table size
SELECT COUNT(*) as total_reports FROM reports;

-- Check if indexes exist on important columns
SELECT indexname FROM pg_indexes 
WHERE tablename = 'reports'
ORDER BY indexname;

-- Create indexes if missing:
CREATE INDEX IF NOT EXISTS idx_reports_created_at 
ON reports(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_reports_category 
ON reports(category);

CREATE INDEX IF NOT EXISTS idx_reports_status 
ON reports(status);

CREATE INDEX IF NOT EXISTS idx_reports_user_id 
ON reports(user_id);
```

**Step 2**: Update feed service with better pagination
see **Code Fix** section below.

---

#### **Issue 3: Feed Shows Old Data Only**
```
✗ New reports don't appear immediately
✗ Need manual refresh
```

**Likely Causes**:
1. Real-time subscription not enabled
2. Realtime service not initialized
3. Stream connection lost

**Fix**:

In `lib/services/supabase_service.dart`, ensure:
```dart
// In getReports method around line 423:

// NEW: Add real-time subscription with error handling
try {
  final subscription = _supabase
      .from('reports')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .limit(limit);

  print('🔄 Real-time subscription established');
  
  await for (final data in subscription) {
    // Process streaming data
    var updatedReports = _safeParseReports(data);
    print('📡 Real-time update: ${updatedReports.length} reports');
    yield updatedReports;
  }
} catch (subscriptionError) {
  print('❌ Real-time subscription error: $subscriptionError');
  // Fallback to polling if subscription fails
}
```

---

#### **Issue 4: Category Filter Not Working**
```
✗ Selected category shows no change
✗ Filter returns empty results
```

**Likely Causes**:
1. Category enum value doesn't match database value
2. Query using `.eq()` on stream (not supported by Supabase)
3. Data type mismatch (TEXT vs ENUM)

**Fix**:

In `lib/services/supabase_service.dart` (line 440-450):
```dart
// CURRENT (client-side filtering):
if (category != null) {
  updatedReports = updatedReports
      .where((r) => r.category == category)
      .toList();
}

// This is correct! Keep it. But ensure the query is built properly:

var query = _supabase.from('reports').select();

if (category != null) {
  // Build string representation of enum for query
  final categoryString = category.toString().split('.').last;
  query = query.eq('category', categoryString);
}
```

---

#### **Issue 5: Pagination/Infinite Scroll Not Working**
```
✗ Can only see first 20 reports
✗ Loading more doesn't work
```

**Fix**:

Update `lib/screens/reports_feed_screen.dart` to implement:
```dart
// Add pagination support
class _ReportsFeedScreenState extends State<ReportsFeedScreen> {
  int _currentPage = 0;
  static const int _itemsPerPage = 20;
  bool _isLoadingMore = false;
  
  void _loadMore() async {
    if (_isLoadingMore) return;
    
    setState(() => _isLoadingMore = true);
    _currentPage++;
    
    final startIndex = _currentPage * _itemsPerPage;
    final moreReports = await SupabaseService.getReports(
      limit: _itemsPerPage,
      offset: startIndex,
    ).first;
    
    setState(() => _isLoadingMore = false);
    
    // Update feed with new reports
  }
}
```

---

## 🛠️ Code Fix: Enhanced Feed Service

Add to `lib/services/supabase_service.dart`:

```dart
// Add this method for better error handling:
static Stream<List<Report>> getReportsWithDiagnostics({
  ReportCategory? category,
  ReportStatus? status,
  int limit = 20,
  int offset = 0,
}) async* {
  try {
    print('🔍 [FEED] Starting reports fetch...');
    print('   Category: ${category?.displayName ?? "All"}');
    print('   Status: ${status?.displayName ?? "All"}');
    print('   Limit: $limit, Offset: $offset');

    // Build query with proper error handling
    var query = _supabase.from('reports').select();

    // Apply category filter if provided
    if (category != null) {
      final categoryString = category.toString().split('.').last;
      print('   Query: WHERE category = "$categoryString"');
      query = query.eq('category', categoryString);
    }

    // Apply status filter if provided
    if (status != null) {
      final statusString = status.toString().split('.').last;
      print('   Query: WHERE status = "$statusString"');
      query = query.eq('status', statusString);
    }

    // Get initial data with pagination
    final response = await query
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1)
        .timeout(const Duration(seconds: 10));

    final reports = _safeParseReports(response);
    print('✅ [FEED] Initial load: ${reports.length} reports');
    yield reports;

    // Set up real-time subscription
    print('🔄 [FEED] Establishing real-time subscription...');
    final subscription = _supabase
        .from('reports')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .limit(limit);

    await for (final data in subscription) {
      print('📡 [FEED] Real-time event received');
      var updatedReports = _safeParseReports(data);

      // Apply filters client-side since Supabase streams don't support .eq()
      if (category != null) {
        updatedReports = updatedReports
            .where((r) => r.category == category)
            .toList();
      }

      if (status != null) {
        updatedReports = updatedReports
            .where((r) => r.status == status)
            .toList();
      }

      print('✅ [FEED] Real-time update: ${updatedReports.length} reports');
      yield updatedReports;
    }
  } catch (e, stackTrace) {
    print('❌ [FEED] Error: $e');
    print('   Stack: $stackTrace');
    
    // Provide detailed error information
    if (e.toString().contains('permission')) {
      print('   💡 Tip: Check RLS policies on reports table');
    } else if (e.toString().contains('timeout')) {
      print('   💡 Tip: Database query taking too long');
    } else if (e.toString().contains('not found')) {
      print('   💡 Tip: Reports table might not exist');
    }

    // Fallback to fallback stream
    print('🔄 [FEED] Using fallback realtime feed');
    yield* RealtimeService.reportsStream;
  }
}
```

---

## 🚀 Implementation Steps

### Step 1: Run Database Diagnostics
```sql
-- Copy this entire block to Supabase SQL Editor

-- 1. Check reports table exists
SELECT EXISTS(
  SELECT 1 FROM information_schema.tables 
  WHERE table_name = 'reports'
) as table_exists;

-- 2. Check RLS status
SELECT rowsecurity FROM pg_tables WHERE tablename = 'reports';

-- 3. Check policies
SELECT policyname, cmd FROM pg_policies WHERE tablename = 'reports';

-- 4. Check table structure
SELECT column_name, data_type FROM information_schema.columns 
WHERE table_name = 'reports'
ORDER BY column_name;

-- 5. Check data
SELECT COUNT(*) as total FROM reports;
SELECT category, COUNT(*) FROM reports GROUP BY category;

-- If any check fails, see the "Fix" sections above
```

### Step 2: Verify Feed Code
The feed screen code should now automatically show:
- ✅ Road Problems category in dropdown
- ✅ All reports in the feed
- ✅ Real-time updates

### Step 3: Clear and Rebuild
```bash
flutter clean
flutter pub get
flutter run
```

### Step 4: Test the Fix
1. **Create a report**
   - Select category: **"Road Problems"** ✅
   - Fill in details
   - Submit

2. **Check the feed**
   - New report should appear immediately
   - Filter by "Road Problems"
   - Should show only road problem reports

3. **Check logs**
   - Should see: `✅ [FEED] Initial load: X reports`
   - Should see: `📡 [FEED] Real-time update: X reports`

---

## 📊 Feed Status Checklist

After fix, verify:

- [ ] Reports feed loads in <3 seconds
- [ ] New reports appear immediately (real-time)
- [ ] Filter by category works
- [ ] Filter by status works
- [ ] "Road Problems" category appears in dropdown
- [ ] No error logs in console
- [ ] Can see at least 1-2 test reports

---

## 🆘 Still Having Issues?

**Debug steps**:

1. **Check console logs** - Start app, look for `[FEED]` messages
2. **Check Supabase logs** - Any authentication errors?
3. **Test query directly**:
   ```sql
   SELECT * FROM reports LIMIT 5;
   ```
   Should return results

4. **Test with specific category**:
   ```sql
   SELECT * FROM reports 
   WHERE category = 'road_problems' 
   LIMIT 5;
   ```

5. **Check user authentication**:
   ```sql
   -- Run as authenticated user
   SELECT auth.uid();
   ```

---

## 📝 Summary of Changes

| Item | Change | Status |
|------|--------|--------|
| Road Problems Category | Added to enum | ✅ Done |
| Category Display Name | "Road Problems" | ✅ Done |
| Category Icon | `Icons.roads` | ✅ Done |
| Feed RLS Policies | Verify/fix | See SQL above |
| Real-time Updates | Enhanced | See Code Fix |
| Error Handling | Improved | See Code Fix |

---

**Next**: Run the SQL diagnostics, then restart the app to test!

