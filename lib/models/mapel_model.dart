class MapelModel {
  final String kodeMapel;
  final String namaMapel;
  final String kelas;
  final String jurusan;
  final String guruId;
  final String namaGuru;
  final List<String> siswaIds;

  MapelModel({
    required this.kodeMapel,
    required this.namaMapel,
    required this.kelas,
    required this.jurusan,
    required this.guruId,
    required this.namaGuru,
    this.siswaIds = const [],
  });

  factory MapelModel.fromFirestore(Map<String, dynamic> data, String id) {
    return MapelModel(
      kodeMapel: data['kode_mapel'] ?? id,
      namaMapel: data['nama_mapel'] ?? '',
      kelas: data['kelas'] ?? '',
      jurusan: data['jurusan'] ?? '',
      guruId: data['guru_id'] ?? '',
      namaGuru: data['nama_guru'] ?? '',
      siswaIds: List<String>.from(data['siswa_ids'] ?? []),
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
}