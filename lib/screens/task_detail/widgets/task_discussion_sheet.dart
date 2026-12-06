import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../services/auth_service.dart';
import '../../../services/task_service.dart';

class TaskDiscussionSheet extends StatefulWidget {
  final String taskId;
  final String role;
  final String Function() formatNow;

  const TaskDiscussionSheet({
    super.key,
    required this.taskId,
    required this.role,
    required this.formatNow,
  });

  @override
  State<TaskDiscussionSheet> createState() => _TaskDiscussionSheetState();
}

class _TaskDiscussionSheetState extends State<TaskDiscussionSheet> {
  final _messageController = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final msg = _messageController.text.trim();
    final user = FirebaseAuth.instance.currentUser;
    if (msg.isEmpty || user == null || widget.taskId.isEmpty || _isSending) {
      return;
    }

    setState(() => _isSending = true);
    try {
      final profile = await AuthService().getCurrentUserProfile();
      final senderName = (profile != null && profile.namaLengkap.isNotEmpty)
          ? profile.namaLengkap
          : (user.displayName ?? 'Pengguna');

      await TaskService().kirimPesanDiskusi(
        taskId: widget.taskId,
        senderId: user.uid,
        senderName: senderName,
        senderRole: widget.role,
        message: msg,
        time: widget.formatNow(),
      );

      _messageController.clear();
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.72,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Ruang Diskusi',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: TaskService().watchDiscussion(widget.taskId),
                builder: (context, snapshot) {
                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return Center(
                      child: Text(
                        'Belum ada pesan diskusi.\nMulai tanyakan sesuatu terkait tugas ini!',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(color: scheme.onSurfaceVariant),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: docs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final data = docs[index].data();
                      final sender =
                          data['sender_name']?.toString() ?? 'Pengguna';
                      final senderRole = data['sender_role']?.toString() ?? '';
                      final text = data['message']?.toString() ?? '';
                      final time = data['time']?.toString() ?? '';

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  sender,
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (senderRole.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: scheme.secondaryContainer,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      senderRole,
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.onSecondaryContainer,
                                      ),
                                    ),
                                  ),
                                const Spacer(),
                                Text(
                                  time,
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              text,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      style: GoogleFonts.inter(color: scheme.onSurface),
                      decoration: const InputDecoration(
                        hintText: 'Tulis pesan diskusi...',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    onPressed: _isSending ? null : _sendMessage,
                    icon: const Icon(Icons.send, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
