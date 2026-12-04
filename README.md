# TugasKu — Aplikasi Manajemen Tugas Sekolah (Flutter + Firebase)

Aplikasi mobile berbasis **Flutter** dan **Firebase (Cloud Firestore + Firebase Auth)** yang dikembangkan untuk mata kuliah **Mobile Programming II (Semester 5)**. Mendukung 2 peran pengguna (**Guru** & **Siswa**) dengan **Full CRUD pada 4 koleksi Firestore real-time**, auto-login session, ruang diskusi, notifikasi otomatis, dan mode gelap persisten.

---

## Fitur & Matriks Full CRUD (4 Tabel Firestore)

| Koleksi Firestore | Create | Read (List & Detail) | Update | Delete (+ Konfirmasi) |
| --- | --- | --- | --- | --- |
| `mata_pelajaran` | Guru membuat kelas + kode unik | List & detail kelas real-time | Guru mengedit nama, kelas, jurusan | Guru menghapus kelas / Siswa keluar kelas |
| `tugas` | Guru membuat tugas per mapel | Daftar tugas, filter, pencarian & detail | Guru mengubah detail tugas | Guru menghapus tugas |
| `pengumpulan_tugas` | Siswa mengunggah tautan & catatan | Status siswa & daftar kumpul guru | Siswa edit tautan / Guru beri nilai & feedback | Siswa membatalkan pengumpulan sebelum dinilai |
| `notifikasi` | Auto-trigger saat tugas baru, kumpul, & nilai | Stream real-time + badge unread | Tandai dibaca (satuan & semua) | Hapus notifikasi |

### Fitur Tambahan
- **Auto-Login & Session (`SharedPreferences`)**: `SplashScreen` otomatis mengarahkan user yang sudah login langsung ke `MainScreen`, atau langsung ke `LoginScreen` jika sudah pernah melewati onboarding.
- **Ruang Diskusi Real-Time**: Subcollection `tugas/{id}/diskusi` untuk tanya-jawab antara Guru dan Siswa per tugas.
- **Dark Mode Persisten**: Preferensi tema terang/gelap tersimpan secara lokal melalui `SessionHelper`.
- **Keamanan Firestore (`firestore.rules`)**: Pembatasan baca/tulis berbasis `uid` dan `role` (`guru`/`siswa`) serta query siswa terbatasi `whereIn` agar tidak membaca tugas kelas lain.

---

## Arsitektur Aplikasi

```mermaid
flowchart TD
    UI["UI Layer (lib/screens/ & lib/widgets/)"] --> SVC["Service Layer (lib/services/)"]
    UI --> HELP["SessionHelper (lib/helpers/)"]
    SVC --> MOD["Models (lib/models/)"]
    SVC --> FB[("Cloud Firestore + Firebase Auth\n+ firestore.rules")]
```

### Struktur Direktori `lib/`
- `lib/models/` — `UserModel`, `MapelModel`, `TaskModel`, `PengumpulanModel`, `NotificationModel`
- `lib/services/` — `AuthService`, `MapelService`, `TaskService`, `SubmissionService`, `NotificationService`
- `lib/helpers/` — `SessionHelper` (`SharedPreferences`)
- `lib/screens/` — Splash, Onboarding, Login, Register, Forgot Password, Main, Dashboard, Task List, Task Form, Task Detail (+ modular `widgets/`), Subject, Subject Form, Subject Detail, History, Notification, Profile, Settings
- `lib/widgets/` — `NeoCard`, `TaskCard`, `PrimaryButton`, `CustomTextField`, `StatusBadge`, `NotificationBellButton`
- `lib/theme/` & `lib/utils/` — `ThemeManager`, `AppColors`, `AppPalette`, `StatusHelpers`

---

## Cara Menjalankan & Verifikasi

```bash
# 1. Unduh dependensi
flutter pub get

# 2. Analisis statis (target: No issues found)
flutter analyze

# 3. Jalankan seluruh unit & widget test
flutter test

# 4. Jalankan di emulator / perangkat Android
flutter run
```

### Deploy Firestore Security Rules (Opsional)
```bash
firebase deploy --only firestore:rules
```
