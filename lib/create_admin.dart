import 'package:civic_voice/services/admin_setup_service.dart';

void main() async {
  print('🔧 Creating admin user...');
  
  try {
    // Create the first admin user
    await AdminConsoleHelper.createFirstAdmin();
    print('✅ Admin user created successfully!');
  } catch (e) {
    print('❌ Error creating admin user: $e');
  }
}