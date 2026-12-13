# D02 — Paket Desain Basis Data (ERD, Skema, Normalisasi & Data Dictionary)
**Studi Kasus:** SmartEdu (Sistem Manajemen Kursus & Pembelajaran Digital)  
**Mata Kuliah:** INF209 - Basis Data  
**Target DBMS:** Oracle Database 26ai  

---

## 1. Model Konseptual (Entity-Relationship Overview)
Berdasarkan hasil analisis kebutuhan pada **D01**, sistem SmartEdu terdiri dari **7 entitas utama** dengan aturan kardinalitas sebagai berikut:
1. **KATEGORI (1) — (N) KURSUS:** Satu kategori menaungi banyak kursus; setiap kursus wajib termasuk dalam satu kategori.
2. **INSTRUKTUR (1) — (N) KURSUS:** Satu instruktur dapat mengampu banyak kursus; setiap kursus diampu oleh satu instruktur penanggung jawab.
3. **KURSUS (1) — (N) MODUL_MATERI:** Satu kursus terdiri dari beberapa modul materi berurutan; setiap modul hanya dimiliki oleh satu kursus.
4. **MAHASISWA (1) — (N) PENDAFTARAN:** Satu mahasiswa dapat mendaftar ke banyak kursus yang berbeda.
5. **KURSUS (1) — (N) PENDAFTARAN:** Satu kursus dapat diikuti oleh banyak mahasiswa (dibatasi oleh `kuota_maks`).
6. **PENDAFTARAN (1) — (0..1) PEMBAYARAN:** Setiap transaksi pendaftaran memiliki maksimal satu catatan pembayaran penuh (*full payment*).

---

## 2. Logical Entity-Relationship Diagram (ERD)
Diagram berikut merepresentasikan atribut lengkap, *Primary Key* (`PK`), *Foreign Key* (`FK`), *Unique Key* (`UK`), serta kardinalitas antar-entitas:

```mermaid
erDiagram
    KATEGORI ||--o{ KURSUS : "mengelompokkan"
    INSTRUKTUR ||--o{ KURSUS : "mengampu"
    KURSUS ||--o{ MODUL_MATERI : "memiliki"
    MAHASISWA ||--o{ PENDAFTARAN : "melakukan"
    KURSUS ||--o{ PENDAFTARAN : "diikuti_melalui"
    PENDAFTARAN ||--o| PEMBAYARAN : "dilunasi_dengan"

    KATEGORI {
        NUMBER id_kategori PK
        VARCHAR2 nama_kategori UK
        VARCHAR2 deskripsi
    }

    INSTRUKTUR {
        NUMBER id_instruktur PK
        VARCHAR2 nidn UK
        VARCHAR2 nama
        VARCHAR2 email UK
        VARCHAR2 spesialisasi
        NUMBER honor_per_sesi
    }

    MAHASISWA {
        NUMBER id_mahasiswa PK
        VARCHAR2 nim UK
        VARCHAR2 nama
        VARCHAR2 email UK
        VARCHAR2 no_hp
        DATE tgl_daftar
    }

    KURSUS {
        NUMBER id_kursus PK
        NUMBER id_kategori FK
        NUMBER id_instruktur FK
        VARCHAR2 kode_kursus UK
        VARCHAR2 judul_kursus
        NUMBER biaya
        NUMBER kuota_maks
        VARCHAR2 status_kursus
    }

    MODUL_MATERI {
        NUMBER id_modul PK
        NUMBER id_kursus FK
        NUMBER urutan_modul
        VARCHAR2 judul_modul
        NUMBER durasi_menit
    }

    PENDAFTARAN {
        NUMBER id_pendaftaran PK
        NUMBER id_mahasiswa FK
        NUMBER id_kursus FK
        DATE tgl_daftar
        VARCHAR2 status_bayar
        NUMBER nilai_akhir
    }

    PEMBAYARAN {
        NUMBER id_pembayaran PK
        NUMBER id_pendaftaran FK, UK
        DATE tgl_bayar
        NUMBER jumlah_bayar
        VARCHAR2 metode_bayar
        VARCHAR2 status_verifikasi
    }
```

---

