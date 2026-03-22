import 'package:flutter/material.dart';
import 'package:civic_voice/utils/super_admin_setup.dart';

/// Create the first SuperAdmin account for the system
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  print('🚀 SuperAdmin Setup Tool');
  print('========================');
  
  // Check if SuperAdmin exists
  print('🔍 Checking for existing SuperAdmin...');
  final hasSuper = await SuperAdminSetup.checkSuperAdminExists();
  
  if (hasSuper) {
    print('✅ SuperAdmin already exists in the system');
    print('📊 Getting system statistics...');
    
    final stats = await SuperAdminSetup.getSuperAdminStats();
    print('📈 Total Admins: ${stats['totalAdmins']}');
    print('📈 Active Admins: ${stats['activeAdmins']}');
    print('📈 Super Admins: ${stats['superAdmins']}');
  } else {
    print('⚠️  No SuperAdmin found in system');
    print('🔧 Creating initial SuperAdmin account...');
    
    // Create the first SuperAdmin
    // CHANGE THESE CREDENTIALS TO YOUR DESIRED SUPERADMIN
    const superAdminEmail = 'superadmin@civic-voice.com';
    const superAdminPassword = 'SuperAdmin123!';
    const superAdminName = 'System SuperAdmin';
    
    final success = await SuperAdminSetup.createInitialSuperAdmin(
      email: superAdminEmail,
      password: superAdminPassword,
      displayName: superAdminName,
    );
    
    if (success) {
      print('🎉 SuperAdmin account created successfully!');
      print('');
      print('LOGIN CREDENTIALS:');
      print('📧 Email: $superAdminEmail');
      print('🔐 Password: $superAdminPassword');
      print('');
      print('⚠️  IMPORTANT: Change these credentials after first login!');
    } else {
      print('❌ Failed to create SuperAdmin account');
    }
  }
  
  print('');
  print('✨ Setup complete!');
}