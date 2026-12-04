class MapelModel {
  final String kodeMapel;
  final String namaMapel;
  final String kelas;
  final String jurusan;
  final String guruId;
  final String namaGuru;
  final List<String> siswaIds;

  const MapelModel({
    required this.kodeMapel,
    required this.namaMapel,
    required this.kelas,
    required this.jurusan,
    required this.guruId,
    required this.namaGuru,
    this.siswaIds = const [],
  });

  factory MapelModel.fromFirestore(Map<String, dynamic> data, String id) {
    final teacherName =
        (data['nama_guru'] ?? data['teacher'] ?? '').toString();
    return MapelModel(
      kodeMapel: (data['kode_mapel'] ?? data['code'] ?? id)
          .toString()
          .trim()
          .toLowerCase(),
      namaMapel: (data['nama_mapel'] ?? data['name'] ?? '').toString(),
      kelas: (data['kelas'] ?? data['className'] ?? '').toString(),
      jurusan: (data['jurusan'] ?? data['major'] ?? '').toString(),
      guruId: (data['guru_id'] ?? data['teacherId'] ?? '').toString(),
      namaGuru: teacherName,
      siswaIds: List<String>.from(
        data['siswa_ids'] ?? data['studentIds'] ?? const [],
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'kode_mapel': kodeMapel.trim().toLowerCase(),
      'nama_mapel': namaMapel.trim(),
      'kelas': kelas.trim(),
      'jurusan': jurusan.trim(),
      'guru_id': guruId,
      'nama_guru': namaGuru.trim(),
      'siswa_ids': siswaIds,
    };
  }

  MapelModel copyWith({
    String? kodeMapel,
    String? namaMapel,
    String? kelas,
    String? jurusan,
    String? guruId,
    String? namaGuru,
    List<String>? siswaIds,
  }) {
    return MapelModel(
      kodeMapel: kodeMapel ?? this.kodeMapel,
      namaMapel: namaMapel ?? this.namaMapel,
      kelas: kelas ?? this.kelas,
      jurusan: jurusan ?? this.jurusan,
      guruId: guruId ?? this.guruId,
      namaGuru: namaGuru ?? this.namaGuru,
      siswaIds: siswaIds ?? this.siswaIds,
    );
  }
}