## 3. Skema Relasional (*Relational Schema*)
Notasi skema relasional beserta penanda kunci utama (**<u>PK</u>**) dan kunci tamu (*FK*):

* **KATEGORI** (**<u>id_kategori</u>**, nama_kategori, deskripsi)
* **INSTRUKTUR** (**<u>id_instruktur</u>**, nidn, nama, email, spesialisasi, honor_per_sesi)
* **MAHASISWA** (**<u>id_mahasiswa</u>**, nim, nama, email, no_hp, tgl_daftar)
* **KURSUS** (**<u>id_kursus</u>**, *id_kategori*, *id_instruktur*, kode_kursus, judul_kursus, biaya, kuota_maks, status_kursus)
* **MODUL_MATERI** (**<u>id_modul</u>**, *id_kursus*, urutan_modul, judul_modul, durasi_menit)
* **PENDAFTARAN** (**<u>id_pendaftaran</u>**, *id_mahasiswa*, *id_kursus*, tgl_daftar, status_bayar, nilai_akhir)
* **PEMBAYARAN** (**<u>id_pembayaran</u>**, *id_pendaftaran*, tgl_bayar, jumlah_bayar, metode_bayar, status_verifikasi)

---

## 4. Proses Normalisasi (1NF hingga 3NF)
Untuk mencegah anomali penyisipan (*insert anomaly*), pembaruan (*update anomaly*), dan penghapusan (*delete anomaly*), rancangan data diuji melalui tahapan normalisasi berikut:

### Tahap 1: Bentuk Tidak Normal (*Unnormalized Form / UNF*)
Pada pencatatan awal berbentuk formulir/spreadsheet, seluruh data transaksi pendaftaran digabung dalam satu struktur:
> `UNF(id_pendaftaran, tgl_daftar, nim, nama_mhs, email_mhs, kode_kursus, judul_kursus, nama_kategori, nidn_instruktur, nama_instruktur, honor_instruktur, daftar_modul, biaya_kursus, status_bayar, tgl_bayar, jumlah_bayar, metode_bayar, nilai_akhir)`

**Masalah pada UNF:** Atribut `daftar_modul` berisi nilai berulang (*repeating group*) karena satu kursus memiliki banyak modul materi, dan data master mahasiswa/kursus tertulis berulang di setiap baris pendaftaran.

### Tahap 2: First Normal Form (1NF)
**Syarat:** Setiap atribut bersifat atomik (bernilai tunggal) dan memiliki *Primary Key* yang jelas.  
**Tindakan & Alasan:** Memecah atribut berulang `daftar_modul` menjadi baris/entitas tersendiri (`MODUL_MATERI`) sehingga setiap sel hanya menyimpan satu nilai tunggal.

### Tahap 3: Second Normal Form (2NF)
**Syarat:** Memenuhi 1NF dan tidak ada ketergantungan fungsional parsial (*partial dependency*) atribut non-kunci terhadap sebagian *Composite Key*.  
**Tindakan & Alasan:**
* Identitas mahasiswa (`nim`, `nama_mhs`, `email_mhs`, `no_hp`) hanya bergantung pada `id_mahasiswa`, sehingga dipisahkan ke tabel **`MAHASISWA`**.
* Detail kursus (`kode_kursus`, `judul_kursus`, `biaya`, `kuota_maks`) hanya bergantung pada `id_kursus`, sehingga dipisahkan ke tabel **`KURSUS`**.
* Modul materi (`urutan_modul`, `judul_modul`, `durasi_menit`) bergantung penuh pada `id_modul` dengan referensi ke `id_kursus` pada tabel **`MODUL_MATERI`**.
* Transaksi pendaftaran menghubungkan `id_mahasiswa` dan `id_kursus` pada tabel **`PENDAFTARAN`** (dengan *surrogate key* `id_pendaftaran` serta `UNIQUE(id_mahasiswa, id_kursus)`).

