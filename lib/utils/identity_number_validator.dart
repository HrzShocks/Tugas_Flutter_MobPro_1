/// Validator & normalizer untuk nomor induk Siswa (NISN) dan Guru (NIP / NUPTK).
class IdentityNumberValidator {
  IdentityNumberValidator._();

  static String normalize(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), '');

  static String? validateForRole(
    String? value, {
    required String role,
    bool optional = false,
  }) {
    final cleaned = normalize(value ?? '');
    final isGuru = role.toLowerCase() == 'guru';

    if (cleaned.isEmpty) {
      if (optional) return null;
      return isGuru ? 'NIP / NUPTK wajib diisi' : 'NISN wajib diisi';
    }

    if (!RegExp(r'^\d+$').hasMatch(cleaned)) {
      return isGuru
          ? 'NIP / NUPTK hanya boleh berisi angka'
          : 'NISN hanya boleh berisi angka';
    }

    if (!isGuru && cleaned.length != 10) {
      return 'NISN harus terdiri dari tepat 10 digit angka';
    }

    if (isGuru && (cleaned.length < 8 || cleaned.length > 18)) {
      return 'NIP / NUPTK harus 8 sampai 18 digit angka';
    }

    return null;
  }
}
