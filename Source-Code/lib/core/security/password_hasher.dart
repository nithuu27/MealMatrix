import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// Result of hashing a secret with a unique cryptographic salt.
class HashedSecret {
  const HashedSecret({
    required this.hashBase64,
    required this.saltBase64,
    required this.iterations,
  });

  final String hashBase64;
  final String saltBase64;
  final int iterations;
}

/// Abstraction for password and recovery-code hashing.
abstract interface class PasswordHasher {
  HashedSecret hash(String plainText);
  bool verify({
    required String plainText,
    required String hashBase64,
    required String saltBase64,
    required int iterations,
  });
}

/// Pure-Dart PBKDF2-HMAC-SHA256 implementation (RFC 2898 / RFC 2104 / FIPS 180-4).
///
/// - Works identically on Android and Flutter Web with zero external packages.
/// - Generates a unique 16-byte salt per secret using [Random.secure].
/// - Uses constant-time comparison when verifying hashes.
/// - Can later be swapped behind [PasswordHasher] for Argon2id or native crypto.
class Pbkdf2PasswordHasher implements PasswordHasher {
  Pbkdf2PasswordHasher({
    this.iterations = defaultIterations,
    this.derivedKeyLength = 32,
    this.saltLength = 16,
    Random? random,
  })  : assert(iterations >= 1000, 'Iterations must be at least 1000.'),
        assert(derivedKeyLength >= 16),
        assert(saltLength >= 16),
        _random = random ?? Random.secure();

  /// Balanced for pure-Dart responsiveness across Android and Flutter Web.
  static const int defaultIterations = 20000;

  final int iterations;
  final int derivedKeyLength;
  final int saltLength;
  final Random _random;

  @override
  HashedSecret hash(String plainText) {
    final Uint8List salt = Uint8List(saltLength);
    for (int i = 0; i < saltLength; i++) {
      salt[i] = _random.nextInt(256);
    }
    final Uint8List key = _pbkdf2HmacSha256(
      password: Uint8List.fromList(utf8.encode(plainText)),
      salt: salt,
      iterations: iterations,
      dkLength: derivedKeyLength,
    );
    return HashedSecret(
      hashBase64: base64Encode(key),
      saltBase64: base64Encode(salt),
      iterations: iterations,
    );
  }

  @override
  bool verify({
    required String plainText,
    required String hashBase64,
    required String saltBase64,
    required int iterations,
  }) {
    if (iterations < 1) return false;
    final Uint8List expected;
    final Uint8List salt;
    try {
      expected = base64Decode(hashBase64);
      salt = base64Decode(saltBase64);
    } on FormatException {
      return false;
    }
    if (expected.isEmpty || salt.isEmpty) return false;

    final Uint8List actual = _pbkdf2HmacSha256(
      password: Uint8List.fromList(utf8.encode(plainText)),
      salt: salt,
      iterations: iterations,
      dkLength: expected.length,
    );
    return _constantTimeEquals(actual, expected);
  }

