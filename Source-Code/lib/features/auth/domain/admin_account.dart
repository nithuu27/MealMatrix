/// Immutable MealMatrix administrator account stored locally on device.
///
/// Sensitive fields ([passwordHash], [passwordSalt], [recoveryCodeHash],
/// [recoveryCodeSalt]) store salted PBKDF2-HMAC-SHA256 digests only — never
/// plain-text secrets — and are intentionally redacted from [toString].
class AdminAccount {
  const AdminAccount({
    required this.id,
    required this.fullName,
    required this.email,
    required this.countryCode,
    required this.mobileNumber,
    required this.passwordHash,
    required this.passwordSalt,
    required this.hashIterations,
    required this.recoveryCodeHash,
    required this.recoveryCodeSalt,
    required this.acceptedTermsAtIso,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  final String id;
  final String fullName;
  final String email;
  final String countryCode;
  final String mobileNumber;
  final String passwordHash;
  final String passwordSalt;
  final int hashIterations;
  final String recoveryCodeHash;
  final String recoveryCodeSalt;
  final String acceptedTermsAtIso;
  final String createdAtIso;
  final String updatedAtIso;

  Map<String, Object> toJson() => <String, Object>{
        'id': id,
        'full_name': fullName,
        'email': email,
        'country_code': countryCode,
        'mobile_number': mobileNumber,
        'password_hash': passwordHash,
        'password_salt': passwordSalt,
        'hash_iterations': hashIterations,
        'recovery_code_hash': recoveryCodeHash,
        'recovery_code_salt': recoveryCodeSalt,
        'accepted_terms_at': acceptedTermsAtIso,
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory AdminAccount.fromJson(Map<String, dynamic> json) {
    return AdminAccount(
      id: json['id'] as String,
      fullName: json['full_name'] as String,
      email: json['email'] as String,
      countryCode: json['country_code'] as String,
      mobileNumber: json['mobile_number'] as String,
      passwordHash: json['password_hash'] as String,
      passwordSalt: json['password_salt'] as String,
      hashIterations: json['hash_iterations'] as int,
      recoveryCodeHash: json['recovery_code_hash'] as String,
      recoveryCodeSalt: json['recovery_code_salt'] as String,
      acceptedTermsAtIso: json['accepted_terms_at'] as String,
      createdAtIso: json['created_at'] as String,
      updatedAtIso: json['updated_at'] as String,
    );
  }

  @override
  String toString() =>
      'AdminAccount(id: $id, fullName: $fullName, email: $email, '
      'passwordHash: [REDACTED], recoveryCodeHash: [REDACTED])';
}
