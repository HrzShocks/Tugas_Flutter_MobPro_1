import 'package:flutter/material.dart';
import '../models/task_model.dart';
import 'app_colors.dart';
import 'app_palette.dart';

class StatusHelpers {
  static Color getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'tinggi':
        return AppColors.priorityTinggi;
      case 'sedang':
        return AppColors.prioritySedang;
      case 'rendah':
      default:
        return AppColors.priorityRendah;
    }
  }

  static Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'selesai':
        return AppColors.statusSelesai;
      case 'selesai (terlambat)':
        return AppColors.statusBelum;
      case 'belum dikerjakan':
      case 'belum':
        return AppColors.statusBelum;
      default:
        return AppColors.statusProses;
    }
  }

  static String getDisplayStatus(
    String role,
    String status,
    String? grade, {
    String? deadline,
    DateTime? now,
  }) {
    if (role.toLowerCase() == 'guru') {
      if (status == 'Belum Dikerjakan') {
        if (deadline != null) {
          final days = daysRemaining(deadline, now: now);
          if (days != null && days < 0) return 'Lewat Tenggat';
        }
        return 'Berjalan';
      }
      if (status == 'Selesai' || status == 'Selesai (Terlambat)') {
        return grade == null ? 'Perlu Dinilai' : 'Selesai Dinilai';
      }
    }
    return status;
  }

  static DateTime? parseDeadline(String deadline) =>
      TaskModel.parseIndonesianDate(deadline);

  /// Selisih hari kalender antara hari ini dan tanggal tenggat.
  /// `0` = hari ini, `1` = besok, negatif = sudah lewat.
  static int? daysRemaining(String deadline, {DateTime? now}) {
    final parsed = parseDeadline(deadline);
    if (parsed == null) return null;
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(parsed.year, parsed.month, parsed.day);
    return target.difference(today).inDays;
  }

  static bool isLate(String deadline, {DateTime? now}) {
    final parsed = parseDeadline(deadline);
    if (parsed == null) return false;
    final deadlineEnd = DateTime(parsed.year, parsed.month, parsed.day, 23, 59, 59);
    return (now ?? DateTime.now()).isAfter(deadlineEnd);
  }

  static bool isDueSoon(String deadline, {DateTime? now}) {
    final days = daysRemaining(deadline, now: now);
    return days != null && days >= 0 && days <= 2;
  }

  /// Label countdown tenggat untuk ditampilkan pada kartu & detail tugas.
  /// Mengembalikan `null` jika tugas sudah selesai atau tenggat masih >7 hari.
  static String? deadlineCountdownLabel(
    String deadline, {
    bool isDone = false,
    String? role,
    DateTime? now,
  }) {
    if (isDone) return null;
    final days = daysRemaining(deadline, now: now);
    if (days == null) return null;
    if (days < 0) {
      return role?.toLowerCase() == 'guru'
          ? 'Berakhir ${days.abs()} hari lalu'
          : 'Terlambat ${days.abs()} hari';
    }
    if (days == 0) return 'Hari Ini!';
    if (days == 1) return 'Besok';
    if (days <= 7) return '$days hari lagi';
    return null;
  }

  static Color deadlineCountdownColor(
    String deadline, {
    bool isDone = false,
    DateTime? now,
  }) {
    if (isDone) return AppPalette.emerald;
    final days = daysRemaining(deadline, now: now);
    if (days == null) return AppPalette.cyan;
    if (days <= 0) return AppPalette.rose;
    if (days <= 2) return AppPalette.amber;
    return AppPalette.oceanBright;
  }
}
