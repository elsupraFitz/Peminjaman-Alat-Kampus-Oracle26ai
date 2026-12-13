-- ============================================================================
-- D06 : PORTOFOLIO QUERY DQL (5 BUSINESS QUESTIONS)
-- Proyek      : Sistem Informasi Peminjaman Alat Kampus
-- Mata Kuliah : INF209 - Basis Data
-- Target DBMS : Oracle Database 26ai (Service: FREEPDB1)
-- Urutan Eksekusi : 4 (Jalankan setelah D05_dml_seed_data.sql)
-- ============================================================================

SET DEFINE OFF;

-- ============================================================================
-- BQ-01 : Alat apa saja yang tersedia beserta jumlah stok dan lokasi raknya?
-- Teknik : INNER JOIN, Conditional Filtering, Kalkulasi Unit Dipinjam
-- ============================================================================
SELECT 
    a.kode_alat,
    a.nama_alat,
    a.merk,
    k.nama_kategori,
    k.lokasi_rak,
    a.jumlah_total,
    a.jumlah_tersedia,
    (a.jumlah_total - a.jumlah_tersedia) AS sedang_dipinjam,
    a.kondisi
FROM ALAT a
INNER JOIN KATEGORI k ON a.id_kategori = k.id_kategori
WHERE a.jumlah_tersedia > 0
  AND a.kondisi = 'BAIK'
ORDER BY k.nama_kategori ASC, a.kode_alat ASC;

-- ============================================================================
-- BQ-02 : Siapa yang sedang meminjam alat dan kapan tenggat pengembaliannya?
-- Teknik : 5-Table INNER JOIN (PEMINJAMAN, ANGGOTA, PETUGAS, DETAIL_PINJAM, ALAT)
-- ============================================================================
SELECT 
    p.no_pinjam,
    ag.nama AS nama_peminjam,
    ag.jurusan,
    ag.no_hp,
    al.kode_alat,
    al.nama_alat,
    dp.jumlah_pinjam,
    p.tgl_pinjam,
    p.tgl_tenggat,
    pt.nama_petugas AS petugas_melayani
FROM PEMINJAMAN p
INNER JOIN ANGGOTA ag ON p.id_anggota = ag.id_anggota
INNER JOIN PETUGAS pt ON p.id_petugas = pt.id_petugas
INNER JOIN DETAIL_PINJAM dp ON p.no_pinjam = dp.no_pinjam
INNER JOIN ALAT al ON dp.kode_alat = al.kode_alat
WHERE dp.status_detail = 'DIPINJAM'
ORDER BY p.tgl_tenggat ASC, p.no_pinjam ASC;

-- ============================================================================
-- BQ-03 : Kategori alat apa yang paling sering dipinjam?
-- Teknik : Multi-Table JOIN, Agregasi COUNT & SUM, GROUP BY, HAVING
-- ============================================================================
SELECT 
    k.nama_kategori,
    k.lokasi_rak,
    COUNT(dp.kode_alat) AS frekuensi_peminjaman,
    SUM(dp.jumlah_pinjam) AS total_unit_dipinjam
FROM KATEGORI k
INNER JOIN ALAT a ON k.id_kategori = a.id_kategori
INNER JOIN DETAIL_PINJAM dp ON a.kode_alat = dp.kode_alat
GROUP BY k.nama_kategori, k.lokasi_rak
HAVING SUM(dp.jumlah_pinjam) >= 1
ORDER BY total_unit_dipinjam DESC, frekuensi_peminjaman DESC;

-- ============================================================================
-- BQ-04 : Anggota mana yang memiliki transaksi peminjaman paling banyak?
-- Teknik : INNER JOIN, GROUP BY, HAVING dengan Scalar Subquery (MAX)
-- ============================================================================
SELECT 
    ag.id_anggota,
    ag.nama AS nama_anggota,
    ag.jurusan,
    COUNT(DISTINCT p.no_pinjam) AS total_transaksi,
    SUM(dp.jumlah_pinjam) AS total_unit_pernah_dipinjam
FROM ANGGOTA ag
INNER JOIN PEMINJAMAN p ON ag.id_anggota = p.id_anggota
INNER JOIN DETAIL_PINJAM dp ON p.no_pinjam = dp.no_pinjam
GROUP BY ag.id_anggota, ag.nama, ag.jurusan
HAVING COUNT(DISTINCT p.no_pinjam) = (
    SELECT MAX(COUNT(no_pinjam))
    FROM PEMINJAMAN
    GROUP BY id_anggota
)
ORDER BY ag.nama ASC;

-- ============================================================================
-- BQ-05 : Transaksi mana yang terlambat dan berapa estimasi dendanya?
-- Teknik : Multi-Table JOIN, Kalkulasi Tanggal (SYSDATE), Aggregasi LISTAGG
-- Catatan: Tarif denda Rp 5.000/hari sesuai Aturan Bisnis No. 11
-- ============================================================================
SELECT 
    p.no_pinjam,
    ag.nama AS nama_peminjam,
    ag.no_hp,
    p.tgl_pinjam,
    p.tgl_tenggat,
    (TRUNC(SYSDATE) - TRUNC(p.tgl_tenggat)) AS lama_terlambat_hari,
    ((TRUNC(SYSDATE) - TRUNC(p.tgl_tenggat)) * 5000) AS estimasi_denda_rp,
    LISTAGG(al.nama_alat || ' (' || dp.jumlah_pinjam || ' unit)', ', ') 
        WITHIN GROUP (ORDER BY al.kode_alat) AS daftar_alat_belum_kembali
FROM PEMINJAMAN p
INNER JOIN ANGGOTA ag ON p.id_anggota = ag.id_anggota
INNER JOIN DETAIL_PINJAM dp ON p.no_pinjam = dp.no_pinjam
INNER JOIN ALAT al ON dp.kode_alat = al.kode_alat
WHERE dp.status_detail = 'DIPINJAM'
  AND TRUNC(SYSDATE) > TRUNC(p.tgl_tenggat)
GROUP BY 
    p.no_pinjam, ag.nama, ag.no_hp, p.tgl_pinjam, p.tgl_tenggat
ORDER BY lama_terlambat_hari DESC;
