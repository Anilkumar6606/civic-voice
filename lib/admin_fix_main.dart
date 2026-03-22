import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'emergency_admin_setup.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(AdminFixApp());
}

class AdminFixApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Admin Fix',
      home: AdminFixScreen(),
    );
  }
}

class AdminFixScreen extends StatefulWidget {
  @override
  _AdminFixScreenState createState() => _AdminFixScreenState();
}

class _AdminFixScreenState extends State<AdminFixScreen> {
  String _message = 'Ready to fix admin access';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Emergency Admin Setup'),
        backgroundColor: Colors.red,
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.admin_panel_settings, size: 100, color: Colors.blue),
              SizedBox(height: 20),
              Text(
                'Emergency Admin Setup',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 20),
              Text(
                _message,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(height: 40),
              ElevatedButton(
                onPressed: _makeCurrentUserAdmin,
                child: Text('Make Current User Admin'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                ),
              ),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: _createDefaultAdmin,
                child: Text('Create Default Admin'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _makeCurrentUserAdmin() async {
    setState(() {
      _message = 'Making current user admin...';
    });

    try {
      await EmergencyAdminSetup.makeCurrentUserAdmin();
      setState(() {
        _message = '✅ Success! Current user is now admin. Refresh your app!';
      });
    } catch (e) {
      setState(() {
        _message = '❌ Error: $e';
      });
    }
  }

  void _createDefaultAdmin() async {
    setState(() {
      _message = 'Creating default admin...';
    });

    try {
      await EmergencyAdminSetup.createDefaultAdmin();
      setState(() {
        _message = '✅ Success! Default admin created. Login with admin@gmail.com / Admin123!';
      });
    } catch (e) {
      setState(() {
        _message = '❌ Error: $e';
      });
    }
  }
}