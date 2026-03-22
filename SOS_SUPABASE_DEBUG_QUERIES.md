# Check SOS Emergency History in Supabase

## Quick Check Queries

Copy and paste these into Supabase SQL Editor to verify your SOS data:

### Query 1: See all SOS records with locations
```sql
SELECT user_name, message, location_url, recipients, created_at 
FROM sos_history 
ORDER BY created_at DESC 
LIMIT 10;
```

**Expected Result:**
```
user_name    | message                              | location_url                        | recipients | created_at
Your Name    | 🚨 EMERGENCY SOS ALERT 🚨 Sir/...  | https://maps.google.com/?q=19.07... | Guardian   | 2026-02-21 08:46:00
```

---

### Query 2: Count total SOS records
```sql
SELECT COUNT(*) as total_sos_records 
FROM sos_history;
```

**Expected Result:**
- Should show: `1` or more (number of SOS alerts sent)
- If shows: `0` - No records are being saved (problem!)

---

### Query 3: See locations in SOS history
```sql
SELECT user_name, location_url, created_at 
FROM sos_history 
WHERE location_url IS NOT NULL 
ORDER BY created_at DESC;
```

**Expected Result:**
- Should show Google Maps links: `https://maps.google.com/?q=19.0760,72.8777`
- If all empty/NULL - Location not being captured

---

### Query 4: Check your user's SOS records
```sql
SELECT * FROM sos_history 
WHERE user_id = auth.uid() 
ORDER BY created_at DESC;
```

**Expected Result:**
- Shows YOUR SOS records with your user ID
- All columns populated: name, phone, message, location, recipients

---

## How to View SOS History in App

1. Go to **Settings** menu
2. Look for **"SOS Emergency History"** option
3. Tap it to see all previous alerts
4. Should display:
   - ✅ Sender name
   - ✅ Location (clickable Google Maps link)
   - ✅ Timestamp
   - ✅ Guardian contact

---

## Troubleshooting

| Problem | Query to Run | Solution |
|---------|-------------|----------|
| No records in SOS history | Query 1 | Check if SOS button is working |
| Location shows NULL | Query 3 | Grant GPS location permission to app |
| No records for your user | Query 4 | Check user_id matching |
| Can't see history in app | - | Go to Settings → SOS Emergency History |

---

## Run These NOW

1. Open Supabase SQL Editor
2. Run **Query 1** above
3. Send me a screenshot of the results
4. Tell me if you see:
   - ✅ Records with locations (good!)
   - ❌ Records without locations (need GPS fix)
   - ❌ No records at all (need to debug app)

