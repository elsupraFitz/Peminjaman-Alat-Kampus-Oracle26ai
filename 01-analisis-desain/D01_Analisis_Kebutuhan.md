# D01 — Dokumen Analisis Kebutuhan Basis Data
**Studi Kasus:** SmartEdu (Sistem Manajemen Kursus & Pembelajaran Digital)  
**Mata Kuliah:** INF209 - Basis Data  
**Target DBMS:** Oracle Database 26ai  

---

## 1. Problem Statement (Pernyataan Masalah)
Pengelolaan operasional pembelajaran pada platform kursus digital **SmartEdu**—yang mencakup pendaftaran peserta, manajemen kuota kelas, distribusi modul materi, verifikasi pembayaran, hingga pencatatan nilai akhir—masih menghadapi sejumlah kendala integritas dan efisiensi data apabila tidak dikelola dalam sistem basis data relasional yang terstruktur:
1. **Duplikasi Pendaftaran & Kelebihan Kuota (*Overbooking*):** Tidak adanya validasi otomatis menyebabkan peserta berpotensi mendaftar lebih dari satu kali pada kursus yang sama atau melebihi kapasitas maksimal kelas.
2. **Ketidaksinkronan Status Pembayaran:** Proses verifikasi pembayaran sering kali tidak langsung memperbarui status keaktifan pendaftaran peserta, sehingga menghambat akses ke modul pembelajaran.
3. **Kesulitan Pelaporan & Evaluasi:** Data transaksi, performa instruktur, dan tingkat kelulusan peserta tersebar secara terpisah sehingga menyulitkan manajemen dalam menyusun laporan pendapatan maupun evaluasi kualitas kursus secara *real-time*.

---

## 2. Identifikasi Pengguna Sistem (*Actors*)
Sistem basis data SmartEdu dirancang untuk melayani tiga kelompok pengguna utama:
1. **Admin Akademik:** Mengelola data master (kategori kursus, data instruktur, daftar kursus, kuota, dan biaya), memverifikasi transaksi pembayaran peserta, serta memantau laporan keuangan dan operasional.
2. **Instruktur:** Mengelola urutan dan durasi modul materi pada kursus yang diampunya serta menginput nilai akhir peserta setelah kursus selesai.
3. **Mahasiswa / Peserta:** Mendaftarkan diri pada kursus yang berstatus aktif, melakukan pembayaran biaya kursus, mengakses modul pembelajaran, dan melihat hasil nilai akhir.

---

## 3. Proses Bisnis Utama
1. **Manajemen Katalog Kursus:** Admin membuat kategori kursus, mendaftarkan instruktur beserta tarif honornya, lalu membuka kelas kursus baru dengan menentukan biaya dan kuota maksimal.
2. **Penyusunan Materi Ajar:** Instruktur menambahkan daftar modul materi secara berurutan lengkap dengan estimasi durasi belajar pada kursus yang diampunya.
3. **Pendaftaran Kursus:** Mahasiswa memilih kursus yang berstatus `AKTIF`. Sistem memeriksa ketersediaan kuota dan memastikan mahasiswa belum terdaftar pada kursus tersebut sebelumnya. Status awal pendaftaran tercatat sebagai `BELUM_LUNAS`.
4. **Pembayaran & Verifikasi:** Mahasiswa mengirimkan data pembayaran (metode dan nominal). Setelah status pembayaran diubah menjadi `TERVERIFIKASI`, sistem secara otomatis memperbarui status pendaftaran menjadi `LUNAS`.
5. **Penilaian & Evaluasi:** Pada akhir periode kursus, instruktur menginput nilai akhir (skala 0–100) untuk setiap peserta yang telah melunasi biaya kursus.

---

## 4. Kebutuhan Informasi (*Information Requirements*)
Basis data harus mampu menyediakan informasi berikut secara akurat:
1. Daftar kursus aktif beserta nama instruktur, kategori, biaya, jumlah peserta terdaftar, dan sisa kuota yang tersedia.
2. Rekapitulasi total pendapatan bersih per kategori kursus berdasarkan pembayaran yang telah terverifikasi.
3. Daftar mahasiswa yang masih memiliki tagihan pendaftaran berstatus `BELUM_LUNAS` untuk keperluan penagihan.
4. Peringkat instruktur berdasarkan jumlah peserta yang diampu dan rata-rata nilai kelulusan peserta.
5. Rincian kurikulum (jumlah modul dan total durasi belajar dalam menit) untuk setiap kursus yang ditawarkan.

---

