import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/task_model.dart';
import '../screens/task_detail/task_detail_screen.dart';
import '../utils/app_colors.dart';
import '../utils/app_palette.dart';
import '../utils/status_helpers.dart';
import 'neo_card.dart';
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
    final isDone =
        task.status == 'Selesai' || task.status == 'Selesai (Terlambat)';
    if (isDone) return AppPalette.emerald;
    return StatusHelpers.deadlineCountdownColor(task.deadline, isDone: false);
  }

  Gradient _getAccentGradient() {
    final isDone =
        task.status == 'Selesai' || task.status == 'Selesai (Terlambat)';
    if (isDone) return AppPalette.emeraldGradient;
    final countdown = StatusHelpers.deadlineCountdownColor(
      task.deadline,
      isDone: false,
    );
    if (countdown == AppPalette.rose) return AppPalette.roseGradient;
    if (countdown == AppPalette.amber) return AppPalette.amberGradient;
    return AppPalette.cyanGradient;
  }

  @override
  Widget build(BuildContext context) {
    final accent = _getAccentColor();
    final isDone =
        task.status == 'Selesai' || task.status == 'Selesai (Terlambat)';
    final isSiswa = role.toLowerCase() == 'siswa';

    String badgeText;
    if (isSiswa && task.grade != null && task.grade!.isNotEmpty) {
      badgeText = 'Nilai: ${task.grade}';
    } else if (isDone) {
      badgeText = 'Selesai';
    } else {
      final displayStatus = StatusHelpers.getDisplayStatus(
        role,
        task.status,
        task.grade,
        deadline: task.deadline,
      );
      badgeText = displayStatus.isNotEmpty ? displayStatus : 'Berjalan';
    }

    final countdownLabel = StatusHelpers.deadlineCountdownLabel(
      task.deadline,
      isDone: isDone,
      role: role,
    );
    final countdownColor = StatusHelpers.deadlineCountdownColor(
      task.deadline,
      isDone: isDone,
    );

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
        child: NeoCard(
          accentColor: accent,
          padding: const EdgeInsets.all(16),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Bar Indikator Gradasi Vertikal
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    gradient: _getAccentGradient(),
                    borderRadius: BorderRadius.circular(10),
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
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color:
                                    AppPalette.indigo.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                task.className.isNotEmpty
                                    ? '${task.subject} • ${task.className}'
                                    : task.subject,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppPalette.isDark
                                      ? const Color(0xFFA5B4FC)
                                      : AppPalette.indigo,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              gradient: _getAccentGradient(),
                              borderRadius: BorderRadius.circular(20),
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
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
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
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_month_rounded,
                            size: 14,
                            color: accent,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'Tenggat: ${task.deadline}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          if (countdownLabel != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: countdownColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                countdownLabel,
                                style: GoogleFonts.inter(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: countdownColor,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 13,
                            color: AppColors.textSecondary,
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
      ),
    );
  }
}