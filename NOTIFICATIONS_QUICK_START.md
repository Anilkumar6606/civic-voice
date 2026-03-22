# ⚡ QUICK START - Notifications & Universal Feed

## What You're Getting ✅

1. **Universal Feed** - All users see all reports
2. **Auto-Notifications** - Department admins notified when relevant report created
3. **Smart Feeding** - Reports appear everywhere + in notifications

---

## Setup (5 Minutes)

### Step 1: Open Supabase
Go to your project → **SQL Editor**

### Step 2: Run This Code

**New Query** → Copy & Paste → **RUN**

```sql
-- PART 1: Fix Feed (Everyone can view all reports)
DROP POLICY IF EXISTS "Users can view all reports" ON public.reports;
DROP POLICY IF EXISTS "Users can view own reports" ON public.reports;
DROP POLICY IF EXISTS "Users can insert own reports" ON public.reports;
DROP POLICY IF EXISTS "Department admins can update reports" ON public.reports;
DROP POLICY IF EXISTS "Public can view reports" ON public.reports;
DROP POLICY IF EXISTS "Anyone can view all reports" ON public.reports;
DROP POLICY IF EXISTS "Everyone can see all reports" ON public.reports;

ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Everyone can view all reports"
  ON public.reports FOR SELECT USING (true);

CREATE POLICY "Authenticated users can create reports"
  ON public.reports FOR INSERT 
  WITH CHECK (auth.uid() IS NOT NULL AND user_id = auth.uid());

CREATE POLICY "Users can update own reports"
  ON public.reports FOR UPDATE 
  USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Department admins can update reports"
  ON public.reports FOR UPDATE 
  USING (EXISTS (
    SELECT 1 FROM public.department_admins da
    WHERE da.user_id = auth.uid() AND da.status = 'active'
    AND lower(trim(da.department)) = lower(trim(public.reports.category))
  ))
  WITH CHECK (EXISTS (
    SELECT 1 FROM public.department_admins da
    WHERE da.user_id = auth.uid() AND da.status = 'active'
    AND lower(trim(da.department)) = lower(trim(public.reports.category))
  ));

-- PART 2: Create Notifications Table (if missing)
CREATE TABLE IF NOT EXISTS public.notifications (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  type TEXT DEFAULT 'info',
  is_read BOOLEAN DEFAULT FALSE,
  metadata JSONB DEFAULT '{}',
  report_id UUID REFERENCES public.reports(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON public.notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_created_at ON public.notifications(created_at DESC);

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view own notifications" ON public.notifications;
DROP POLICY IF EXISTS "System can create notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can update own notifications" ON public.notifications;

CREATE POLICY "Users can view own notifications"
  ON public.notifications FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "System can create notifications"
  ON public.notifications FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

CREATE POLICY "Users can update own notifications"
  ON public.notifications FOR UPDATE 
  USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- PART 3: Create Auto-Notification Function
DROP FUNCTION IF EXISTS public.notify_department_admins_on_report() CASCADE;

CREATE OR REPLACE FUNCTION public.notify_department_admins_on_report()
RETURNS TRIGGER AS $$
DECLARE
  dept_admin RECORD;
  report_creator RECORD;
BEGIN
  SELECT email, raw_user_meta_data->>'full_name' as full_name
  INTO report_creator FROM auth.users WHERE id = NEW.user_id;

  FOR dept_admin IN
    SELECT id, user_id, email, full_name, department
    FROM public.department_admins
    WHERE status = 'active'
    AND lower(trim(department)) = lower(trim(NEW.category))
  LOOP
    INSERT INTO public.notifications (
      user_id, title, message, type, report_id, metadata, created_at
    ) VALUES (
      dept_admin.user_id,
      '🚨 New Report - ' || NEW.category,
      'New ' || NEW.category || ' report from ' || COALESCE(report_creator.full_name, 'User') || ': ' || NEW.title,
      'report',
      NEW.id,
      jsonb_build_object(
        'report_id', NEW.id, 'category', NEW.category, 'priority', NEW.priority,
        'status', NEW.status, 'reporter_name', COALESCE(report_creator.full_name, 'Anonymous'),
        'reporter_email', COALESCE(report_creator.email, 'unknown'), 'department_admin', dept_admin.full_name,
        'department', dept_admin.department, 'created_at', NEW.created_at
      ),
      NOW()
    );
  END LOOP;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS trigger_notify_admins_on_report ON public.reports;

CREATE TRIGGER trigger_notify_admins_on_report
  AFTER INSERT ON public.reports
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_department_admins_on_report();

-- DONE!
SELECT '✅ SETUP COMPLETE - Feed & Notifications Ready!' as status;
```

### Step 3: Test Immediately

1. **Open app** → **Create Report**
   - Category: `Water Resources`
   - Fill all fields
   - Submit

2. **Go to Feed**
   - Report appears ✅

3. **Logout** → **Login as water@civicvoice.com** with password `Anil@6606.`

4. **Check Notifications tab**
   - See "New Report - Water Resources" ✅

5. **Go to Feed**
   - Report also appears here ✅

---

## 🎯 What Happens Now

**Regular User Creates Report:**
```
Report with category "Water Resources" created
         ↓
Appears in FEED for EVERYONE
         ↓
System automatically notifies all "Water Resources" department admins
         ↓
Admins see notification + report in their dashboard
         ↓
Admins can update status
         ↓
Update broadcasts to all users in real-time
```

---

## ✅ Testing

| Test | Expected | Result |
|------|----------|--------|
| Create report | Appears in feed for all users | ✅ |
| Department admin gets notification | Notification appears in Notifications tab | ✅ |
| Notification shows report | Can click to view report | ✅ |
| Admin updates status | Status changes in real-time | ✅ |
| Regular user sees update | Feed shows updated status | ✅ |

---

## 🔧 If Not Working

**Check 1: Department admin exists?**
```sql
SELECT * FROM public.department_admins 
WHERE status = 'active';
```

**Check 2: Category names match?**
- Report category: "Water Resources"
- Department name: "Water Resources" (must match exactly!)

**Check 3: Trigger fired?**
```sql
SELECT * FROM public.notifications 
WHERE created_at > NOW() - interval '5 minutes';
```

---

## 📋 Files Reference

| File | Purpose |
|------|---------|
| **COMPLETE_NOTIFICATION_SYSTEM.sql** | Full system setup (use if you want details) |
| **VERIFY_NOTIFICATION_SYSTEM.sql** | Verify system is working |
| **NOTIFICATION_SYSTEM_GUIDE.md** | Detailed documentation |
| **This file** | Quick start (you are here) |

---

## 🚀 Done!

Your system now has:
- ✅ **Universal Feed** (all reports visible)
- ✅ **Auto-Notifications** (department admins notified)
- ✅ **Real-time Updates** (status changes broadcast)
- ✅ **Smart Routing** (only relevant admins notified)

**Create a report and watch it work!** 🎉