## 5. Aturan Bisnis (*Business Rules*)
* **BR-01 (Keunikan Identitas):** Setiap mahasiswa memiliki `NIM` dan `email` yang unik; setiap instruktur memiliki `NIDN` dan `email` yang unik; setiap kursus memiliki `kode_kursus` yang unik.
* **BR-02 (Pencegahan Duplikasi Pendaftaran):** Satu mahasiswa hanya diperbolehkan mendaftar maksimal satu kali pada `id_kursus` yang sama.
* **BR-03 (Validasi Kuota Kelas):** Pendaftaran baru hanya dapat diproses apabila jumlah pendaftar pada kursus tersebut belum mencapai batas `kuota_maks` dan status kursus adalah `AKTIF`.
* **BR-04 (Validasi Finansial & Nilai):** Biaya kursus dan honor instruktur tidak boleh bernilai negatif ($\ge 0$). Nilai akhir mahasiswa wajib berada pada rentang `0` hingga `100`.
* **BR-05 (Otomatisasi Status Lunas):** Apabila transaksi pada tabel `PEMBAYARAN` memiliki status `TERVERIFIKASI`, maka atribut `status_bayar` pada entitas `PENDAFTARAN` terkait otomatis berubah menjadi `LUNAS`.
* **BR-06 (Pembatasan Penghapusan Data):** Data master (`KATEGORI`, `INSTRUKTUR`, `KURSUS`, `MAHASISWA`) tidak dapat dihapus apabila masih memiliki keterkaitan historis pada data transaksi `PENDAFTARAN`.

---

## 6. Batasan Sistem (*System Scope & Limitations*)
* Sistem berfokus pada perancangan skema relasional, manipulasi data, transaksi, *view*, optimasi indeks, dan otomasi PL/SQL pada **Oracle Database** (tidak mencakup pembangunan antarmuka *frontend* web/mobile).
* Seluruh data yang digunakan pada tahap implementasi dan pengujian merupakan data sintetis (*dummy data*) dan tidak menggunakan data pribadi nyata.
* Pembayaran diasumsikan dilakukan secara penuh (*full payment*) per pendaftaran kursus tanpa skema cicilan.

---

## 7. Spesifikasi Kebutuhan Data & Matriks Keterlacakan (*Traceability Matrix*)
Berikut adalah pemetaan dari kebutuhan informasi ke entitas tabel serta rancangan *query*/laporan yang akan diimplementasikan:

| Kode | Kebutuhan Informasi / Bisnis | Entitas Terlibat | Rencana Implementasi (Query / View / PL/SQL) |
| :--- | :--- | :--- | :--- |
| **REQ-01** | Menampilkan katalog kursus aktif beserta sisa kuota peserta | `KURSUS`, `KATEGORI`, `INSTRUKTUR`, `PENDAFTARAN` | `SELECT` dengan `LEFT JOIN`, `COUNT()`, `GROUP BY`, dan `VIEW V_KURSUS_AKTIF` (`WITH CHECK OPTION`) |
| **REQ-02** | Menghitung total pendapatan terverifikasi per kategori kursus | `KATEGORI`, `KURSUS`, `PENDAFTARAN`, `PEMBAYARAN` | `SELECT` agregasi `SUM()`, `GROUP BY`, `HAVING`, dan `VIEW V_LAPORAN_PENDAPATAN` (`WITH READ ONLY`) |
| **REQ-03** | Melacak daftar peserta dengan status pembayaran `BELUM_LUNAS` | `MAHASISWA`, `PENDAFTARAN`, `KURSUS` | `SELECT` dengan *Multi-Table JOIN* dan filter kondisi `WHERE status_bayar = 'BELUM_LUNAS'` |
| **REQ-04** | Mengevaluasi performa instruktur (jumlah peserta & rata-rata nilai) | `INSTRUKTUR`, `KURSUS`, `PENDAFTARAN` | `SELECT` dengan `AVG()`, `COUNT()`, *Subquery* perbandingan di atas rata-rata |
| **REQ-05** | Menghitung total modul dan total durasi belajar setiap kursus | `KURSUS`, `MODUL_MATERI` | `SELECT` dengan `JOIN`, `COUNT(id_modul)`, `SUM(durasi_menit)`, serta *PL/SQL Cursor* |
| **REQ-06** | Menjaga konsistensi kuota kelas dan sinkronisasi status lunas | `KURSUS`, `PENDAFTARAN`, `PEMBAYARAN` | *PL/SQL Trigger* (`TRG_CEK_KUOTA` & `TRG_UPDATE_STATUS_LUNAS`) beserta *Exception Handling* |
