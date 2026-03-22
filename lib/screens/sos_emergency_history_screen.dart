import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/emergency_notification.dart';
import '../models/sos_settings.dart';
import '../services/sos_service.dart';
import '../services/sos_settings_service.dart';
import '../utils/theme.dart';

class SOSEmergencyHistoryScreen extends StatefulWidget {
  const SOSEmergencyHistoryScreen({Key? key}) : super(key: key);

  @override
  State<SOSEmergencyHistoryScreen> createState() =>
      _SOSEmergencyHistoryScreenState();
}

class _SOSEmergencyHistoryScreenState extends State<SOSEmergencyHistoryScreen> {
  late Future<List<EmergencyNotification>> _emergencysFuture;
  late SOSSettings _sosSettings;
  bool _isLoadingSettings = true;
  final _guardianPhoneController = TextEditingController();
  final _policePhoneController = TextEditingController();
  final _firePhoneController = TextEditingController();
  final _hospitalPhoneController = TextEditingController();
  final _doctorPhoneController = TextEditingController();
  List<String> _selectedMessageTypes = [];

  @override
  void initState() {
    super.initState();
    try {
      _loadEmergencies();
      _loadSOSSettings();
    } catch (e) {
      print('❌ Error in initState: $e');
    }
  }

  /// Reload emergencies
  void _reloadEmergencies() {
    print('🔄 Reloading SOS history...');
    _loadEmergencies();
  }

  Future<void> _loadSOSSettings() async {
    try {
      final settings = await SOSSettingsService.loadSettings();
      setState(() {
        _sosSettings = settings;
        _guardianPhoneController.text = settings.guardianPhoneNumber;
        _policePhoneController.text = settings.policePhoneNumber;
        _firePhoneController.text = settings.firePhoneNumber;
        _hospitalPhoneController.text = settings.hospitalPhoneNumber;
        _doctorPhoneController.text = settings.doctorPhoneNumber;
        _selectedMessageTypes = List.from(settings.selectedMessageTypes);
        _isLoadingSettings = false;
      });
    } catch (e) {
      print('❌ Error loading SOS settings: $e');
      setState(() => _isLoadingSettings = false);
    }
  }

  void _loadEmergencies() {
    _emergencysFuture = _fetchEmergencies();
  }