  static bool _constantTimeEquals(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  static Uint8List _pbkdf2HmacSha256({
    required Uint8List password,
    required Uint8List salt,
    required int iterations,
    required int dkLength,
  }) {
    const int hLen = 32;
    final int blocks = (dkLength + hLen - 1) ~/ hLen;
    final Uint8List derived = Uint8List(blocks * hLen);

    for (int blockIndex = 1; blockIndex <= blocks; blockIndex++) {
      final Uint8List blockInput = Uint8List(salt.length + 4);
      blockInput.setAll(0, salt);
      blockInput[salt.length] = (blockIndex >> 24) & 0xFF;
      blockInput[salt.length + 1] = (blockIndex >> 16) & 0xFF;
      blockInput[salt.length + 2] = (blockIndex >> 8) & 0xFF;
      blockInput[salt.length + 3] = blockIndex & 0xFF;

      Uint8List u = _hmacSha256(password, blockInput);
      final Uint8List t = Uint8List.fromList(u);

      for (int iter = 1; iter < iterations; iter++) {
        u = _hmacSha256(password, u);
        for (int j = 0; j < hLen; j++) {
          t[j] ^= u[j];
        }
      }
      derived.setAll((blockIndex - 1) * hLen, t);
    }

    return Uint8List.sublistView(derived, 0, dkLength);
  }

  static Uint8List _hmacSha256(Uint8List key, Uint8List message) {
    const int blockSize = 64;
    Uint8List normalizedKey;
    if (key.length > blockSize) {
      normalizedKey = _sha256(key);
    } else {
      normalizedKey = key;
    }

    final Uint8List oKeyPad = Uint8List(blockSize);
    final Uint8List iKeyPad = Uint8List(blockSize);
    for (int i = 0; i < blockSize; i++) {
      final int k = i < normalizedKey.length ? normalizedKey[i] : 0;
      oKeyPad[i] = k ^ 0x5C;
      iKeyPad[i] = k ^ 0x36;
    }

    final Uint8List inner = Uint8List(blockSize + message.length);
    inner.setAll(0, iKeyPad);
    inner.setAll(blockSize, message);
    final Uint8List innerHash = _sha256(inner);

    final Uint8List outer = Uint8List(blockSize + innerHash.length);
    outer.setAll(0, oKeyPad);
    outer.setAll(blockSize, innerHash);
    return _sha256(outer);
  }

  static const List<int> _k = <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
    0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
    0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
    0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
    0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
    0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

  static int _rotr(int x, int n) => ((x & 0xFFFFFFFF) >>> n) | ((x << (32 - n)) & 0xFFFFFFFF);

  static Uint8List _sha256(Uint8List input) {
    final int bitLength = input.length * 8;
    final int rem = (input.length + 9) % 64;
    final int padZeros = rem == 0 ? 0 : 64 - rem;
    final Uint8List padded = Uint8List(input.length + 1 + padZeros + 8);
    padded.setAll(0, input);
    padded[input.length] = 0x80;

    final ByteData lengthView = ByteData.sublistView(padded, padded.length - 8);
    lengthView.setUint32(0, (bitLength ~/ 0x100000000) & 0xFFFFFFFF, Endian.big);
    lengthView.setUint32(4, bitLength & 0xFFFFFFFF, Endian.big);

    int h0 = 0x6a09e667;
    int h1 = 0xbb67ae85;
    int h2 = 0x3c6ef372;
    int h3 = 0xa54ff53a;
    int h4 = 0x510e527f;
    int h5 = 0x9b05688c;
    int h6 = 0x1f83d9ab;
    int h7 = 0x5be0cd19;

    final List<int> w = List<int>.filled(64, 0);
    final ByteData data = ByteData.sublistView(padded);

    for (int offset = 0; offset < padded.length; offset += 64) {
      for (int i = 0; i < 16; i++) {
        w[i] = data.getUint32(offset + (i * 4), Endian.big);
      }
      for (int i = 16; i < 64; i++) {
        final int s0 = _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
        final int s1 = _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xFFFFFFFF;
      }

      int a = h0;
      int b = h1;
      int c = h2;
      int d = h3;
      int e = h4;
      int f = h5;
      int g = h6;
      int h = h7;

      for (int i = 0; i < 64; i++) {
        final int s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
        final int ch = (e & f) ^ ((~e & 0xFFFFFFFF) & g);
        final int temp1 = (h + s1 + ch + _k[i] + w[i]) & 0xFFFFFFFF;
        final int s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final int maj = (a & b) ^ (a & c) ^ (b & c);
        final int temp2 = (s0 + maj) & 0xFFFFFFFF;

        h = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xFFFFFFFF;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xFFFFFFFF;
      }

      h0 = (h0 + a) & 0xFFFFFFFF;
      h1 = (h1 + b) & 0xFFFFFFFF;
      h2 = (h2 + c) & 0xFFFFFFFF;
      h3 = (h3 + d) & 0xFFFFFFFF;
      h4 = (h4 + e) & 0xFFFFFFFF;
      h5 = (h5 + f) & 0xFFFFFFFF;
      h6 = (h6 + g) & 0xFFFFFFFF;
      h7 = (h7 + h) & 0xFFFFFFFF;
    }

    final Uint8List digest = Uint8List(32);
    final ByteData out = ByteData.sublistView(digest);
    out.setUint32(0, h0, Endian.big);
    out.setUint32(4, h1, Endian.big);
    out.setUint32(8, h2, Endian.big);
    out.setUint32(12, h3, Endian.big);
    out.setUint32(16, h4, Endian.big);
    out.setUint32(20, h5, Endian.big);
    out.setUint32(24, h6, Endian.big);
    out.setUint32(28, h7, Endian.big);
    return digest;
  }
}

/// Generates unambiguous 12-character offline recovery codes (`XXXX-XXXX-XXXX`).
abstract final class RecoveryCodeGenerator {
  static const String _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  static String generate({Random? random}) {
    final Random rng = random ?? Random.secure();
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < 12; i++) {
      if (i == 4 || i == 8) buffer.write('-');
      buffer.write(_alphabet[rng.nextInt(_alphabet.length)]);
    }
    return buffer.toString();
  }

  /// Normalizes user-entered recovery codes before hashing/verification.
  static String normalize(String code) =>
      code.trim().toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
}
