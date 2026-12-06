/// Validator & normalizer untuk Kode Akses Guru saat registrasi.
class TeacherAccessCodeValidator {
  TeacherAccessCodeValidator._();

  static const String defaultAccessCode = 'GURU-TUGASKU-2026';

  static String normalize(String raw) => raw.trim().toUpperCase();

  static String? validateFormat(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Kode akses guru wajib diisi';
    }
    if (trimmed.length < 6) {
      return 'Kode akses guru minimal 6 karakter';
    }
    return null;
  }

  static bool isValidCode(String? rawCode, {Iterable<String>? allowedCodes}) {
    final normalized = normalize(rawCode ?? '');
    if (normalized.isEmpty) return false;

    final codes = (allowedCodes != null && allowedCodes.isNotEmpty)
        ? allowedCodes
        : const [defaultAccessCode];

    return codes.any((code) => normalize(code) == normalized);
  }
}
