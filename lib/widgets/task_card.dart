import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/task_model.dart';
import '../screens/task_detail/task_detail_screen.dart';
import '../utils/app_palette.dart';
import '../utils/status_helpers.dart';
import 'neo_card.dart';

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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = _getAccentColor();
    final isDone =
        task.status == 'Selesai' || task.status == 'Selesai (Terlambat)';
    final isSiswa = role.toLowerCase() == 'siswa';

    final countdownLabel = StatusHelpers.deadlineCountdownLabel(
      task.deadline,
      isDone: isDone,
      role: role,
    );
    final countdownColor = StatusHelpers.deadlineCountdownColor(
      task.deadline,
      isDone: isDone,
    );

    String chipText;
    Color chipBg;
    Color chipFg;
    if (isSiswa && task.grade != null && task.grade!.isNotEmpty) {
      chipText = 'Nilai ${task.grade}';
      chipBg = scheme.tertiaryContainer;
      chipFg = scheme.onTertiaryContainer;
    } else if (isDone) {
      chipText = 'Selesai';
      chipBg = AppPalette.emerald.withValues(alpha: 0.14);
      chipFg = AppPalette.emerald;
    } else if (countdownLabel != null) {
      chipText = countdownLabel;
      chipBg = countdownColor.withValues(alpha: 0.14);
      chipFg = countdownColor;
    } else {
      final displayStatus = StatusHelpers.getDisplayStatus(
        role,
        task.status,
        task.grade,
        deadline: task.deadline,
      );
      chipText = displayStatus.isNotEmpty ? displayStatus : 'Berjalan';
      chipBg = scheme.secondaryContainer;
      chipFg = scheme.onSecondaryContainer;
    }

    final metaText = task.className.isNotEmpty
        ? '${task.subject} • ${task.className} • ${task.deadline}'
        : '${task.subject} • ${task.deadline}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: NeoCard(
        borderRadius: 16,
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TaskDetailScreen(task: task, role: role),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: isDone
                        ? AppPalette.emerald.withValues(alpha: 0.14)
                        : scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isDone
                        ? Icons.check_circle_rounded
                        : Icons.assignment_outlined,
                    size: 20,
                    color: isDone
                        ? AppPalette.emerald
                        : scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        metaText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: chipBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    chipText,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accent == AppPalette.emerald ? accent : chipFg,
                    ),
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
