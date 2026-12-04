import 'package:cloud_firestore/cloud_firestore.dart';

class CommentModel {
  final String author;
  final String role; // 'Siswa' or 'Guru'
  final String text;
  final String timestamp;

  CommentModel({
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
      author: map['author'] ?? '',
      role: map['role'] ?? 'Siswa',
      text: map['text'] ?? '',
      timestamp: map['timestamp'] ?? '',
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

  // Helper agar aman membaca tanggal baik bertipe String maupun Timestamp Firestore
  static String _parseDate(dynamic value) {
    if (value == null) return '';
    if (value is String) return value;
    if (value is Timestamp) {
      final date = value.toDate();
      const bulan = [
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
        'Desember'
      ];
      final hari = date.day.toString().padLeft(2, '0');
      return '$hari ${bulan[date.month - 1]} ${date.year}';
    }
    return value.toString();
  }

  // Factory constructor khusus dari dokumen Firestore
  factory TaskModel.fromFirestore(Map<String, dynamic> map, String documentId) {
    return TaskModel.fromMap(map, documentId);
  }

  // Factory constructor dari Map (mendukung key Inggris maupun Indonesia)
  factory TaskModel.fromMap(Map<String, dynamic> map, [String? documentId]) {
    return TaskModel(
      id: documentId ?? map['id'],
      subjectCode: map['subjectCode'] ?? map['mapel_id'],
      teacherId: map['teacherId'] ?? map['guru_id'],
      title: map['title'] ?? map['judul'] ?? '',
      subject: map['subject'] ?? map['nama_mapel'] ?? '',
      className: map['className'] ?? map['kelas'] ?? '',
      teacher: map['teacher'] ?? map['nama_guru'] ?? '',
      description: map['description'] ?? map['deskripsi'] ?? '',
      givenDate: _parseDate(map['givenDate'] ?? map['diberikan']),
      deadline: _parseDate(map['deadline'] ?? map['tenggat_waktu']),
      status: map['status'] ?? 'Belum Dikerjakan',
      priority: map['priority'] ?? map['prioritas'] ?? 'Sedang',
      grade: map['grade']?.toString(),
      feedback: map['feedback'],
      submissionLink: map['submissionLink'] ?? map['tautan_tugas'],
      submittedDate: _parseDate(map['submittedDate'] ?? map['waktu_kumpul']),
      submittedBy: List<String>.from(map['submittedBy'] ?? map['siswa_ids'] ?? []),
      comments: map['comments'] != null
          ? List<CommentModel>.from(
              (map['comments'] as List).map((x) => CommentModel.fromMap(x)))
          : [],
    );
  }

  // Convert ke Map untuk disimpan ke Firestore
  Map<String, dynamic> toMap() {
    return {
      'subjectCode': subjectCode,
      'mapel_id': subjectCode,
      'teacherId': teacherId,
      'guru_id': teacherId,
      'title': title,
      'judul': title,
      'subject': subject,
      'nama_mapel': subject,
      'className': className,
      'kelas': className,
      'teacher': teacher,
      'nama_guru': teacher,
      'description': description,
      'deskripsi': description,
      'givenDate': givenDate,
      'deadline': deadline,
      'status': status,
      'priority': priority,
      'grade': grade,
      'feedback': feedback,
      'submissionLink': submissionLink,
      'submittedDate': submittedDate,
      'submittedBy': submittedBy,
      'comments': comments.map((x) => x.toMap()).toList(),
    };
  }
}

class SubjectModel {
  final String name;
  final String teacher;
  final String code;
  final String className;
  final String createdBy;
  final String major;
  final String? teacherId;
  final List<String> studentIds;

  SubjectModel({
    required this.name,
    required this.teacher,
    required this.code,
    required this.className,
    required this.createdBy,
    required this.major,
    this.teacherId,
    List<String>? studentIds,
  }) : studentIds = studentIds ?? [];

  factory SubjectModel.fromFirestore(Map<String, dynamic> map, String documentId) {
    final teacherName = map['nama_guru'] ?? map['teacher'] ?? '';
    return SubjectModel(
      code: map['kode_mapel'] ?? map['code'] ?? documentId,
      name: map['nama_mapel'] ?? map['name'] ?? '',
      className: map['kelas'] ?? map['className'] ?? '',
      major: map['jurusan'] ?? map['major'] ?? '',
      teacher: teacherName,
      createdBy: map['createdBy'] ?? teacherName,
      teacherId: map['guru_id'] ?? map['teacherId'],
      studentIds: List<String>.from(map['siswa_ids'] ?? map['studentIds'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'kode_mapel': code.trim().toLowerCase(),
      'nama_mapel': name,
      'kelas': className,
      'jurusan': major,
      'nama_guru': teacher,
      'createdBy': createdBy,
      'guru_id': teacherId,
      'siswa_ids': studentIds,
    };
  }
}