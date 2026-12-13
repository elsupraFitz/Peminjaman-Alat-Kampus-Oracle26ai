<div align="center">

<!-- Animated Typing Header -->
<a href="https://git.io/typing-svg">
  <img src="https://readme-typing-svg.demolab.com?font=Fira+Code&weight=700&size=26&duration=3000&pause=1000&color=F80000¢er=true&vCenter=true&width=820&lines=Sistem+Informasi+Peminjaman+Alat+Kampus;Oracle+Database+26ai+Implementation+(FREEPDB1);Proyek+Akhir+INF209+-+Basis+Data" alt="Typing SVG" />
</a>

<p align="center">
  <b>Solusi Basis Data Relasional Terintegrasi untuk Manajemen Inventaris, Otomatisasi Stok, dan Pelacakan Keterlambatan Perlengkapan Kampus.</b>
</p>

<!-- Badges -->
<p align="center">
  <img src="https://img.shields.io/badge/Oracle_Database-26ai_Free-F80000?style=for-the-badge&logo=oracle&logoColor=white" alt="Oracle 26ai" />
  <img src="https://img.shields.io/badge/PL%2FSQL-Triggers_%26_Cursors-blue?style=for-the-badge&logo=databricks&logoColor=white" alt="PL/SQL" />
  <img src="https://img.shields.io/badge/Test_Suite-14%2F14_PASS-2ea44f?style=for-the-badge&logo=checkmarx&logoColor=white" alt="Tests Passing" />
  <img src="https://img.shields.io/badge/Course-INF209_Basis_Data-6f42c1?style=for-the-badge" alt="INF209" />
</p>

</div>

---

## 📌 Ringkasan Proyek

**Sistem Informasi Peminjaman Alat Kampus** dirancang untuk menggantikan pencatatan manual peminjaman perlengkapan akademik dan kemahasiswaan (kamera, mikrofon, pencahayaan, tripod, proyektor, dan perangkat pendukung). Sistem ini menjaga konsistensi inventaris secara otomatis di level *database engine* menggunakan **Oracle Database 26ai (`FREEPDB1`)**.

### ✨ Fitur & Aturan Bisnis Utama
* 🛡️ **Otomatisasi Stok Real-Time (`Trigger`):** Stok tersedia (`jumlah_tersedia`) otomatis berkurang saat peminjaman dicatat, bertambah saat alat dikembalikan, dan pulih jika detail transaksi dibatalkan.
* 🔄 **Pengembalian Parsial & Status Cerdas (`Compound Trigger`):** Mendukung pengembalian alat secara bertahap per item. Status header transaksi otomatis berubah dari `BERJALAN` menjadi `SELESAI` hanya ketika seluruh unit dalam transaksi telah dikembalikan.
* ⏱️ **Pelacakan Tenggat & Estimasi Denda:** Menghitung keterlambatan secara dinamis berbasis `SYSDATE` dengan tarif denda kebijakan **Rp5.000/hari**.
* 🔒 **Keamanan Berlapis (*Least Privilege*):** Pemisahan hak akses skema utama dengan user operasional (`petugas_inventaris`) serta proteksi tampilan data melalui `WITH CHECK OPTION` dan `WITH READ ONLY`.

---

## 👥 Tim Penyusun & Informasi Akademik

* **Mata Kuliah:** INF209 – Basis Data (Tahun Akademik 2025/2026)
* **Dosen Pengampu:** Riny Nurhajati, S.T., M.T.I.
* **Environment:** Oracle AI Database Free / Oracle Database 26ai (`localhost:1521/FREEPDB1`)

| No | Nama Lengkap | NIM | Peran & Kontribusi Utama |
| :-: | :--- | :--- | :--- |
| **1** | **Raihan Ali** | `2025071012` | Analisis Kebutuhan (`D01`), Perancangan ERD & Normalisasi (`D02`), Penyusunan Laporan, dan Dokumentasi |
| **2** | **Bayu Aji Dimas Prasetyo** | `2025071001` | Implementasi Skema DDL/DML Oracle (`D03`–`D06`), PL/SQL Trigger & Optimasi (`D07`), serta Pengujian Otomatis (`D08`) |

---

## 🗂️ Arsitektur & Entity Relationship Diagram (ERD)

Skema basis data telah dinormalisasi hingga **3NF** dengan **6 entitas inti** (memecah relasi *Many-to-Many* antara `PEMINJAMAN` dan `ALAT` melalui entitas asosiatif `DETAIL_PINJAM`):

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

---

## 📁 Struktur Repositori

```text
peminjaman-alat-kampus-oracle26ai/
├── 01-analisis-desain/              # Dokumen analisis kebutuhan (D01) & desain ERD (D02)
├── 02-sql-oracle/
│   ├── D03_ddl_schema.sql           # Pembuatan 6 tabel, PK, FK, UNIQUE, & CHECK constraints
│   ├── D04_triggers_and_plsql.sql   # Row/Compound Triggers, Explicit Cursor, & Exception Handling
│   ├── D05_dml_seed_data.sql        # Data uji sintetis serta demonstrasi INSERT, UPDATE, DELETE
│   ├── D06_dql_business_queries.sql # 5 Business Questions (JOIN, GROUP BY, HAVING, Subquery)
│   └── D07_transactions_views_optimasi.sql # COMMIT/SAVEPOINT/ROLLBACK, Views, Index & EXPLAIN PLAN, GRANT
├── 03-pengujian-dokumentasi/
│   └── D08_test_suite_tc01_tc14.sql # Automated Test Suite (14 skenario positif & negatif)
└── README.md                        # Dokumentasi utama repositori
```

