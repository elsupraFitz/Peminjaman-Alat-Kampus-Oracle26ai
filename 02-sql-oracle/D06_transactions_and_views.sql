-- ============================================================================
-- D06 : TRANSAKSI (COMMIT, ROLLBACK, SAVEPOINT) & VIEW - SMARTEDU DATABASE
-- Mata Kuliah : INF209 - Basis Data
-- Target DBMS : Oracle Database 26ai
-- Urutan Eksekusi : 4 (Jalankan setelah D05_dql_business_queries.sql)
-- ============================================================================

SET DEFINE OFF;
SET SERVEROUTPUT ON;

-- ============================================================================
-- BAGIAN A : DEMONSTRASI TRANSAKSI (SAVEPOINT, ROLLBACK, COMMIT)
-- ============================================================================

-- A.1 Cek Kondisi SEBELUM Transaksi
SELECT kode_kursus, judul_kursus, biaya 
FROM KURSUS 
WHERE kode_kursus IN ('DB-101', 'WEB-101')
ORDER BY kode_kursus;

-- A.2 Mulai Transaksi: Naikkan biaya DB-101 sebesar Rp 25.000
UPDATE KURSUS 
SET biaya = biaya + 25000 
WHERE kode_kursus = 'DB-101';

SAVEPOINT sp_kenaikan_db101;

-- A.3 Perubahan Kedua: Naikkan biaya WEB-101 sebesar Rp 50.000 (simulasi salah input)
UPDATE KURSUS 
SET biaya = biaya + 50000 
WHERE kode_kursus = 'WEB-101';

-- Cek kondisi sementara (kedua biaya naik)
SELECT kode_kursus, judul_kursus, biaya AS biaya_sementara
FROM KURSUS 
WHERE kode_kursus IN ('DB-101', 'WEB-101')
ORDER BY kode_kursus;

-- A.4 Batalkan hanya perubahan kedua menggunakan ROLLBACK TO SAVEPOINT
ROLLBACK TO sp_kenaikan_db101;

-- A.5 Simpan permanen perubahan pertama (DB-101) menggunakan COMMIT
COMMIT;

-- A.6 Cek Kondisi SESUDAH Transaksi (DB-101 naik jadi 375.000, WEB-101 tetap 400.000)
SELECT kode_kursus, judul_kursus, biaya AS biaya_final
FROM KURSUS 
WHERE kode_kursus IN ('DB-101', 'WEB-101')
ORDER BY kode_kursus;

-- ============================================================================
-- BAGIAN B : IMPLEMENTASI VIEW (SIMPLE, JOIN, AGGREGATE, CHECK OPTION, READ ONLY)
-- ============================================================================

-- B.1 Simple Updatable View dengan WITH CHECK OPTION
CREATE OR REPLACE VIEW V_KURSUS_AKTIF AS
SELECT id_kursus, kode_kursus, judul_kursus, biaya, kuota_maks, status_kursus
FROM KURSUS
WHERE status_kursus = 'AKTIF'
WITH CHECK OPTION CONSTRAINT ck_view_kursus_aktif;

-- Uji DML Valid pada Updatable View (Mengubah kuota_maks masih memenuhi syarat AKTIF)
UPDATE V_KURSUS_AKTIF
SET kuota_maks = 35
WHERE kode_kursus = 'DB-101';

COMMIT;

-- Uji DML Tidak Valid pada WITH CHECK OPTION (Diharapkan gagal: ORA-01402)
BEGIN
    UPDATE V_KURSUS_AKTIF
    SET status_kursus = 'NONAKTIF'
    WHERE kode_kursus = 'DB-101';
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[TEST WITH CHECK OPTION BERHASIL DITOLAK] ' || SQLERRM);
END;
/

-- B.2 Join View (Menggabungkan 3 tabel: PENDAFTARAN, MAHASISWA, KURSUS)
CREATE OR REPLACE VIEW V_DETAIL_PENDAFTARAN AS
SELECT 
    pd.id_pendaftaran,
    m.nim,
    m.nama AS nama_mahasiswa,
    k.kode_kursus,
    k.judul_kursus,
    pd.tgl_daftar,
    pd.status_bayar,
    pd.nilai_akhir
FROM PENDAFTARAN pd
INNER JOIN MAHASISWA m ON pd.id_mahasiswa = m.id_mahasiswa
INNER JOIN KURSUS k ON pd.id_kursus = k.id_kursus;

SELECT * FROM V_DETAIL_PENDAFTARAN ORDER BY id_pendaftaran;

-- B.3 Aggregate View dengan WITH READ ONLY
CREATE OR REPLACE VIEW V_LAPORAN_PENDAPATAN AS
SELECT 
    kat.nama_kategori,
    COUNT(pb.id_pembayaran) AS jumlah_transaksi,
    SUM(pb.jumlah_bayar) AS total_pendapatan
FROM KATEGORI kat
INNER JOIN KURSUS k ON kat.id_kategori = k.id_kategori
INNER JOIN PENDAFTARAN pd ON k.id_kursus = pd.id_kursus
INNER JOIN PEMBAYARAN pb ON pd.id_pendaftaran = pb.id_pendaftaran
WHERE pb.status_verifikasi = 'TERVERIFIKASI'
GROUP BY kat.nama_kategori
WITH READ ONLY;

SELECT * FROM V_LAPORAN_PENDAPATAN ORDER BY total_pendapatan DESC;

-- Uji DML pada View WITH READ ONLY (Diharapkan gagal: ORA-42399)
BEGIN
    DELETE FROM V_LAPORAN_PENDAPATAN WHERE nama_kategori = 'Basis Data & SQL';
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[TEST WITH READ ONLY BERHASIL DITOLAK] ' || SQLERRM);
END;
/

-- B.4 Demonstrasi DROP VIEW
CREATE OR REPLACE VIEW V_SEMENTARA_UJI AS
SELECT nim, nama, email FROM MAHASISWA;

DROP VIEW V_SEMENTARA_UJI;

-- Verifikasi daftar View aktif yang tersisa di skema
SELECT view_name, read_only 
FROM user_views 
WHERE view_name LIKE 'V_%'
ORDER BY view_name;
