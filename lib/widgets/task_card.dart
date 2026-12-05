import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/task_model.dart';
import '../screens/task_detail/task_detail_screen.dart';
import '../utils/app_colors.dart';
import '../utils/app_palette.dart';
import 'glass_surface.dart';
import 'tactile_tap.dart';

class TaskCard extends StatelessWidget {
  final TaskModel task;
  final String role;

  const TaskCard({
    super.key,
    required this.task,
    required this.role,
  });

  Color _getAccentColor() {
    if (task.status == 'Selesai' || task.status == 'Selesai (Terlambat)') {
      return AppPalette.emerald;
    }
    switch (task.priority) {
      case 'Tinggi':
        return AppPalette.rose;
      case 'Sedang':
        return AppPalette.amber;
      default:
        return AppPalette.oceanBright;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _getAccentColor();
    final isDone =
        task.status == 'Selesai' || task.status == 'Selesai (Terlambat)';
    final isSiswa = role.toLowerCase() == 'siswa';

    String badgeText;
    if (isSiswa && task.grade != null && task.grade!.isNotEmpty) {
      badgeText = 'Nilai ${task.grade}';
    } else if (isDone) {
      badgeText = 'Selesai';
    } else {
      badgeText = task.priority;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TactileTap(
        semanticLabel: 'Tugas ${task.title}',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => TaskDetailScreen(task: task, role: role),
            ),
          );
        },
        child: GlassSurface(
          tintColor: accent,
          borderRadius: 22,
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Ikon status bulat ceria ala Gamified Ed-Tech
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: accent.withValues(
                    alpha: AppPalette.isDark ? 0.24 : 0.14,
                  ),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  isDone
                      ? Icons.verified_rounded
                      : Icons.assignment_late_rounded,
                  color: accent,
                  size: 23,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppPalette.oceanBright.withValues(
                                alpha: AppPalette.isDark ? 0.22 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              task.className.isNotEmpty
                                  ? '${task.subject} · ${task.className}'
                                  : task.subject,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppPalette.isDark
                                    ? const Color(0xFF5EEAD4)
                                    : AppPalette.oceanDeep,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isDone) ...[
                                const Icon(
                                  Icons.check_rounded,
                                  size: 12,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                badgeText,
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 13,
                          color: accent,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            'Tenggat ${task.deadline}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 13,
                          color: AppColors.textLight,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
