/// Supported country dial codes with mobile-length rules.
class CountryMobileRule {
  const CountryMobileRule({
    required this.dialCode,
    required this.label,
    required this.minDigits,
    required this.maxDigits,
    this.requireLeadingRange,
  });

  final String dialCode;
  final String label;
  final int minDigits;
  final int maxDigits;
  final RegExp? requireLeadingRange;

  static final List<CountryMobileRule> supported = <CountryMobileRule>[
    CountryMobileRule(
      dialCode: '+91',
      label: 'India (+91)',
      minDigits: 10,
      maxDigits: 10,
      requireLeadingRange: RegExp(r'^[6-9]'),
    ),
    const CountryMobileRule(
      dialCode: '+1',
      label: 'US / Canada (+1)',
      minDigits: 10,
      maxDigits: 10,
    ),
    const CountryMobileRule(
      dialCode: '+44',
      label: 'United Kingdom (+44)',
      minDigits: 10,
      maxDigits: 11,
    ),
    const CountryMobileRule(
      dialCode: '+65',
      label: 'Singapore (+65)',
      minDigits: 8,
      maxDigits: 8,
    ),
    const CountryMobileRule(
      dialCode: '+971',
      label: 'UAE (+971)',
      minDigits: 9,
      maxDigits: 9,
    ),
  ];

  static CountryMobileRule byDialCode(String dialCode) {
    return supported.firstWhere(
      (rule) => rule.dialCode == dialCode,
      orElse: () => supported.first,
    );
  }
}

/// Strength tiers shown on the registration password strength indicator.
enum PasswordStrength { empty, weak, fair, strong, veryStrong }

/// Detailed password policy check results for UI feedback.
class PasswordEvaluation {
  const PasswordEvaluation({
    required this.strength,
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasDigit,
    required this.hasSpecial,
    required this.isCommonWeak,
  });

  final PasswordStrength strength;
  final bool hasMinLength;
  final bool hasUppercase;
  final bool hasLowercase;
  final bool hasDigit;
  final bool hasSpecial;
  final bool isCommonWeak;

  bool get meetsPolicy =>
      hasMinLength &&
      hasUppercase &&
      hasLowercase &&
      hasDigit &&
      hasSpecial &&
      !isCommonWeak;

  int get scoreOutOfFour {
    switch (strength) {
      case PasswordStrength.empty:
        return 0;
      case PasswordStrength.weak:
        return 1;
      case PasswordStrength.fair:
        return 2;
      case PasswordStrength.strong:
        return 3;
      case PasswordStrength.veryStrong:
        return 4;
    }
  }
}

/// Pure-Dart validation rules shared across authentication forms & repositories.
abstract final class AuthValidators {
  static final RegExp _emailPattern = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );
  static final RegExp _digitsOnly = RegExp(r'^\d+$');
  static const Set<String> _commonWeak = <String>{
    'password',
    'password123',
    'admin123',
    'admin@123',
    '12345678',
    'qwerty123',
    'mealmatrix',
    'mealmatrix123',
  };

  static String? validateFullName(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Please enter your full name.';
    if (trimmed.length < 2) return 'Full name must be at least 2 characters.';
    return null;
  }

  static String? validateEmail(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Please enter your email address.';
    if (!_emailPattern.hasMatch(trimmed)) {
      return 'Enter a valid email address (for example, name@domain.com).';
    }
    return null;
  }

  static String normalizeMobile(String value) =>
      value.replaceAll(RegExp(r'[\s\-()]'), '').trim();

  static String? validateMobile(String? value, CountryMobileRule rule) {
    final String normalized = normalizeMobile(value ?? '');
    if (normalized.isEmpty) return 'Please enter your mobile number.';
    if (!_digitsOnly.hasMatch(normalized)) {
      return 'Mobile number must contain digits only.';
    }
    if (normalized.length < rule.minDigits ||
        normalized.length > rule.maxDigits) {
      final String range = rule.minDigits == rule.maxDigits
          ? '${rule.minDigits}'
          : '${rule.minDigits}-${rule.maxDigits}';
      return 'Enter a valid $range-digit number for ${rule.label}.';
    }
    if (rule.requireLeadingRange != null &&
        !rule.requireLeadingRange!.hasMatch(normalized)) {
      return 'Enter a valid mobile number for ${rule.label}.';
    }
    return null;
  }

  static PasswordEvaluation evaluatePassword(String value) {
    if (value.isEmpty) {
      return const PasswordEvaluation(
        strength: PasswordStrength.empty,
        hasMinLength: false,
        hasUppercase: false,
        hasLowercase: false,
        hasDigit: false,
        hasSpecial: false,
        isCommonWeak: false,
      );
    }

    final bool hasMinLength = value.length >= 8;
    final bool hasUppercase = value.contains(RegExp(r'[A-Z]'));
    final bool hasLowercase = value.contains(RegExp(r'[a-z]'));
    final bool hasDigit = value.contains(RegExp(r'[0-9]'));
    final bool hasSpecial = value.contains(RegExp(r'[^A-Za-z0-9\s]'));
    final bool isCommonWeak = _commonWeak.contains(value.toLowerCase());

    final int criteriaMet = <bool>[
      hasMinLength,
      hasUppercase,
      hasLowercase,
      hasDigit,
      hasSpecial,
    ].where((met) => met).length;

    final PasswordStrength strength;
    if (isCommonWeak || criteriaMet <= 2) {
      strength = PasswordStrength.weak;
    } else if (criteriaMet <= 4) {
      strength = PasswordStrength.fair;
    } else if (value.length >= 12) {
      strength = PasswordStrength.veryStrong;
    } else {
      strength = PasswordStrength.strong;
    }

    return PasswordEvaluation(
      strength: strength,
      hasMinLength: hasMinLength,
      hasUppercase: hasUppercase,
      hasLowercase: hasLowercase,
      hasDigit: hasDigit,
      hasSpecial: hasSpecial,
      isCommonWeak: isCommonWeak,
    );
  }

  static String? validatePassword(String? value) {
    final String raw = value ?? '';
    if (raw.isEmpty) return 'Please create a password.';
    final PasswordEvaluation eval = evaluatePassword(raw);
    if (eval.isCommonWeak) {
      return 'This password is too common. Choose a stronger password.';
    }
    if (!eval.hasMinLength) {
      return 'Password must be at least 8 characters long.';
    }
    if (!eval.hasUppercase || !eval.hasLowercase) {
      return 'Include both uppercase and lowercase letters.';
    }
    if (!eval.hasDigit) return 'Include at least one number.';
    if (!eval.hasSpecial) return 'Include at least one special character.';
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if ((value ?? '').isEmpty) return 'Please confirm your password.';
    if (value != password) return 'Passwords do not match.';
    return null;
  }
}