  Future<void> _debugCheckSOSHistory() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user == null) {
        String debugOutput =
            '❌ User not authenticated - Cannot check database\n';
        debugOutput += 'Please log in first, then check again.';
        if (mounted) _showDebugDialog(debugOutput);
        return;
      }

      final userId = user.id;
      String debugOutput = '';

      debugOutput = '📋 Debugging SOS History\n';
      debugOutput += '═══════════════════════════\n';
      debugOutput += '👤 Auth User ID: $userId\n';
      debugOutput += '📧 Email: ${user.email ?? "N/A"}\n';
      debugOutput += '✅ User is authenticated\n\n';

      // Check sos_history table
      debugOutput += '=== sos_history Table ===\n';
      try {
        final sosHistory = await supabase
            .from('sos_history')
            .select()
            .eq('user_id', userId)
            .order('created_at', ascending: false)
            .limit(10);
        debugOutput += '✅ Table exists & readable\n';
        debugOutput += '📊 Records found: ${sosHistory.length}\n';
        if (sosHistory.isNotEmpty) {
          debugOutput += '\n--- Latest Record ---\n';
          final record = sosHistory.first;
          debugOutput += 'ID: ${record['id']}\n';
          debugOutput += 'Name: ${record['user_name']}\n';
          debugOutput += 'Message: ${record['message']}\n';
          debugOutput += 'Created: ${record['created_at']}\n';
          debugOutput += 'Location: ${record['location_url'] ?? "N/A"}\n';
        }
      } catch (e) {
        debugOutput += '⚠️ Error accessing table: $e\n';
        // Check if table exists at all
        if (e.toString().contains('relation') &&
            e.toString().contains('does not exist')) {
          debugOutput += '   → Table may not exist. Check Supabase schema.\n';
        } else if (e.toString().contains('row level security')) {
          debugOutput +=
              '   → RLS policy blocking access. Fix policies in Supabase.\n';
        }
      }

      // Check emergency_notifications table
      debugOutput += '\n=== emergency_notifications Table ===\n';
      try {
        final emergencyNotifs = await supabase
            .from('emergency_notifications')
            .select()
            .eq('user_id', userId)
            .order('created_at', ascending: false)
            .limit(10);
        debugOutput += '✅ Table exists & readable\n';
        debugOutput += '📊 Records found: ${emergencyNotifs.length}\n';
        if (emergencyNotifs.isNotEmpty) {
          debugOutput += '\n--- Latest Record ---\n';
          final record = emergencyNotifs.first;
          debugOutput += 'ID: ${record['id']}\n';
          debugOutput += 'Name: ${record['user_name']}\n';
          debugOutput += 'Type: ${record['emergency_type'] ?? "N/A"}\n';
          debugOutput += 'Created: ${record['created_at']}\n';
        }
      } catch (e) {
        debugOutput += '⚠️ Error accessing table: $e\n';
        if (e.toString().contains('relation') &&
            e.toString().contains('does not exist')) {
          debugOutput += '   → Table may not exist. Check Supabase schema.\n';
        } else if (e.toString().contains('row level security')) {
          debugOutput +=
              '   → RLS policy blocking access. Fix policies in Supabase.\n';
        }
      }

      // Show total count from both tables
      debugOutput += '\n=== Summary ===\n';
      try {
        final allSOS = await supabase
            .from('sos_history')
            .select()
            .eq('user_id', userId);
        final allEmerg = await supabase
            .from('emergency_notifications')
            .select()
            .eq('user_id', userId);
        final total = allSOS.length + allEmerg.length;
        if (total == 0) {
          debugOutput += '❌ No SOS history found\n';
          debugOutput += '→ No SOS triggered yet, or\n';
          debugOutput += '→ Data exists but user_id mismatch\n';
          debugOutput += '→ Check if SOS button actually saves data\n';
        } else {
          debugOutput += '✅ Total records: $total\n';
          debugOutput += '→ Data exists! Check if UI refreshes.\n';
        }
      } catch (e) {
        debugOutput += '⚠️ Could not count total records: $e\n';
      }

      print(debugOutput);
      if (mounted) _showDebugDialog(debugOutput);
    } catch (e) {
      print('❌ Debug error: $e');
      if (mounted) _showDebugDialog('❌ Debug error: $e');
    }
  }

  void _showDebugDialog(String debugInfo) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('🔍 Database Debug Info'),
        content: SingleChildScrollView(
          child: Text(
            debugInfo,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () {
              // Copy to clipboard
              final data = ClipboardData(text: debugInfo);
              Clipboard.setData(data);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('✅ Copied to clipboard')),
              );
            },
            child: const Text('Copy'),
          ),
        ],
      ),
    );
  }

  Future<List<EmergencyNotification>> _fetchEmergencies() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user == null) {
        print('❌ User not authenticated - cannot fetch emergencies');
        return [];
      }

      final userId = user.id;
      print('🔍 Fetching emergencies for user: $userId (${user.email})');

      // Try emergency_notifications table FIRST (where data is currently saved)
      try {
        final response = await supabase
            .from('emergency_notifications')
            .select()
            .eq('user_id', userId)
            .order('created_at', ascending: false)
            .limit(50);

        print(
          '✅ emergency_notifications query completed - Records: ${response.length}',
        );
        if (response.isNotEmpty) {
          print('📊 Sample record: ${response.first}');
        }

        if (response.isNotEmpty) {
          print(
            '✅ Fetched ${response.length} SOS alerts from emergency_notifications',
          );
          final List<EmergencyNotification> emergencies = (response as List)
              .map(
                (e) => EmergencyNotification.fromMap(e as Map<String, dynamic>),
              )
              .toList();
          print('✅ Converted ${emergencies.length} records successfully');
          return emergencies;
        }
      } catch (e) {
        print('⚠️ emergency_notifications table error, trying sos_history: $e');
      }

      // Fallback to sos_history table
      try {
        final response = await supabase
            .from('sos_history')
            .select()
            .eq('user_id', userId)
            .order('created_at', ascending: false)
            .limit(50);

        print(
          '✅ sos_history query completed - Records returned: ${response.length}',
        );
        if (response.isNotEmpty) {
          print('📊 Sample record: ${response.first}');
        }

        if (response.isNotEmpty) {
          print('✅ Fetched ${response.length} SOS alerts from sos_history');
          // Convert sos_history records to EmergencyNotification format
          final List<EmergencyNotification> sosHistoryAlerts =
              (response as List)
                  .map((item) {
                    try {
                      return EmergencyNotification(
                        id: item['id'] ?? const Uuid().v4(),
                        userId: item['user_id'] ?? userId,
                        userName: item['user_name'] ?? 'User',
                        userPhotoUrl: null,
                        userPhone: item['user_phone'] ?? '',
                        userEmail: '',
                        emergencyType: 'sos',
                        description: item['message'] ?? 'SOS Alert',
                        latitude: 0.0,
                        longitude: 0.0,
                        address: item['location_url'] ?? 'Unknown',
                        emoji: '🚨',
                        createdAt: item['created_at'] != null
                            ? (DateTime.tryParse(item['created_at']) ??
                                  DateTime.now())
                            : DateTime.now(),
                        notifiedTo: (item['recipients'] ?? '')
                            .split(',')
                            .where((e) => e.isNotEmpty)
                            .toList(),
                      );
                    } catch (e) {
                      print('⚠️ Error converting SOS record: $e');
                      return null;
                    }
                  })
                  .whereType<EmergencyNotification>()
                  .toList();
          print('✅ Converted ${sosHistoryAlerts.length} records successfully');
          return sosHistoryAlerts;
        }
      } catch (e) {
        print('⚠️ sos_history table error: $e');
      }

      print('⚠️ No records found in either table for user: $userId');
      return [];
    } catch (e) {
      print('❌ Error fetching emergencies: $e');
      return [];
    }
  }

  Future<void> _saveSOSSettings() async {
    _sosSettings.guardianPhoneNumber = _guardianPhoneController.text;
    _sosSettings.policePhoneNumber = _policePhoneController.text;
    _sosSettings.firePhoneNumber = _firePhoneController.text;
    _sosSettings.hospitalPhoneNumber = _hospitalPhoneController.text;
    _sosSettings.doctorPhoneNumber = _doctorPhoneController.text;
    _sosSettings.selectedMessageTypes = _selectedMessageTypes;

    // Save to local storage
    final success = await SOSSettingsService.saveSettings(_sosSettings);

    // Also save guardian phone to database
    if (success && _guardianPhoneController.text.isNotEmpty) {
      await _saveGuardianPhoneToDatabase(_guardianPhoneController.text);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success ? '✅ SOS Settings saved' : '❌ Error saving settings',
          ),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }
  }

  /// Save guardian phone number to database
  Future<void> _saveGuardianPhoneToDatabase(String phoneNumber) async {
    try {
      final supabase = Supabase.instance.client;
      final userId = supabase.auth.currentUser?.id;

      if (userId == null) {
        print('❌ User not authenticated');
        return;
      }

      // Update user profile with guardian phone number
      await supabase
          .from('profiles')
          .update({
            'guardian_phone': phoneNumber,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId);

      print('✅ Guardian phone number saved to database: $phoneNumber');
    } catch (e) {
      print('❌ Error saving guardian phone to database: $e');
    }
  }

  Future<void> _addContact() async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Emergency Contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'Contact Name',
                hintText: 'e.g., Mom, Dad, Sister',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Phone Number',
                hintText: '+1 (555) 123-4567',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (nameController.text.isEmpty || phoneController.text.isEmpty) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please fill all fields')),
                  );
                }
                return;
              }

              final contact = SOSContact(
                id: const Uuid().v4(),
                name: nameController.text,
                phoneNumber: phoneController.text,
              );

              final success = await SOSSettingsService.saveContact(contact);
              if (mounted) {
                Navigator.pop(context);
                if (success) {
                  _loadSOSSettings();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('✅ Contact added')),
                  );
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentNumberField(
    String departmentName,
    String icon,
    TextEditingController controller,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          departmentName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: 'Phone Number',
            hintText: 'Enter $departmentName number',
            prefixIcon: const Icon(Icons.phone),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  void _showRangeManagementDialog() {
    int selectedRange = 100; // Default 100 meters

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('📍 Geo-Fence Range Management'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Set the alert radius around your location.\nWhen someone is within this range and triggers SOS, you and enabled contacts will receive alerts automatically.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Column(
                  children: [
                    Text(
                      '$selectedRange Meters',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Slider(
                      value: selectedRange.toDouble(),
                      min: 50,
                      max: 1000,
                      divisions: 19,
                      label: '$selectedRange m',
                      onChanged: (value) {
                        setState(() => selectedRange = value.toInt());
                      },
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton(
                          onPressed: () => setState(() => selectedRange = 50),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selectedRange == 50
                                ? Colors.blue
                                : Colors.grey[300],
                            foregroundColor: selectedRange == 50
                                ? Colors.white
                                : Colors.black,
                          ),
                          child: const Text('50m'),
                        ),
                        ElevatedButton(
                          onPressed: () => setState(() => selectedRange = 100),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selectedRange == 100
                                ? Colors.blue
                                : Colors.grey[300],
                            foregroundColor: selectedRange == 100
                                ? Colors.white
                                : Colors.black,
                          ),
                          child: const Text('100m'),
                        ),
                        ElevatedButton(
                          onPressed: () => setState(() => selectedRange = 500),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selectedRange == 500
                                ? Colors.blue
                                : Colors.grey[300],
                            foregroundColor: selectedRange == 500
                                ? Colors.white
                                : Colors.black,
                          ),
                          child: const Text('500m'),
                        ),
                        ElevatedButton(
                          onPressed: () => setState(() => selectedRange = 1000),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selectedRange == 1000
                                ? Colors.blue
                                : Colors.grey[300],
                            foregroundColor: selectedRange == 1000
                                ? Colors.white
                                : Colors.black,
                          ),
                          child: const Text('1km'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange[200]!),
                ),
                child: const Text(
                  '⚠️ Alerts will be sent to Guardian and enabled emergency contacts when SOS is triggered within this range.',
                  style: TextStyle(fontSize: 11, color: Colors.orange),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('✅ Alert range set to $selectedRange meters'),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('Save Range'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSOSSettingsModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) => SingleChildScrollView(
            controller: scrollController,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Title
                  const Text(
                    '⚙️ SOS Settings',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 24),

                  // Emergency Department Numbers Section
                  _buildSectionTitle('🚨 Emergency Department Numbers'),
                  const SizedBox(height: 12),
                  _buildDepartmentNumberField(
                    'Fire Department',
                    '📍 Fire',
                    _firePhoneController,
                  ),
                  _buildDepartmentNumberField(
                    'Police Department',
                    '📍 Police',
                    _policePhoneController,
                  ),
                  _buildDepartmentNumberField(
                    'Hospital/Ambulance',
                    '🏥 Ambulance',
                    _hospitalPhoneController,
                  ),
                  _buildDepartmentNumberField(
                    'Other Emergency (Doctor/Specialist)',
                    '👨‍⚕️ Doctor',
                    _doctorPhoneController,
                  ),
                  const SizedBox(height: 24),

                  // Department Toggle Section
                  _buildSectionTitle('📱 Enable/Disable Departments'),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('🚒 Police Department'),
                    subtitle: const Text('Send alerts to Police'),
                    value: _sosSettings.enablePolice,
                    onChanged: (value) {
                      setState(() => _sosSettings.enablePolice = value);
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('🔥 Fire Department'),
                    subtitle: const Text('Send alerts to Fire'),
                    value: _sosSettings.enableFire,
                    onChanged: (value) {
                      setState(() => _sosSettings.enableFire = value);
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('🏥 Hospital/Ambulance'),
                    subtitle: const Text('Send alerts to Hospital'),
                    value: _sosSettings.enableHospital,
                    onChanged: (value) {
                      setState(() => _sosSettings.enableHospital = value);
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('👨‍⚕️ Doctor/Specialist'),
                    subtitle: const Text('Send alerts to Doctor'),
                    value: _sosSettings.enableDoctor,
                    onChanged: (value) {
                      setState(() => _sosSettings.enableDoctor = value);
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveSOSSettings,
                      icon: const Icon(Icons.save),
                      label: const Text('Save Department Settings'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Guardian Information Section
                  _buildSectionTitle(
                    '👨‍👩‍👧 Guardian Emergency Contact (IMPORTANT)',
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      border: Border.all(color: Colors.red, width: 2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      '⚠️ This phone number will receive emergency SMS and calls when you tap SOS button twice',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _guardianPhoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Guardian Phone Number',
                      hintText: 'e.g., +91 9876543210',
                      prefixIcon: const Icon(Icons.phone, color: Colors.red),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Colors.red,
                          width: 2,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Colors.red,
                          width: 2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Colors.red,
                          width: 3,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveSOSSettings,
                      icon: const Icon(Icons.save),
                      label: const Text(
                        'Save Guardian Phone (Local + Database)',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Message Types Section
                  _buildSectionTitle('📨 Alert Message Types'),
                  const SizedBox(height: 12),
                  ...SOSMessageType.allTypes.map((type) {
                    return CheckboxListTile(
                      title: Text(SOSMessageType.getLabel(type)),
                      value: _selectedMessageTypes.contains(type),
                      onChanged: (value) {
                        setState(() {
                          if (value ?? false) {
                            _selectedMessageTypes.add(type);
                          } else {
                            _selectedMessageTypes.remove(type);
                          }
                        });
                      },
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    );
                  }).toList(),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveSOSSettings,
                      icon: const Icon(Icons.save),
                      label: const Text('Save Message Types'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Emergency Contacts Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildSectionTitle('📞 Emergency Contacts'),
                      ElevatedButton.icon(
                        onPressed: _addContact,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (_sosSettings.contacts.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: Text(
                            'No contacts added yet.\nAdd a contact to enable SOS alerts.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    ..._sosSettings.contacts.map((contact) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          child: ExpansionTile(
                            title: Text(contact.name),
                            subtitle: Text(contact.phoneNumber),
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CheckboxListTile(
                                      title: const Text('Can Send Message'),
                                      value: contact.canSendMessage,
                                      onChanged: (value) async {
                                        contact.canSendMessage = value ?? true;
                                        await SOSSettingsService.saveContact(
                                          contact,
                                        );
                                        _loadSOSSettings();
                                      },
                                    ),
                                    CheckboxListTile(
                                      title: const Text('Can Make Call'),
                                      value: contact.canMakeCall,
                                      onChanged: (value) async {
                                        contact.canMakeCall = value ?? true;
                                        await SOSSettingsService.saveContact(
                                          contact,
                                        );
                                        _loadSOSSettings();
                                      },
                                    ),
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        onPressed: () async {
                                          await SOSSettingsService.deleteContact(
                                            contact.id,
                                          );
                                          _loadSOSSettings();
                                          if (mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  '✅ Contact deleted',
                                                ),
                                              ),
                                            );
                                          }
                                        },
                                        icon: const Icon(Icons.delete),
                                        label: const Text('Delete'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  const SizedBox(height: 24),

                  // Auto-activation Settings
                  _buildSectionTitle('⚙️ Auto Activation'),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Auto Send Messages on Double Tap'),
                    value: _sosSettings.enableAutoMessage,
                    onChanged: (value) async {
                      setState(() => _sosSettings.enableAutoMessage = value);
                      await SOSSettingsService.saveSettings(_sosSettings);
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Auto Make Call on Double Tap'),
                    value: _sosSettings.enableAutoCall,
                    onChanged: (value) async {
                      setState(() => _sosSettings.enableAutoCall = value);
                      await SOSSettingsService.saveSettings(_sosSettings);
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🚨 SOS Functions'),
        centerTitle: true,
        backgroundColor: Colors.red.shade50,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.red),
            tooltip: 'Refresh SOS History',
            onPressed: () {
              setState(() {
                _loadEmergencies();
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('🔄 Refreshing SOS History...'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.grey),
            onSelected: (value) {
              if (value == 'settings') {
                _showSOSSettingsModal();
              } else if (value == 'refresh') {
                setState(() {
                  _loadEmergencies();
                });
              } else if (value == 'debug') {
                _debugCheckSOSHistory();
              }
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              const PopupMenuItem<String>(
                value: 'refresh',
                child: Row(
                  children: [
                    Icon(Icons.refresh, color: Colors.blue),
                    SizedBox(width: 12),
                    Text('Refresh History'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: 'debug',
                child: Row(
                  children: [
                    Icon(Icons.bug_report, color: Colors.orange),
                    SizedBox(width: 12),
                    Text('Check Database'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings, color: Colors.grey),
                    SizedBox(width: 12),
                    Text('SOS Settings'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: FutureBuilder<List<EmergencyNotification>>(
        future: _emergencysFuture,
        builder: (context, snapshot) {
          try {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Loading SOS History...'),
                  ],
                ),
              );
            }

            if (snapshot.hasError) {
              print('❌ FutureBuilder Error: ${snapshot.error}');
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error, size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    const Text('Error loading emergencies'),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _loadEmergencies();
                        });
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            final emergencies = snapshot.data ?? [];

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Safety Alerts Section (moved from top banner)
                _buildSafetyAlertsSection(),
                const SizedBox(height: 24),
                // Emergency Alerts Header
                if (emergencies.isNotEmpty) ...[
                  _buildSectionTitle('🚨 Emergency Alerts History'),
                  const SizedBox(height: 12),
                ] else ...[
                  const SizedBox(height: 32),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle,
                          size: 80,
                          color: Colors.green[400],
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'No Emergency Alerts Yet',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Your safety is our priority',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 32),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.blue[200]!),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.info,
                                    color: Colors.blue,
                                    size: 20,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'To Trigger an SOS Alert:',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const Padding(
                                padding: EdgeInsets.only(left: 28),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('1. Configure your Guardian phone'),
                                    SizedBox(height: 8),
                                    Text('2. Go to the Feed page'),
                                    SizedBox(height: 8),
                                    Text(
                                      '3. Click the SOS button on the right edge',
                                    ),
                                    SizedBox(height: 8),
                                    Text('4. Tap twice within 2 seconds'),
                                    SizedBox(height: 8),
                                    Text(
                                      '5. Emergency alert will appear here!',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: _showSOSSettingsModal,
                          icon: const Icon(Icons.settings),
                          label: const Text('Configure Guardian Now'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                // Emergency Cards
                ...emergencies
                    .map((emergency) => _buildEmergencyCard(emergency))
                    .toList(),
              ],
            );
          } catch (e) {
            print('❌ Build error: $e');
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  const Text('Unexpected error'),
                  const SizedBox(height: 8),
                  Text(e.toString()),
                ],
              ),
            );
          }
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pop(context);
        },
        tooltip: 'Back to Profile',
        child: const Icon(Icons.close),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildSafetyAlertsSection() {
    return GestureDetector(
      onTap: () {
        // Show location range when tapped
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('📍 Safety Alert Coverage'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your location is being monitored for safety alerts.',
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '✅ Geo-fence Monitoring',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '• Current Coverage: Your current location',
                        style: TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '• Alert Range: 100M - 500M radius',
                        style: TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '• Monitoring: 24/7 Active',
                        style: TextStyle(fontSize: 12, color: Colors.green),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF4CAF50), // Green
              Color(0xFF2E7D32), // Dark green
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.location_on,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Safety Alerts Active',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap to view coverage range',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.settings, color: Colors.white70, size: 20),
              onPressed: _showSOSSettingsModal,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyCard(EmergencyNotification emergency) {
    final createdAt = emergency.createdAt.toLocal();
    final timeAgo = _getTimeAgo(createdAt);
    final formattedTime = _formatDateTime(createdAt);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border(
            left: BorderSide(
              color: _getEmergencyColor(emergency.emergencyType),
              width: 4,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with emergency type and time
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              emergency.emoji,
                              style: const TextStyle(fontSize: 24),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${emergency.emergencyType.toUpperCase()} Alert',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 14,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              formattedTime,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              timeAgo,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[500],
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Chip(
                    label: const Text('Sent'),
                    backgroundColor: Colors.green[100],
                    labelStyle: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),

              // Sender Information
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.person,
                      color: Colors.blue[700],
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sent By',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        Text(
                          'You',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Location
              if (emergency.address.isNotEmpty)
                Row(
                  children: [
                    Icon(Icons.location_on, size: 18, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        emergency.address,
                        style: TextStyle(color: Colors.grey[700]),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

              if (emergency.address.isNotEmpty && emergency.description != null)
                const SizedBox(height: 12),

              // Description
              if (emergency.description != null &&
                  emergency.description!.isNotEmpty)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.description, size: 18, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        emergency.description!,
                        style: TextStyle(color: Colors.grey[700]),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

              if ((emergency.description != null &&
                      emergency.description!.isNotEmpty) ||
                  emergency.address.isNotEmpty)
                const SizedBox(height: 12),

              // Notified to (Receivers)
              if (emergency.notifiedTo.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.orange[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.rss_feed,
                            color: Colors.orange[700],
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Notification Sent To:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: emergency.notifiedTo
                          .map(
                            (role) => Chip(
                              label: Text(
                                _formatRole(role),
                                style: const TextStyle(fontSize: 12),
                              ),
                              backgroundColor: Colors.blue[100],
                              labelStyle: const TextStyle(color: Colors.blue),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              avatar: Icon(
                                _getRoleIcon(role),
                                size: 16,
                                color: Colors.blue,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return dateTime.toString().split(' ')[0];
    }
  }

  Color _getEmergencyColor(String type) {
    switch (type.toLowerCase()) {
      case 'accident':
        return Colors.orange;
      case 'medical':
        return Colors.red;
      case 'fire':
        return Colors.orange;
      case 'crime':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _formatRole(String role) {
    final roleMap = {
      'police': '🚔 Police',
      'hospital': '⚕️ Hospital',
      'reporter': '📰 Reporter',
      'admin': '👨‍💼 Admin',
      'nearby_users': '👥 Nearby Users',
    };
    return roleMap[role] ?? role;
  }

  IconData _getRoleIcon(String role) {
    final iconMap = {
      'police': Icons.local_police,
      'hospital': Icons.local_hospital,
      'reporter': Icons.article,
      'admin': Icons.admin_panel_settings,
      'nearby_users': Icons.people,
    };
    return iconMap[role] ?? Icons.person;
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _guardianPhoneController.dispose();
    _policePhoneController.dispose();
    _firePhoneController.dispose();
    _hospitalPhoneController.dispose();
    _doctorPhoneController.dispose();
    super.dispose();
  }
}