### Tahap 4: Third Normal Form (3NF)
**Syarat:** Memenuhi 2NF dan tidak ada ketergantungan transitif (*transitive dependency*) antar-atribut non-kunci.  
**Tindakan & Alasan:**
* Pada entitas kursus, atribut `deskripsi_kategori` bergantung pada `nama_kategori` (bukan langsung pada `id_kursus`), sehingga dipisahkan ke tabel **`KATEGORI`**.
* Atribut `nama_instruktur`, `email_instruktur`, `spesialisasi`, dan `honor_per_sesi` bergantung pada `nidn`/`id_instruktur` (bukan pada `id_kursus`), sehingga dipisahkan ke tabel **`INSTRUKTUR`**.
* Atribut transaksi pembayaran (`tgl_bayar`, `jumlah_bayar`, `metode_bayar`, `status_verifikasi`) bergantung pada bukti transaksi `id_pembayaran` (bukan pada atribut nilai akademik), sehingga dipisahkan ke tabel **`PEMBAYARAN`** yang berelasi `1:1` dengan `PENDAFTARAN`.

**Kesimpulan Normalisasi:** Seluruh 7 tabel telah berada dalam bentuk **3NF** sehingga bebas dari redundansi data master dan menjamin konsistensi integritas referensial.

---

## 5. Data Dictionary (Kamus Data Oracle)

### 5.1 Tabel `KATEGORI`
| Nama Kolom | Tipe Data Oracle | Constraint | Keterangan |
| :--- | :--- | :--- | :--- |
| `id_kategori` | `NUMBER(10)` | `PK`, `NOT NULL` | Identitas unik kategori kursus (Identity/Sequence) |
| `nama_kategori` | `VARCHAR2(50)` | `UNIQUE`, `NOT NULL` | Nama kategori (misal: *Database*, *Web Development*) |
| `deskripsi` | `VARCHAR2(255)` | `NULL` | Penjelasan singkat ruang lingkup kategori |

### 5.2 Tabel `INSTRUKTUR`
| Nama Kolom | Tipe Data Oracle | Constraint | Keterangan |
| :--- | :--- | :--- | :--- |
| `id_instruktur` | `NUMBER(10)` | `PK`, `NOT NULL` | Identitas unik instruktur |
| `nidn` | `VARCHAR2(20)` | `UNIQUE`, `NOT NULL` | Nomor Induk Dosen/Instruktur Nasional |
| `nama` | `VARCHAR2(100)` | `NOT NULL` | Nama lengkap beserta gelar instruktur |
| `email` | `VARCHAR2(100)` | `UNIQUE`, `NOT NULL` | Alamat surel resmi instruktur |
| `spesialisasi` | `VARCHAR2(100)` | `NOT NULL` | Bidang keahlian utama instruktur |
| `honor_per_sesi` | `NUMBER(12,2)` | `NOT NULL`, `CHECK (>= 0)` | Tarif honor mengajar per sesi dalam Rupiah |

### 5.3 Tabel `MAHASISWA`
| Nama Kolom | Tipe Data Oracle | Constraint | Keterangan |
| :--- | :--- | :--- | :--- |
| `id_mahasiswa` | `NUMBER(10)` | `PK`, `NOT NULL` | Identitas unik peserta/mahasiswa |
| `nim` | `VARCHAR2(20)` | `UNIQUE`, `NOT NULL` | Nomor Induk Mahasiswa |
| `nama` | `VARCHAR2(100)` | `NOT NULL` | Nama lengkap mahasiswa |
| `email` | `VARCHAR2(100)` | `UNIQUE`, `NOT NULL` | Alamat surel aktif mahasiswa |
| `no_hp` | `VARCHAR2(20)` | `NOT NULL` | Nomor telepon/WhatsApp aktif |
| `tgl_daftar` | `DATE` | `DEFAULT SYSDATE`, `NOT NULL` | Tanggal pembuatan akun mahasiswa |

