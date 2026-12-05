import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/app_colors.dart';

class UrlHelper {
  /// Validasi aman: hanya izinkan tautan http/https agar terhindar dari skema berbahaya.
  static Uri? parseSafeWebUri(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasAuthority) return null;
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') return null;
    return uri;
  }

  /// Buka tautan eksternal di browser / aplikasi terkait dengan feedback error aman.
  static Future<void> openExternalLink(
    BuildContext context,
    String rawUrl,
  ) async {
    final uri = parseSafeWebUri(rawUrl);
    if (uri == null) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Tautan tidak valid (harus http:// atau https://)'),
          backgroundColor: AppColors.statusBelum,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Tidak dapat membuka tautan di perangkat ini'),
          backgroundColor: AppColors.statusBelum,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
