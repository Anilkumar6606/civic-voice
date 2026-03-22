# Department Admin Login & Registration Guide

## Overview
A dedicated, clean Department Portal has been added to the Sign In page, making it easy for department administrators to log in and register for access.

## Features

### 1. 🏢 Department Login Screen
- **Location**: Department Portal section on Main Sign In page
- **Purpose**: Quick login for department administrators
- **Requirements**: 
  - Department email
  - Password
  - Department selection (dropdown with 8 departments)

**Departments Available:**
- Water Resources
- Power & Energy
- Health & Sanitation
- Transport & Traffic
- Law & Order
- Environment
- Public Works
- Rural & Urban Development

#### Login Flow:
1. Click "Department Login" button on Sign In page
2. Enter your department email
3. Enter your password
4. Select your department from dropdown
5. Click "LOGIN AS DEPARTMENT ADMIN"
6. Success! Auto-navigates to your department dashboard with color-coded theme

**Error Handling:**
- Invalid credentials → Clear error message
- Invalid department → Validation error
- Network issues → User-friendly message with retry option
- Too many failed attempts → Rate limiting message

### 2. 📝 Department Registration Screen
- **Location**: "Request Department Access" button on Sign In page (Department Portal section)
- **Purpose**: Submit request for department admin privileges
- **Requirements**:
  - Full Name
  - Department Email
  - Select Department
  - Password (min 6 characters)
  - Confirm Password
  - Agree to terms checkbox

#### Registration Flow:
1. Click "Request Department Access" button
2. Fill in all required fields:
   - Full Name (min 3 characters)
   - Department Email (valid format)
   - Department (dropdown selection)
   - Password (min 6 characters)
   - Confirm Password (must match)
3. Check "I agree to terms..." checkbox
4. Click "REQUEST DEPARTMENT ACCESS"
5. Success notification with next steps
6. Check email for verification link
7. Wait for admin approval

**After Registration:**
- User account is created
- Request is submitted as "pending" status
- Super Admin reviews and approves
- Once approved, status changes to "active"
- User receives confirmation notification
- Can now login using Department Login

## UI Design

Both screens use **Glassmorphism Design** matching the main app theme:
- Frosted glass effect containers
- Smooth animations (staggered)
- Responsive layout (mobile-friendly)
- Clean, modern interface
- Department Portal icon (house/domain icon)
- Color-coded accent colors

## Database Integration

### Connected Tables:
1. **auth.users** - Firebase Authentication
2. **department_admins** - Stores department admin records
3. **notifications** - System notifications

### Department Admin Record:
```sql
{
  user_id: "firebase_user_id",
  email: "admin@example.com",
  name: "Admin Name",
  department: "Water Resources",
  status: "pending" | "active" | "inactive",
  created_at: "2024-01-01T00:00:00Z"
}
```

## Security

✅ **Email Verification**: Required after signup
✅ **Password Requirements**: Min 6 characters
✅ **Role-Based Access**: Only "department_admin" role can access
✅ **Admin Approval**: Super Admin must approve before activation
✅ **Rate Limiting**: Prevents brute force login attempts
✅ **Session Management**: Automatic secure session handling

## Screen Navigation

```
Main Sign In Page
├─ User Login Section
│  └─ Login / Sign Up / Forgot Password
│
├─ Department Portal Section
│  ├─ Department Login
│  │  └─ → Department Admin Dashboard (if approved)
│  │
│  └─ Request Department Access
│     └─ → Success message → Wait for approval → Then can login
│
└─ Administrator Access Section
   ├─ Admin Login
   └─ Apply for Admin Role
```

## Troubleshooting

### "Access Denied - Department administrator privileges required"
**Cause**: Your account doesn't have department_admin role
**Solution**: 
- Make sure you registered in department registration
- Wait for super admin approval
- Contact your system administrator

### "Invalid email or password"
**Cause**: Wrong email or password entered
**Solution**: 
- Check capslock
- Verify email address is correct
- Click "Forgot your password?" to reset
- Contact support if you can't remember email

### "This email is already registered"
**Cause**: Account already exists with this email
**Solution**: 
- Use Department Login to sign in
- Click "Forgot your password?" to reset if needed
- Contact support for account recovery

### "Too many failed attempts"
**Cause**: Multiple login failures
**Solution**: 
- Wait a few minutes before trying again
- Reset password if you forgot it
- Contact support if locked out

## Color-Coded Dashboard

After successful login, department admins see their dashboard with their department's color theme:

| Department | Primary Color | Accent Color |
|------------|---------------|--------------|
| Water Resources | #2196F3 (Blue) | #1976D2 |
| Power & Energy | #FF9800 (Orange) | #F57C00 |
| Health & Sanitation | #4CAF50 (Green) | #388E3C |
| Transport & Traffic | #9C27B0 (Purple) | #7B1FA2 |
| Law & Order | #F44336 (Red) | #D32F2F |
| Environment | #009688 (Teal) | #00796B |
| Public Works | #795548 (Brown) | #5D4037 |
| Rural & Urban Development | #E91E63 (Pink) | #C2185B |

## Features in Department Dashboard

Once logged in as department admin, you can:
- ✅ View department-specific reports only
- ✅ See reporter details (name, email, points)
- ✅ Department-specific notifications
- ✅ Color-coded report cards
- ✅ Quick actions (notification bell, search)
- ✅ Department-branded header

## Next Steps for Setup

1. **Super Admin Setup**:
   - Set user role to "department_admin" in auth.users
   - Create entry in department_admins table
   - Set status to "active"

2. **User Setup**:
   - Sign up using "Request Department Access"
   - Wait for approval
   - Login using "Department Login"

3. **Verification**:
   - Check that color theme matches department
   - Verify only department reports show
   - Test notification system

## Files Modified/Created

- ✅ [lib/screens/department_login_screen.dart](department_login_screen.dart) - NEW
- ✅ [lib/screens/department_registration_screen.dart](department_registration_screen.dart) - NEW
- ✅ [lib/screens/login_screen_glassmorphism.dart](login_screen_glassmorphism.dart) - UPDATED (added imports and Department Portal section)

## Testing Checklist

- [ ] Department Login section visible on Sign In page
- [ ] Department Login button navigates to login screen
- [ ] Department Registration button navigates to registration screen
- [ ] All form validations work (email, password, department)
- [ ] Email dropdown shows all 8 departments
- [ ] Login works with valid credentials
- [ ] Auto-navigates to department dashboard
- [ ] Color theme matches selected department
- [ ] Registration form validates all fields
- [ ] Confirmation message shows after registration
- [ ] User can go back to login after registration
- [ ] Can login via "Department Login" after approval
- [ ] Department-specific reports display correctly
- [ ] Notifications filtered by department

---

**Questions or Issues?** Contact your system administrator! 📞
