import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:civic_voice/services/admin_setup_service.dart';
import 'package:civic_voice/firebase_options.dart';

void main() {
  group('Admin Setup', () {
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    });

    test('Create first admin user', () async {
      try {
        print('🔧 Creating admin user...');
        await AdminConsoleHelper.createFirstAdmin();
        print('✅ Admin user created successfully!');
        print('📧 Email: admin@gmail.com');
        print('🔑 Password: Admin123!');
      } catch (e) {
        print('❌ Error: $e');
        fail('Failed to create admin user: $e');
      }
    });
  });
}