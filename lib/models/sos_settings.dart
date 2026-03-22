import 'package:flutter/foundation.dart';

class SOSSettings {
  String guardianPhoneNumber;
  String policePhoneNumber;
  String firePhoneNumber;
  String hospitalPhoneNumber;
  String doctorPhoneNumber;
  List<SOSContact> contacts;
  List<String>
  selectedMessageTypes; // ['police', 'medical', 'fire', 'ambulance', 'public_safety']
  bool enableAutoCall;
  bool enableAutoMessage;
  bool enablePolice;
  bool enableFire;
  bool enableHospital;
  bool enableDoctor;
  bool enableCallPolice;
  bool enableCallFire;
  bool enableCallHospital;
  bool enableCallDoctor;

  SOSSettings({
    this.guardianPhoneNumber = '',
    this.policePhoneNumber = '',
    this.firePhoneNumber = '',
    this.hospitalPhoneNumber = '',
    this.doctorPhoneNumber = '',
    this.contacts = const [],
    this.selectedMessageTypes = const [],
    this.enableAutoCall = true,
    this.enableAutoMessage = true,
    this.enablePolice = true,
    this.enableFire = true,
    this.enableHospital = true,
    this.enableDoctor = true,
    this.enableCallPolice = false,
    this.enableCallFire = false,
    this.enableCallHospital = false,
    this.enableCallDoctor = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'guardianPhoneNumber': guardianPhoneNumber,
      'policePhoneNumber': policePhoneNumber,
      'firePhoneNumber': firePhoneNumber,
      'hospitalPhoneNumber': hospitalPhoneNumber,
      'doctorPhoneNumber': doctorPhoneNumber,
      'contacts': contacts.map((c) => c.toJson()).toList(),
      'selectedMessageTypes': selectedMessageTypes,
      'enableAutoCall': enableAutoCall,
      'enableAutoMessage': enableAutoMessage,
      'enablePolice': enablePolice,
      'enableFire': enableFire,
      'enableHospital': enableHospital,
      'enableDoctor': enableDoctor,
      'enableCallPolice': enableCallPolice,
      'enableCallFire': enableCallFire,
      'enableCallHospital': enableCallHospital,
      'enableCallDoctor': enableCallDoctor,
    };
  }

  factory SOSSettings.fromJson(Map<String, dynamic> json) {
    return SOSSettings(
      guardianPhoneNumber: json['guardianPhoneNumber'] ?? '',
      policePhoneNumber: json['policePhoneNumber'] ?? '',
      firePhoneNumber: json['firePhoneNumber'] ?? '',
      hospitalPhoneNumber: json['hospitalPhoneNumber'] ?? '',
      doctorPhoneNumber: json['doctorPhoneNumber'] ?? '',
      contacts: json['contacts'] != null
          ? List<SOSContact>.from(
              (json['contacts'] as List).map((c) => SOSContact.fromJson(c)),
            )
          : [],
      selectedMessageTypes: List<String>.from(
        json['selectedMessageTypes'] ?? [],
      ),
      enableAutoCall: json['enableAutoCall'] ?? true,
      enableAutoMessage: json['enableAutoMessage'] ?? true,
      enablePolice: json['enablePolice'] ?? true,
      enableFire: json['enableFire'] ?? true,
      enableHospital: json['enableHospital'] ?? true,
      enableDoctor: json['enableDoctor'] ?? true,
      enableCallPolice: json['enableCallPolice'] ?? false,
      enableCallFire: json['enableCallFire'] ?? false,
      enableCallHospital: json['enableCallHospital'] ?? false,
      enableCallDoctor: json['enableCallDoctor'] ?? false,
    );
  }
}

class SOSContact {
  String id;
  String name;
  String phoneNumber;
  bool canSendMessage;
  bool canMakeCall;

  SOSContact({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.canSendMessage = true,
    this.canMakeCall = true,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phoneNumber': phoneNumber,
      'canSendMessage': canSendMessage,
      'canMakeCall': canMakeCall,
    };
  }

  factory SOSContact.fromJson(Map<String, dynamic> json) {
    return SOSContact(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      canSendMessage: json['canSendMessage'] ?? true,
      canMakeCall: json['canMakeCall'] ?? true,
    );
  }
}

class SOSMessageType {
  static const List<String> allTypes = [
    'police',
    'medical',
    'fire',
    'ambulance',
    'public_safety',
  ];

  static const Map<String, String> labels = {
    'police': '🚔 Police Department',
    'medical': '⚕️ Medical Emergency',
    'fire': '🔥 Fire Department',
    'ambulance': '🚑 Ambulance Service',
    'public_safety': '🛡️ Public Safety',
  };

  static String getLabel(String type) {
    return labels[type] ?? type;
  }
}
