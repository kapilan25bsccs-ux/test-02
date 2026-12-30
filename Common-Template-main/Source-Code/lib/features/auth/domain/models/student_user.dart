import 'dart:convert';
import 'dart:typed_data';

/// Account role within StudyCircle.
enum UserRole {
  student,
  teacher;

  static UserRole fromName(String? value) =>
      value == 'teacher' ? UserRole.teacher : UserRole.student;
}

/// Registered account model (student or verified teacher) for StudyCircle auth.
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
    this.role = UserRole.student,
    this.employeeId = '',
    this.specialization = '',
    this.studentId = '',
    this.phoneNumber = '',
    this.university = '',
    this.bio = '',
    this.interests = const [],
    this.selectedSubjects = const [],
    this.photoBase64,
  });

  final String id;
  final String fullName;
  final String email;
  final String department;
  final String yearLevel;
  final String passwordHash;
  final String salt;
  final DateTime createdAt;
  final UserRole role;
  final String employeeId;
  final String specialization;

  bool get isTeacher => role == UserRole.teacher;
  bool get isStudent => role == UserRole.student;

  // Optional editable personal details
  final String studentId;
  final String phoneNumber;
  final String university;
  final String bio;
  final List<String> interests;
  final List<String> selectedSubjects;
  final String? photoBase64;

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

  Uint8List? get photoBytes {
    final encoded = photoBase64;
    if (encoded == null || encoded.isEmpty) return null;
    try {
      return base64Decode(encoded);
    } on FormatException {
      return null;
    }
  }

  StudentUser copyWith({
    String? fullName,
    String? department,
    String? yearLevel,
    String? studentId,
    String? employeeId,
    String? specialization,
    String? phoneNumber,
    String? university,
    String? bio,
    List<String>? interests,
    List<String>? selectedSubjects,
    String? photoBase64,
    bool clearPhoto = false,
  }) {
    return StudentUser(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email,
      department: department ?? this.department,
      yearLevel: yearLevel ?? this.yearLevel,
      passwordHash: passwordHash,
      salt: salt,
      createdAt: createdAt,
      role: role,
      employeeId: employeeId ?? this.employeeId,
      specialization: specialization ?? this.specialization,
      studentId: studentId ?? this.studentId,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      university: university ?? this.university,
      bio: bio ?? this.bio,
      interests: interests ?? this.interests,
      selectedSubjects: selectedSubjects ?? this.selectedSubjects,
      photoBase64: clearPhoto ? null : (photoBase64 ?? this.photoBase64),
    );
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
        'role': role.name,
        'employeeId': employeeId,
        'specialization': specialization,
        'studentId': studentId,
        'phoneNumber': phoneNumber,
        'university': university,
        'bio': bio,
        'interests': interests,
        'selectedSubjects': selectedSubjects,
        'photoBase64': photoBase64,
      };

  factory StudentUser.fromJson(Map<String, dynamic> json) {
    final rawInterests = json['interests'];
    final rawSubjects = json['selectedSubjects'];
    return StudentUser(
      id: json['id'] as String,
      fullName: json['fullName'] as String,
      email: json['email'] as String,
      department: json['department'] as String,
      yearLevel: json['yearLevel'] as String,
      passwordHash: json['passwordHash'] as String,
      salt: json['salt'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      role: UserRole.fromName(json['role'] as String?),
      employeeId: (json['employeeId'] as String?) ?? '',
      specialization: (json['specialization'] as String?) ?? '',
      studentId: (json['studentId'] as String?) ?? '',
      phoneNumber: (json['phoneNumber'] as String?) ?? '',
      university: (json['university'] as String?) ?? '',
      bio: (json['bio'] as String?) ?? '',
      interests: rawInterests is List
          ? rawInterests.whereType<String>().toList()
          : const [],
      selectedSubjects: rawSubjects is List
          ? rawSubjects.whereType<String>().toList()
          : const [],
      photoBase64: json['photoBase64'] as String?,
    );
  }

  @override
  String toString() =>
      'StudentUser(id: $id, fullName: $fullName, email: $email, '
      'department: $department, yearLevel: $yearLevel)';
}
