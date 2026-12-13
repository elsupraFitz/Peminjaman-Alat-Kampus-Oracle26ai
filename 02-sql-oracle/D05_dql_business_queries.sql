-- ============================================================================
-- D05 : PORTOFOLIO QUERY DQL (5 BUSINESS QUESTIONS) - SMARTEDU DATABASE
-- Mata Kuliah : INF209 - Basis Data
-- Target DBMS : Oracle Database 26ai
-- Urutan Eksekusi : 3 (Jalankan setelah D04_dml_seed_data.sql)
-- ============================================================================

SET DEFINE OFF;

-- ============================================================================
-- BQ-01 : Katalog Kursus Aktif, Instruktur, Jumlah Peserta & Sisa Kuota
-- Teknik : Multi-Table JOIN (INNER & LEFT JOIN), GROUP BY, NVL
-- ============================================================================
SELECT 
    k.kode_kursus,
    k.judul_kursus,
    kat.nama_kategori,
    ins.nama AS nama_instruktur,
    k.biaya,
    k.kuota_maks,
    COUNT(p.id_pendaftaran) AS peserta_terdaftar,
    (k.kuota_maks - COUNT(p.id_pendaftaran)) AS sisa_kuota
FROM KURSUS k
INNER JOIN KATEGORI kat ON k.id_kategori = kat.id_kategori
INNER JOIN INSTRUKTUR ins ON k.id_instruktur = ins.id_instruktur
LEFT JOIN PENDAFTARAN p 
    ON k.id_kursus = p.id_kursus 
    AND p.status_bayar IN ('LUNAS', 'BELUM_LUNAS')
WHERE k.status_kursus = 'AKTIF'
GROUP BY 
    k.kode_kursus, k.judul_kursus, kat.nama_kategori, 
    ins.nama, k.biaya, k.kuota_maks
ORDER BY sisa_kuota ASC, k.kode_kursus ASC;

-- ============================================================================
-- BQ-02 : Total Pendapatan Terverifikasi per Kategori Kursus (> Rp 500.000)
-- Teknik : 4-Table JOIN, SUM, COUNT, GROUP BY, HAVING
-- ============================================================================
SELECT 
    kat.nama_kategori,
    COUNT(DISTINCT k.id_kursus) AS jumlah_kursus,
    COUNT(pb.id_pembayaran) AS transaksi_lunas,
    SUM(pb.jumlah_bayar) AS total_pendapatan
FROM KATEGORI kat
INNER JOIN KURSUS k ON kat.id_kategori = k.id_kategori
INNER JOIN PENDAFTARAN pd ON k.id_kursus = pd.id_kursus
INNER JOIN PEMBAYARAN pb ON pd.id_pendaftaran = pb.id_pendaftaran
WHERE pb.status_verifikasi = 'TERVERIFIKASI'
GROUP BY kat.nama_kategori
HAVING SUM(pb.jumlah_bayar) > 500000
ORDER BY total_pendapatan DESC;

-- ============================================================================
-- BQ-03 : Daftar Mahasiswa dengan Status Pembayaran BELUM_LUNAS (Penagihan)
-- Teknik : Multi-Table JOIN & Conditional Filtering
-- ============================================================================
SELECT 
    m.nim,
    m.nama AS nama_mahasiswa,
    m.no_hp,
    k.kode_kursus,
    k.judul_kursus,
    k.biaya AS tagihan_biaya,
    pd.tgl_daftar,
    NVL(pb.status_verifikasi, 'BELUM_BAYAR') AS status_pembayaran
FROM PENDAFTARAN pd
INNER JOIN MAHASISWA m ON pd.id_mahasiswa = m.id_mahasiswa
INNER JOIN KURSUS k ON pd.id_kursus = k.id_kursus
LEFT JOIN PEMBAYARAN pb ON pd.id_pendaftaran = pb.id_pendaftaran
WHERE pd.status_bayar = 'BELUM_LUNAS'
ORDER BY pd.tgl_daftar ASC;

-- ============================================================================
-- BQ-04 : Instruktur dengan Rata-Rata Nilai Peserta di Atas Rata-Rata Global
-- Teknik : GROUP BY, AVG, HAVING dengan Scalar Subquery
-- ============================================================================
SELECT 
    ins.nidn,
    ins.nama AS nama_instruktur,
    ins.spesialisasi,
    COUNT(pd.id_pendaftaran) AS total_peserta_dinilai,
    ROUND(AVG(pd.nilai_akhir), 2) AS rata_rata_nilai_instruktur,
    (SELECT ROUND(AVG(nilai_akhir), 2) 
     FROM PENDAFTARAN 
     WHERE nilai_akhir IS NOT NULL) AS rata_rata_global
FROM INSTRUKTUR ins
INNER JOIN KURSUS k ON ins.id_instruktur = k.id_instruktur
INNER JOIN PENDAFTARAN pd ON k.id_kursus = pd.id_kursus
WHERE pd.nilai_akhir IS NOT NULL
GROUP BY ins.nidn, ins.nama, ins.spesialisasi
HAVING AVG(pd.nilai_akhir) >= (
    SELECT AVG(nilai_akhir) 
    FROM PENDAFTARAN 
    WHERE nilai_akhir IS NOT NULL
)
ORDER BY rata_rata_nilai_instruktur DESC;

-- ============================================================================
-- BQ-05 : Rekap Kurikulum (Jumlah Modul & Durasi) untuk Kursus yang Sudah Ada Peserta Lunas
-- Teknik : JOIN, Agregasi SUM/COUNT, dan IN Subquery
-- ============================================================================
SELECT 
    k.kode_kursus,
    k.judul_kursus,
    COUNT(mm.id_modul) AS total_modul,
    SUM(mm.durasi_menit) AS total_durasi_menit,
    ROUND(SUM(mm.durasi_menit) / 60, 2) AS total_durasi_jam
FROM KURSUS k
INNER JOIN MODUL_MATERI mm ON k.id_kursus = mm.id_kursus
WHERE k.id_kursus IN (
    SELECT DISTINCT id_kursus 
    FROM PENDAFTARAN 
    WHERE status_bayar = 'LUNAS'
)
GROUP BY k.kode_kursus, k.judul_kursus
ORDER BY total_durasi_menit DESC;
