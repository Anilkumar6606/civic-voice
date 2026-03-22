import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/sos_settings.dart';
import '../services/sos_settings_service.dart';
import '../utils/theme.dart';

class SOSSettingsScreen extends StatefulWidget {
  const SOSSettingsScreen({Key? key}) : super(key: key);

  @override
  State<SOSSettingsScreen> createState() => _SOSSettingsScreenState();
}

class _SOSSettingsScreenState extends State<SOSSettingsScreen> {
  late SOSSettings _settings;
  bool _isLoading = true;
  final _guardianPhoneController = TextEditingController();
  List<String> _selectedMessageTypes = [];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await SOSSettingsService.loadSettings();
    setState(() {
      _settings = settings;
      _guardianPhoneController.text = settings.guardianPhoneNumber;
      _selectedMessageTypes = List.from(settings.selectedMessageTypes);
      _isLoading = false;
    });
  }

  Future<void> _saveSettings() async {
    _settings.guardianPhoneNumber = _guardianPhoneController.text;
    _settings.selectedMessageTypes = _selectedMessageTypes;

    final success = await SOSSettingsService.saveSettings(_settings);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success ? '✅ Settings saved' : '❌ Error saving settings',
          ),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }
  }

  Future<void> _addContact() async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add New Contact'),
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
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please fill all fields')),
                );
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
                  _loadSettings();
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('🚨 SOS Settings'),
        centerTitle: true,
        backgroundColor: Colors.red.shade50,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Guardian Phone Number Section
              _buildSectionTitle('👨‍👩‍👧 Guardian Information'),
              const SizedBox(height: 12),
              TextField(
                controller: _guardianPhoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Guardian Phone Number',
                  hintText: 'Enter phone number to send messages to',
                  prefixIcon: const Icon(Icons.phone),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.save, color: Colors.green),
                    onPressed: _saveSettings,
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Message Type Selection Section
              _buildSectionTitle('📨 Message Types'),
              const SizedBox(height: 12),
              ...SOSMessageType.allTypes.map((type) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: CheckboxListTile(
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
                  ),
                );
              }).toList(),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _saveSettings,
                  icon: const Icon(Icons.save),
                  label: const Text('Save Message Types'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Contacts Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSectionTitle('📞 Emergency Contacts'),
                  ElevatedButton.icon(
                    onPressed: _addContact,
                    icon: const Icon(Icons.add),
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

              if (_settings.contacts.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: Text(
                        'No contacts added yet.\nAdd a contact to enable SOS messaging.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      ),
                    ),
                  ),
                )
              else
                ..._settings.contacts.map((contact) {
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
                                    _loadSettings();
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
                                    _loadSettings();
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
                                      _loadSettings();
                                      if (mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text('✅ Contact deleted'),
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
              const SizedBox(height: 32),

              // Auto-activation Settings
              _buildSectionTitle('⚙️ Auto Activation'),
              const SizedBox(height: 12),
              SwitchListTile(
                title: const Text('Auto Send Messages on Double Tap'),
                value: _settings.enableAutoMessage,
                onChanged: (value) async {
                  _settings.enableAutoMessage = value;
                  await SOSSettingsService.saveSettings(_settings);
                  setState(() {});
                },
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              SwitchListTile(
                title: const Text('Auto Make Call on Double Tap'),
                value: _settings.enableAutoCall,
                onChanged: (value) async {
                  _settings.enableAutoCall = value;
                  await SOSSettingsService.saveSettings(_settings);
                  setState(() {});
                },
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
          ),
        ),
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

  @override
  void dispose() {
    _guardianPhoneController.dispose();
    super.dispose();
  }
}
