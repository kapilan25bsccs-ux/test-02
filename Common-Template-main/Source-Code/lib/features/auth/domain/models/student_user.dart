/// Registered student account model for local StudyCircle authentication.
class StudentUser {
  const StudentUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.department,
    required this.yearLevel,
    required this.passwordHash,
    required this.salt,
    required this.createdAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String department;
  final String yearLevel;
  final String passwordHash;
  final String salt;
  final DateTime createdAt;

  String get firstName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'Student';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'S';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'email': email,
        'department': department,
        'yearLevel': yearLevel,
        'passwordHash': passwordHash,
        'salt': salt,
        'createdAt': createdAt.toIso8601String(),
      };

  factory StudentUser.fromJson(Map<String, dynamic> json) {
    return StudentUser(
      id: json['id'] as String,
      fullName: json['fullName'] as String,
      email: json['email'] as String,
      department: json['department'] as String,
      yearLevel: json['yearLevel'] as String,
      passwordHash: json['passwordHash'] as String,
      salt: json['salt'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  @override
  String toString() =>
      'StudentUser(id: $id, fullName: $fullName, email: $email, '
      'department: $department, yearLevel: $yearLevel)';
}
