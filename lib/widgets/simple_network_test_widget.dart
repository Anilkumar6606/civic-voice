import 'package:flutter/material.dart';
import '../utils/network_helper.dart';
import '../utils/env_config.dart';

class SimpleNetworkTestWidget extends StatefulWidget {
  const SimpleNetworkTestWidget({Key? key}) : super(key: key);

  @override
  State<SimpleNetworkTestWidget> createState() => _SimpleNetworkTestWidgetState();
}

class _SimpleNetworkTestWidgetState extends State<SimpleNetworkTestWidget> {
  String _testResult = 'Tap to test network connectivity';
  bool _isLoading = false;

  Future<void> _testConnectivity() async {
    setState(() {
      _isLoading = true;
      _testResult = 'Testing...';
    });

    try {
      final canReachSupabase = await NetworkHelper.canReachSupabase(EnvConfig.supabaseUrl);
      
      setState(() {
        _testResult = canReachSupabase 
          ? '✅ Supabase connection successful!' 
          : '❌ Cannot reach Supabase server';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _testResult = '❌ Test failed: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Network Test',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(_testResult),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isLoading ? null : _testConnectivity,
              child: _isLoading 
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Test Connection'),
            ),
          ],
        ),
      ),
    );
  }
}