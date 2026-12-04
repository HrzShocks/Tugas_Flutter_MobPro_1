import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/absensi_service.dart';

class AbsensiScreen extends StatefulWidget {
  const AbsensiScreen({super.key});

  @override
  State<AbsensiScreen> createState() => _AbsensiScreenState();
}

class _AbsensiScreenState extends State<AbsensiScreen> {
  final AbsensiService _absensiService = AbsensiService();

  void _tampilkanFormTambah() {
    final namaController = TextEditingController();
    final nimController = TextEditingController();
    String statusTerpilih = 'Hadir';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Catat Kehadiran'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: namaController,
                    decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                  ),
                  TextField(
                    controller: nimController,
                    decoration: const InputDecoration(labelText: 'NIM'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: statusTerpilih,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: ['Hadir', 'Izin', 'Sakit']
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => statusTerpilih = val);
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (namaController.text.isNotEmpty &&
                        nimController.text.isNotEmpty) {
                      await _absensiService.tambahAbsensi(
                        nama: namaController.text.trim(),
                        nim: nimController.text.trim(),
                        status: statusTerpilih,
                      );
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Absensi')),
      body: StreamBuilder<QuerySnapshot>(
        stream: _absensiService.getAbsensiStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Terjadi error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(child: Text('Belum ada data absensi.'));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;

              final String nama = data['nama'] ?? 'Tanpa Nama';
              final String nim = data['nim'] ?? '-';
              final String status = data['status'] ?? 'Hadir';

              return ListTile(
                title: Text(nama),
                subtitle: Text('NIM: $nim • Status: $status'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _absensiService.hapusAbsensi(doc.id),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _tampilkanFormTambah,
        child: const Icon(Icons.add),
      ),
    );
  }
}