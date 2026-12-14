# Dokumen Analisis Kebutuhan (D01) & Perancangan Basis Data (D02)

* **Proyek:** Sistem Informasi Peminjaman Alat Kampus
* **Mata Kuliah:** INF209 – Basis Data (Tahun Akademik 2025/2026)
* **Target DBMS:** Oracle Database 26ai (`FREEPDB1`)
* **Penyusun:** Raihan Ali (`2025071012`) & Bayu Aji Dimas Prasetyo (`2025071001`)

---

## 1. Analisis Kebutuhan & Ruang Lingkup (`D01`)

### 1.1 Latar Belakang & Tujuan
Unit pengelola inventaris perlengkapan akademik dan kemahasiswaan membutuhkan pencatatan terstruktur untuk menggantikan proses manual. Basis data ini dirancang untuk:
1. Mencatat inventaris alat beserta kategori, lokasi penyimpanan rak, jumlah total, dan stok tersedia secara *real-time*.
2. Mengelola transaksi peminjaman multi-item beserta tenggat waktu dan kondisi alat saat keluar maupun kembali.
3. Mendukung pengembalian alat secara bertahap (parsial) maupun menyeluruh dalam satu nomor transaksi.
4. Melacak keterlambatan pengembalian dan menghitung estimasi denda secara otomatis.

### 1.2 Aktor & Hak Akses Operasional
* **Administrator Database (Owner Skema):** Mengelola struktur tabel, *trigger*, *view*, indeks, dan distribusi hak akses (*privilege*).
* **Petugas Inventaris (`petugas_inventaris`):** Memverifikasi status keaktifan anggota, mencatat transaksi peminjaman/pengembalian, serta memantau laporan stok dan keterlambatan (*least privilege*).
* **Anggota / Peminjam (Mahasiswa & Dosen):** Mengajukan peminjaman alat dengan status keanggotaan `AKTIF`.

### 1.3 Aturan Bisnis (*Business Rules*)
1. Setiap anggota memiliki identitas unik (`id_anggota`) dan alamat `email` yang tidak boleh duplikat.
2. Hanya anggota berstatus `AKTIF` yang diizinkan melakukan transaksi peminjaman baru (`NONAKTIF` ditolak sistem).
3. Setiap alat tergabung ke dalam satu kategori dan memiliki kode inventaris unik (`kode_alat`).
4. Jumlah stok tersedia (`jumlah_tersedia`) tidak boleh kurang dari `0` dan tidak boleh melebihi kapasitas total (`jumlah_total`).
5. Alat yang dapat dipinjam wajib dalam kondisi `BAIK` (alat dengan kondisi `RUSAK` atau `PEMELIHARAAN` otomatis ditolak).
6. Satu transaksi peminjaman (`PEMINJAMAN`) dilayani oleh satu petugas dan diajukan oleh satu anggota.
7. Satu transaksi peminjaman dapat memuat satu atau lebih jenis alat melalui tabel detail (`DETAIL_PINJAM`).
8. Jumlah unit yang dipinjam (`jumlah_pinjam`) harus bernilai minimal `1` dan tidak boleh melebihi `jumlah_tersedia` saat transaksi dibuat.
9. Saat peminjaman dicatat (`DIPINJAM`), stok tersedia alat otomatis berkurang; saat alat dikembalikan (`DIKEMBALIKAN`) atau detail aktif dihapus, stok otomatis bertambah kembali.
10. Status header transaksi (`status_pinjam`) otomatis berubah dari `BERJALAN` menjadi `SELESAI` apabila **seluruh** item alat dalam transaksi tersebut telah berstatus `DIKEMBALIKAN`.
11. Keterlambatan pengembalian dihitung berdasarkan selisih hari melewati `tgl_tenggat` dengan tarif denda **Rp5.000/hari**.
12. Seluruh data uji menggunakan identitas sintetis untuk menjaga privasi data pribadi.

---

## 2. Perancangan Konseptual & ERD (`D02`)

### 2.1 Entity Relationship Diagram (ERD)
Relasi *Many-to-Many* ($M:N$) antara `PEMINJAMAN` dan `ALAT` dipecah menggunakan entitas asosiatif `DETAIL_PINJAM` dengan *composite primary key* `(no_pinjam, kode_alat)`:

```mermaid
erDiagram
    ANGGOTA ||--o{ PEMINJAMAN : "mengajukan (1:N)"
    PETUGAS ||--o{ PEMINJAMAN : "melayani (1:N)"
    KATEGORI ||--o{ ALAT : "mengelompokkan (1:N)"
    PEMINJAMAN ||--|{ DETAIL_PINJAM : "memiliki (1:N)"
    ALAT ||--o{ DETAIL_PINJAM : "tercatat_di (1:N)"

    ANGGOTA {
        number id_anggota PK
        varchar2 nama
        varchar2 email UK
        varchar2 no_hp
        varchar2 jurusan
        varchar2 status_anggota
    }
    PETUGAS {
        number id_petugas PK
        varchar2 nama_petugas
        varchar2 jabatan
    }
    KATEGORI {
        number id_kategori PK
        varchar2 nama_kategori UK
        varchar2 lokasi_rak
    }
    ALAT {
        varchar2 kode_alat PK
        number id_kategori FK
        varchar2 nama_alat
        varchar2 merk
        number jumlah_total
        number jumlah_tersedia
        varchar2 kondisi
    }
    PEMINJAMAN {
        varchar2 no_pinjam PK
        number id_anggota FK
        number id_petugas FK
        date tgl_pinjam
        date tgl_tenggat
        varchar2 status_pinjam
        varchar2 keperluan
    }
    DETAIL_PINJAM {
        varchar2 no_pinjam PK,FK
        varchar2 kode_alat PK,FK
        number jumlah_pinjam
        varchar2 kondisi_keluar
        varchar2 kondisi_kembali
        date tgl_kembali
        varchar2 status_detail
    }
```

### 2.2 Ringkasan Normalisasi (Hingga 3NF)
* **1NF (*First Normal Form*):** Seluruh atribut bersifat atomik (tidak ada kolom berulang seperti `alat_1`, `alat_2` di dalam tabel `PEMINJAMAN`).
* **2NF (*Second Normal Form*):** Pada entitas ber-*composite key* `DETAIL_PINJAM (no_pinjam, kode_alat)`, seluruh atribut non-kunci (`jumlah_pinjam`, `kondisi_keluar`, `kondisi_kembali`, `tgl_kembali`, `status_detail`) bergantung penuh pada keseluruhan *primary key*, sedangkan atribut khusus alat (`nama_alat`, `merk`) dipisahkan ke tabel `ALAT`.
* **3NF (*Third Normal Form*):** Tidak terdapat ketergantungan transitif antar-atribut non-kunci. Informasi `lokasi_rak` bergantung pada `id_kategori` di tabel `KATEGORI` (bukan langsung pada `kode_alat`), dan informasi `jurusan` maupun `no_hp` peminjam bergantung pada `id_anggota` di tabel `ANGGOTA`.