### 5.4 Tabel `KURSUS`
| Nama Kolom | Tipe Data Oracle | Constraint | Keterangan |
| :--- | :--- | :--- | :--- |
| `id_kursus` | `NUMBER(10)` | `PK`, `NOT NULL` | Identitas unik kursus |
| `id_kategori` | `NUMBER(10)` | `FK -> KATEGORI`, `NOT NULL` | Referensi kategori kursus |
| `id_instruktur` | `NUMBER(10)` | `FK -> INSTRUKTUR`, `NOT NULL` | Referensi instruktur pengampu |
| `kode_kursus` | `VARCHAR2(15)` | `UNIQUE`, `NOT NULL` | Kode unik kursus (misal: `DB-101`) |
| `judul_kursus` | `VARCHAR2(150)` | `NOT NULL` | Nama/judul lengkap kursus |
| `biaya` | `NUMBER(12,2)` | `NOT NULL`, `CHECK (>= 0)` | Biaya pendaftaran kursus (Rp) |
| `kuota_maks` | `NUMBER(4)` | `NOT NULL`, `CHECK (> 0)` | Kapasitas maksimal peserta dalam kelas |
| `status_kursus` | `VARCHAR2(15)` | `DEFAULT 'AKTIF'`, `CHECK IN ('AKTIF','NONAKTIF','PENUH')` | Status ketersediaan kelas |

### 5.5 Tabel `MODUL_MATERI`
| Nama Kolom | Tipe Data Oracle | Constraint | Keterangan |
| :--- | :--- | :--- | :--- |
| `id_modul` | `NUMBER(10)` | `PK`, `NOT NULL` | Identitas unik modul pembelajaran |
| `id_kursus` | `NUMBER(10)` | `FK -> KURSUS`, `NOT NULL` | Referensi kursus pemilik modul |
| `urutan_modul` | `NUMBER(3)` | `NOT NULL`, `CHECK (> 0)` | Nomor urut bab/pertemuan (unik per kursus) |
| `judul_modul` | `VARCHAR2(150)` | `NOT NULL` | Judul topik materi pada modul |
| `durasi_menit` | `NUMBER(4)` | `NOT NULL`, `CHECK (> 0)` | Estimasi durasi belajar dalam satuan menit |

### 5.6 Tabel `PENDAFTARAN`
| Nama Kolom | Tipe Data Oracle | Constraint | Keterangan |
| :--- | :--- | :--- | :--- |
| `id_pendaftaran` | `NUMBER(10)` | `PK`, `NOT NULL` | Identitas unik transaksi pendaftaran |
| `id_mahasiswa` | `NUMBER(10)` | `FK -> MAHASISWA`, `NOT NULL` | Referensi mahasiswa pendaftar |
| `id_kursus` | `NUMBER(10)` | `FK -> KURSUS`, `NOT NULL` | Referensi kursus yang diambil |
| `tgl_daftar` | `DATE` | `DEFAULT SYSDATE`, `NOT NULL` | Tanggal pendaftaran dilakukan |
| `status_bayar` | `VARCHAR2(15)` | `DEFAULT 'BELUM_LUNAS'`, `CHECK IN ('BELUM_LUNAS','LUNAS','BATAL')` | Status pelunasan biaya kursus |
| `nilai_akhir` | `NUMBER(5,2)` | `NULL`, `CHECK (BETWEEN 0 AND 100)` | Nilai evaluasi akhir peserta (0–100) |

### 5.7 Tabel `PEMBAYARAN`
| Nama Kolom | Tipe Data Oracle | Constraint | Keterangan |
| :--- | :--- | :--- | :--- |
| `id_pembayaran` | `NUMBER(10)` | `PK`, `NOT NULL` | Identitas unik bukti pembayaran |
| `id_pendaftaran` | `NUMBER(10)` | `FK -> PENDAFTARAN`, `UNIQUE`, `NOT NULL` | Referensi pendaftaran (relasi 1:1) |
| `tgl_bayar` | `DATE` | `DEFAULT SYSDATE`, `NOT NULL` | Tanggal transaksi pembayaran dilakukan |
| `jumlah_bayar` | `NUMBER(12,2)` | `NOT NULL`, `CHECK (> 0)` | Nominal uang yang dibayarkan (Rp) |
| `metode_bayar` | `VARCHAR2(20)` | `NOT NULL`, `CHECK IN ('TRANSFER','VA','EWALLET')` | Kanal pembayaran yang digunakan |
| `status_verifikasi` | `VARCHAR2(20)` | `DEFAULT 'MENUNGGU'`, `CHECK IN ('MENUNGGU','TERVERIFIKASI','DITOLAK')` | Status validasi oleh Admin Akademik |
