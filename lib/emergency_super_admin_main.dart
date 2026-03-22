import 'package:flutter/material.dart';
import 'package:civic_voice/utils/super_admin_setup.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Emergency tool to make current logged-in user a SuperAdmin
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  print('🚨 Emergency SuperAdmin Promotion Tool');
  print('====================================');
  
  // Check current user
  final currentUser = FirebaseAuth.instance.currentUser;
  
  if (currentUser == null) {
    print('❌ No user is currently logged in');
    print('📝 Please login first, then run this tool');
    return;
  }
  
  print('👤 Current User: ${currentUser.email}');
  print('📛 Display Name: ${currentUser.displayName ?? 'Not set'}');
  print('');
  
  print('🔧 Promoting current user to SuperAdmin...');
  
  final success = await SuperAdminSetup.makeCurrentUserSuperAdmin();
  
  if (success) {
    print('🎉 SUCCESS! Current user is now SuperAdmin');
    print('');
    print('✅ You now have full SuperAdmin privileges');
    print('📊 Access the SuperAdmin Dashboard to manage admins');
    print('⚠️  Use these powers responsibly!');
  } else {
    print('❌ Failed to promote current user to SuperAdmin');
    print('🔍 Check console for error details');
  }
  
  print('');
  print('✨ Emergency promotion complete!');
}