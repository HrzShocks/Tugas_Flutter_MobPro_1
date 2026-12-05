import 'package:cloud_firestore/cloud_firestore.dart';

class CommentModel {
  final String author;
  final String role; // 'Siswa' atau 'Guru'
  final String text;
  final String timestamp;

  const CommentModel({
    required this.author,
    required this.role,
    required this.text,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'author': author,
      'role': role,
      'text': text,
      'timestamp': timestamp,
    };
  }

  factory CommentModel.fromMap(Map<String, dynamic> map) {
    return CommentModel(
      author: (map['author'] ?? '').toString(),
      role: (map['role'] ?? 'Siswa').toString(),
      text: (map['text'] ?? '').toString(),
      timestamp: (map['timestamp'] ?? '').toString(),
    );
  }
}

class TaskModel {
  String? id; // Document ID dari Firestore
  String? subjectCode; // Kode mata pelajaran (relasi ke mata_pelajaran)
  String? teacherId; // UID guru pembuat tugas
  String title;
  String subject;
  String className;
  String teacher;
  String description;
  String givenDate;
  String deadline;
  DateTime? deadlineAt;
  DateTime? createdAt;
  String status;
  String priority;
  String? grade;
  String? feedback;
  String? submissionLink;
  String? submittedDate;
  List<String> submittedBy; // Daftar UID siswa yang sudah mengumpulkan
  List<CommentModel> comments;

  TaskModel({
    this.id,
    this.subjectCode,
    this.teacherId,
    required this.title,
    required this.subject,
    required this.className,
    required this.teacher,
    required this.description,
    required this.givenDate,
    required this.deadline,
    this.deadlineAt,
    this.createdAt,
    required this.status,
    required this.priority,
    this.grade,
    this.feedback,
    this.submissionLink,
    this.submittedDate,
    List<String>? submittedBy,
    List<CommentModel>? comments,
  })  : submittedBy = submittedBy ?? [],
        comments = comments ?? [];

  static const List<String> _bulanIndonesia = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  /// Format DateTime menjadi string tanggal Indonesia (mis. "05 Juni 2026").
  static String formatIndonesianDate(DateTime date) {
    final hari = date.day.toString().padLeft(2, '0');
    return '$hari ${_bulanIndonesia[date.month - 1]} ${date.year}';
  }

  /// Parse string tanggal Indonesia ("05 Juni 2026") menjadi DateTime akhir hari.
  static DateTime? parseIndonesianDate(String raw) {
    final parts = raw.trim().split(RegExp(r'\s+'));
    if (parts.length < 3) return null;

    final day = int.tryParse(parts[0]);
    final year = int.tryParse(parts[2].replaceAll(',', ''));
    final monthIndex = _bulanIndonesia.indexWhere(
      (b) => b.toLowerCase() == parts[1].toLowerCase(),
    );

    if (day == null || year == null || monthIndex == -1) return null;
    return DateTime(year, monthIndex + 1, day, 23, 59, 59);
  }

  /// Helper aman untuk membaca tanggal bertipe String maupun Timestamp Firestore.
  static String _parseDateString(dynamic value) {
    if (value == null) return '';
    if (value is String) return value;
    if (value is Timestamp) return formatIndonesianDate(value.toDate());
    return value.toString();
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  factory TaskModel.fromFirestore(Map<String, dynamic> map, String documentId) {
    return TaskModel.fromMap(map, documentId);
  }

  /// Mendukung skema kanonis snake_case sekaligus kompatibel baca data legacy.
  factory TaskModel.fromMap(Map<String, dynamic> map, [String? documentId]) {
    final deadlineStr =
        _parseDateString(map['tenggat_waktu'] ?? map['deadline']);
    final deadlineAt = _parseTimestamp(map['deadline_at']) ??
        parseIndonesianDate(deadlineStr);

    return TaskModel(
      id: documentId ?? map['id']?.toString(),
      subjectCode: (map['mapel_id'] ?? map['subjectCode'])
          ?.toString()
          .trim()
          .toLowerCase(),
      teacherId: (map['guru_id'] ?? map['teacherId'])?.toString(),
      title: (map['judul'] ?? map['title'] ?? '').toString(),
      subject: (map['nama_mapel'] ?? map['subject'] ?? '').toString(),
      className: (map['kelas'] ?? map['className'] ?? '').toString(),
      teacher: (map['nama_guru'] ?? map['teacher'] ?? '').toString(),
      description: (map['deskripsi'] ?? map['description'] ?? '').toString(),
      givenDate: _parseDateString(map['diberikan'] ?? map['givenDate']),
      deadline: deadlineStr,
      deadlineAt: deadlineAt,
      createdAt: _parseTimestamp(map['created_at']),
      status: (map['status'] ?? 'Belum Dikerjakan').toString(),
      priority: (map['prioritas'] ?? map['priority'] ?? 'Sedang').toString(),
      grade: map['nilai']?.toString() ?? map['grade']?.toString(),
      feedback: (map['catatan_guru'] ?? map['feedback'])?.toString(),
      submissionLink:
          (map['tautan_tugas'] ?? map['submissionLink'])?.toString(),
      submittedDate: _parseDateString(
        map['waktu_kumpul'] ?? map['submittedDate'],
      ),
      submittedBy: List<String>.from(
        map['submitted_by'] ?? map['submittedBy'] ?? map['siswa_ids'] ?? const [],
      ),
      comments: map['comments'] is List
          ? (map['comments'] as List)
              .whereType<Map<String, dynamic>>()
              .map(CommentModel.fromMap)
              .toList()
          : [],
    );
  }

  /// Tulis menggunakan 1 skema kanonis snake_case + Timestamp (tanpa duplikasi key).
  Map<String, dynamic> toMap() {
    final effectiveDeadlineAt = deadlineAt ?? parseIndonesianDate(deadline);
    return {
      'mapel_id': subjectCode?.trim().toLowerCase(),
      'guru_id': teacherId,
      'judul': title.trim(),
      'nama_mapel': subject.trim(),
      'kelas': className.trim(),
      'nama_guru': teacher.trim(),
      'deskripsi': description.trim(),
      'diberikan': givenDate,
      'tenggat_waktu': deadline,
      if (effectiveDeadlineAt != null)
        'deadline_at': Timestamp.fromDate(effectiveDeadlineAt),
      'created_at': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'status': status,
      'prioritas': priority,
      'submitted_by': submittedBy,
    };
  }
}