---

## 🚀 Cara Menjalankan (Deployment pada Skema Kosong)

1. **Koneksi Database:** Hubungkan **Oracle SQL Developer / VS Code Oracle Extension** ke service **`FREEPDB1`** (`localhost:1521`).
2. **Eksekusi Berurutan:** Jalankan seluruh file SQL secara berurutan menggunakan perintah *Run Script* (`F5`):

| Urutan | File Skrip | Deskripsi Eksekusi |
| :-: | :--- | :--- |
| **1** | `02-sql-oracle/D03_ddl_schema.sql` | Membersihkan objek lama dan membentuk 6 tabel utama beserta seluruh *constraint*. |
| **2** | `02-sql-oracle/D04_triggers_and_plsql.sql` | Mengaktifkan trigger pengelola stok otomatis, trigger status selesai, *cursor*, dan prosedur validasi. |
| **3** | `02-sql-oracle/D05_dml_seed_data.sql` | Memasukkan data master sintetis, transaksi uji, pengembalian penuh/parsial, serta pembatalan detail. |
| **4** | `02-sql-oracle/D06_dql_business_queries.sql` | Mengeksekusi 5 *query* analitik bisnis (stok tersedia, peminjam aktif, kategori terpopuler, denda). |
| **5** | `02-sql-oracle/D07_transactions_views_optimasi.sql` | Menguji `SAVEPOINT`/`ROLLBACK`, membentuk 3 *View* utama, membandingkan `EXPLAIN PLAN`, dan mengatur `GRANT`. |
| **6** | `03-pengujian-dokumentasi/D08_test_suite_tc01_tc14.sql` | Menjalankan verifikasi otomatis **TC01 – TC14** (memastikan status `14/14 PASS`). |

---

## ✅ Ringkasan Hasil Pengujian (`TC01` – `TC14`)

<details>
<summary><b>Klik untuk melihat rincian hasil eksekusi Test Plan (100% PASS)</b></summary>
<br>

| ID | Skenario Pengujian | Hasil Aktual di Oracle 26ai | Status |
| :-: | :--- | :--- | :-: |
| **TC01** | Insert data anggota valid | Data tersimpan tanpa pelanggaran constraint | `PASS` |
| **TC02** | Insert email duplikat | Ditolak sistem (`ORA-00001: unique constraint violated`) | `PASS` |
| **TC03** | Insert alat dengan kategori tidak valid | Ditolak sistem (`ORA-02291: parent key not found`) | `PASS` |
| **TC04** | Insert jumlah pinjam bernilai `0` | Ditolak sistem (`ORA-02290: check constraint violated`) | `PASS` |
| **TC05** | Peminjaman melebihi stok tersedia | Ditolak trigger (`ORA-20001: Stok tidak mencukupi`) | `PASS` |
| **TC06** | Pengembalian alat (`DIKEMBALIKAN`) | Stok otomatis bertambah kembali dan status header diperbarui | `PASS` |
| **TC07** | Multi-table `JOIN` transaksi lengkap | Menampilkan relasi akurat 5 tabel transaksi & master | `PASS` |
| **TC08** | Pembatalan transaksi dengan `ROLLBACK` | Nilai data kembali persis ke kondisi sebelum transaksi | `PASS` |
| **TC09** | Pemulihan parsial dengan `SAVEPOINT` | Perubahan setelah `SAVEPOINT` dibatalkan, sebelumnya tersimpan | `PASS` |
| **TC10** | Pelanggaran `VIEW WITH CHECK OPTION` | Ditolak sistem (`ORA-01402: where-clause violation`) | `PASS` |
| **TC11** | DML `DELETE` pada `VIEW WITH READ ONLY` | Ditolak sistem (`ORA-42399: cannot perform DML on read-only view`) | `PASS` |
| **TC12** | Eksekusi *Explicit Cursor* PL/SQL | Menampilkan daftar peminjaman berjalan dan estimasi denda | `PASS` |
| **TC13** | Deployment bersih pada skema kosong | Seluruh 13 objek utama (tabel, trigger, view, prosedur) `VALID` | `PASS` |
| **TC14** | Penghapusan detail pinjam berstatus `DIPINJAM` | Stok alat otomatis dipulihkan sesuai jumlah unit | `PASS` |

</details>

---

## 🔗 Publikasi & Dokumentasi Proyek

* 📄 **Laporan Teknis Lengkap (PDF):** *(Tersedia di folder `03-pengujian-dokumentasi/`)*
* ✍️ **Artikel Medium Kelompok:** *[Tambahkan tautan artikel Medium di sini setelah tayang]*
* 💼 **Publikasi LinkedIn:**
  * **Raihan Ali:** *[Tambahkan tautan postingan LinkedIn Raihan Ali]*
  * **Bayu Aji Dimas Prasetyo:** *[Tambahkan tautan postingan LinkedIn Bayu Aji Dimas Prasetyo]*
