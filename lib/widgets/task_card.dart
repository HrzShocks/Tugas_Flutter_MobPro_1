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
        return AppPalette.cyan;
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
          borderRadius: 24,
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Indikator status kapsul halus khas iOS 26
              Container(
                width: 4,
                height: 62,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.35),
                      blurRadius: 8,
                    ),
                  ],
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
                              color: AppPalette.oceanBright
                                  .withValues(alpha: AppPalette.isDark ? 0.20 : 0.10),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppPalette.oceanBright
                                    .withValues(alpha: 0.16),
                              ),
                            ),
                            child: Text(
                              task.className.isNotEmpty
                                  ? '${task.subject} · ${task.className}'
                                  : task.subject,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppPalette.isDark
                                    ? const Color(0xFF7DD3FC)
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
                            color: accent.withValues(
                              alpha: AppPalette.isDark ? 0.22 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isDone
                                    ? Icons.check_circle_rounded
                                    : Icons.flag_rounded,
                                size: 12,
                                color: accent,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                badgeText,
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        height: 1.25,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            'Tenggat ${task.deadline}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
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
