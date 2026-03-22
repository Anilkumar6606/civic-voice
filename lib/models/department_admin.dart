class DepartmentAdmin {
  final String id;
  final String userId;
  final String email;
  final String fullName;
  final String department;
  final String role;
  final List<String> permissions;
  final String status; // active, suspended, inactive
  final DateTime createdAt;
  final String createdBy;
  final DateTime? lastLoginAt;
  final String? phoneNumber;
  final String? employeeId;
  final String? profileImageUrl;
  final Map<String, dynamic>? metadata;

  DepartmentAdmin({
    required this.id,
    required this.userId,
    required this.email,
    required this.fullName,
    required this.department,
    required this.role,
    required this.permissions,
    required this.status,
    required this.createdAt,
    required this.createdBy,
    this.lastLoginAt,
    this.phoneNumber,
    this.employeeId,
    this.profileImageUrl,
    this.metadata,
  });

  factory DepartmentAdmin.fromMap(Map<String, dynamic> data) {
    return DepartmentAdmin(
      id: data['id'] ?? '',
      userId: data['user_id'] ?? '',
      email: data['email'] ?? '',
      fullName: data['full_name'] ?? '',
      department: data['department'] ?? '',
      role: data['role'] ?? '',
      permissions: List<String>.from(data['permissions'] ?? []),
      status: data['status'] ?? 'active',
      createdAt: DateTime.parse(data['created_at']),
      createdBy: data['created_by'] ?? '',
      lastLoginAt: data['last_login_at'] != null 
          ? DateTime.parse(data['last_login_at']) 
          : null,
      phoneNumber: data['phone_number'],
      employeeId: data['employee_id'],
      profileImageUrl: data['profile_image_url'],
      metadata: data['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id.isNotEmpty) 'id': id,
      'user_id': userId,
      'email': email,
      'full_name': fullName,
      'department': department,
      'role': role,
      'permissions': permissions,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'created_by': createdBy,
      if (lastLoginAt != null) 'last_login_at': lastLoginAt!.toIso8601String(),
      if (phoneNumber != null) 'phone_number': phoneNumber,
      if (employeeId != null) 'employee_id': employeeId,
      if (profileImageUrl != null) 'profile_image_url': profileImageUrl,
      if (metadata != null) 'metadata': metadata,
    };
  }

  DepartmentAdmin copyWith({
    String? id,
    String? userId,
    String? email,
    String? fullName,
    String? department,
    String? role,
    List<String>? permissions,
    String? status,
    DateTime? createdAt,
    String? createdBy,
    DateTime? lastLoginAt,
    String? phoneNumber,
    String? employeeId,
    String? profileImageUrl,
    Map<String, dynamic>? metadata,
  }) {
    return DepartmentAdmin(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      department: department ?? this.department,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      employeeId: employeeId ?? this.employeeId,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      metadata: metadata ?? this.metadata,
    );
  }

  // Check if admin has a specific permission
  bool hasPermission(String permission) {
    return permissions.contains(permission) || permissions.contains('all');
  }

  // Get admin status display
  String get statusDisplay {
    switch (status.toLowerCase()) {
      case 'active':
        return 'Active';
      case 'suspended':
        return 'Suspended';
      case 'inactive':
        return 'Inactive';
      default:
        return 'Unknown';
    }
  }

  // Check if admin is active
  bool get isActive => status.toLowerCase() == 'active';

  @override
  String toString() {
    return 'DepartmentAdmin(id: $id, email: $email, department: $department, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DepartmentAdmin && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

// Department statistics for analytics
class DepartmentStats {
  final String department;
  final int totalReports;
  final int pendingReports;
  final int resolvedReports;
  final int inProgressReports;
  final double resolutionRate;
  final double averageResolutionTime; // in hours
  final Map<String, int> reportsByPriority;
  final Map<String, int> reportsByCategory;
  final DateTime lastUpdated;

  DepartmentStats({
    required this.department,
    required this.totalReports,
    required this.pendingReports,
    required this.resolvedReports,
    required this.inProgressReports,
    required this.resolutionRate,
    required this.averageResolutionTime,
    required this.reportsByPriority,
    required this.reportsByCategory,
    required this.lastUpdated,
  });

  factory DepartmentStats.fromMap(Map<String, dynamic> data) {
    return DepartmentStats(
      department: data['department'] ?? '',
      totalReports: data['total_reports'] ?? 0,
      pendingReports: data['pending_reports'] ?? 0,
      resolvedReports: data['resolved_reports'] ?? 0,
      inProgressReports: data['in_progress_reports'] ?? 0,
      resolutionRate: (data['resolution_rate'] ?? 0.0).toDouble(),
      averageResolutionTime: (data['average_resolution_time'] ?? 0.0).toDouble(),
      reportsByPriority: Map<String, int>.from(data['reports_by_priority'] ?? {}),
      reportsByCategory: Map<String, int>.from(data['reports_by_category'] ?? {}),
      lastUpdated: DateTime.parse(data['last_updated']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'department': department,
      'total_reports': totalReports,
      'pending_reports': pendingReports,
      'resolved_reports': resolvedReports,
      'in_progress_reports': inProgressReports,
      'resolution_rate': resolutionRate,
      'average_resolution_time': averageResolutionTime,
      'reports_by_priority': reportsByPriority,
      'reports_by_category': reportsByCategory,
      'last_updated': lastUpdated.toIso8601String(),
    };
  }
}