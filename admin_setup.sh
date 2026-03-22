#!/bin/bash
# Quick Admin Setup Script for Civic Voice

echo "🔧 Civic Voice Admin Setup"
echo "=========================="
echo ""
echo "Choose an admin email option:"
echo "1. admin@gmail.com (Default)"
echo "2. civicvoice.admin@gmail.com" 
echo "3. test.admin@gmail.com"
echo "4. admin@outlook.com"
echo "5. Enter custom email"
echo ""

# For Flutter/Dart console setup
cat << 'EOF'
📱 FLUTTER CONSOLE SETUP:

1. Run your app: flutter run -d chrome
2. Open VS Code Debug Console
3. Execute this command:

import 'package:civic_voice/services/admin_setup_service.dart';

// Option 1: Default admin (admin@gmail.com)
AdminConsoleHelper.createFirstAdmin();

// Option 2: Custom admin
AdminConsoleHelper.createCustomAdmin(
  email: 'your-email@gmail.com',
  password: 'YourSecurePassword123!',
  displayName: 'Your Admin Name'
);

🔐 LOGIN CREDENTIALS:
- Email: admin@gmail.com
- Password: Admin123!

⚠️  IMPORTANT: Change password after first login!

🎯 TO LOGIN:
1. Open app → Login screen
2. Scroll down to "Administrator Access"
3. Click "Admin Login"
4. Enter credentials above
5. Access full admin panel

✅ Valid Email Formats:
- admin@gmail.com ✓
- your.name@gmail.com ✓  
- test.admin@outlook.com ✓
- civic.admin@yahoo.com ✓

❌ Invalid Email Formats:
- admin@civicvoice.com ✗ (fake domain)
- admin@localhost ✗ (local domain)
- admin@test ✗ (incomplete domain)

EOF