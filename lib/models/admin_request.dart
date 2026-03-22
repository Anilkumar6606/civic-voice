class AdminRequest {
  final String id;
  final String userId;
  final String email;
  final String fullName;
  final String department;
  final String requestedRole;
  final String status; // pending, approved, rejected
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final String? reviewNotes;
  final String? phoneNumber;
  final String? employeeId;
  final String? qualification;
  final String? experience;

  AdminRequest({
    required this.id,
    required this.userId,
    required this.email,
    required this.fullName,
    required this.department,
    required this.requestedRole,
    required this.status,
    required this.createdAt,
    this.reviewedAt,
    this.reviewedBy,
    this.reviewNotes,
    this.phoneNumber,
    this.employeeId,
    this.qualification,
    this.experience,
  });

  factory AdminRequest.fromMap(Map<String, dynamic> data) {
    return AdminRequest(
      id: data['id'] ?? '',
      userId: data['user_id'] ?? '',
      email: data['email'] ?? '',
      fullName: data['full_name'] ?? '',
      department: data['department'] ?? '',
      requestedRole: data['requested_role'] ?? '',
      status: data['status'] ?? 'pending',
      createdAt: DateTime.parse(data['created_at']),
      reviewedAt: data['reviewed_at'] != null
          ? DateTime.parse(data['reviewed_at'])
          : null,
      reviewedBy: data['reviewed_by'],
      reviewNotes: data['review_notes'],
      phoneNumber: data['phone_number'],
      employeeId: data['employee_id'],
      qualification: data['qualification'],
      experience: data['experience'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id.isNotEmpty) 'id': id,
      'user_id': userId,
      'email': email,
      'full_name': fullName,
      'department': department,
      'requested_role': requestedRole,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      if (reviewedAt != null) 'reviewed_at': reviewedAt!.toIso8601String(),
      if (reviewedBy != null) 'reviewed_by': reviewedBy,
      if (reviewNotes != null) 'review_notes': reviewNotes,
      if (phoneNumber != null) 'phone_number': phoneNumber,
      if (employeeId != null) 'employee_id': employeeId,
      if (qualification != null) 'qualification': qualification,
      if (experience != null) 'experience': experience,
    };
  }

  AdminRequest copyWith({
    String? id,
    String? userId,
    String? email,
    String? fullName,
    String? department,
    String? requestedRole,
    String? status,
    DateTime? createdAt,
    DateTime? reviewedAt,
    String? reviewedBy,
    String? reviewNotes,
    String? phoneNumber,
    String? employeeId,
    String? qualification,
    String? experience,
  }) {
    return AdminRequest(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      department: department ?? this.department,
      requestedRole: requestedRole ?? this.requestedRole,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewNotes: reviewNotes ?? this.reviewNotes,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      employeeId: employeeId ?? this.employeeId,
      qualification: qualification ?? this.qualification,
      experience: experience ?? this.experience,
    );
  }

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
}

// Department enumeration
enum Department {
  publicWorks('Public Works Department (PWD)'),
  waterSupplySewerage('Water Supply & Sewerage Department'),
  electricity('Electricity Department'),
  sanitationWaste('Sanitation & Waste Management Department'),
  traffic('Traffic Department'),
  lawOrderPolice('Law & Order (Police) Department'),
  environmentParks('Environment & Parks Department'),
  publicHealth('Public Health Department');

  const Department(this.displayName);
  final String displayName;

  static Department? fromString(String value) {
    for (Department dept in Department.values) {
      if (dept.name == value || dept.displayName == value) {
        return dept;
      }
    }
    return null;
  }
}

// Admin role enumeration
enum AdminRole {
  departmentAdmin('Department Admin'),
  supervisor('Supervisor'),
  coordinator('Coordinator');

  const AdminRole(this.displayName);
  final String displayName;

  static AdminRole? fromString(String value) {
    for (AdminRole role in AdminRole.values) {
      if (role.name == value || role.displayName == value) {
        return role;
      }
    }
    return null;
  }
}
