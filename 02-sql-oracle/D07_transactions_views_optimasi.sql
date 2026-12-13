-- ============================================================================
-- D07 : TRANSAKSI, VIEW, OPTIMASI INDEKS (EXPLAIN PLAN) & PRIVILEGE
-- Proyek      : Sistem Informasi Peminjaman Alat Kampus
-- Mata Kuliah : INF209 - Basis Data
-- Target DBMS : Oracle Database 26ai (Service: FREEPDB1)
-- Urutan Eksekusi : 5 (Jalankan setelah D06_dql_business_queries.sql)
-- ============================================================================

SET DEFINE OFF;
SET SERVEROUTPUT ON;

-- ============================================================================
-- BAGIAN A : DEMONSTRASI TRANSAKSI (ROLLBACK, SAVEPOINT, COMMIT) [TC08 & TC09]
-- ============================================================================

-- A.1 Cek Kondisi Awal Stok & Master Alat Sebelum Transaksi
SELECT kode_alat, nama_alat, jumlah_total, jumlah_tersedia
FROM ALAT
WHERE kode_alat IN ('AUD-001', 'TRP-001')
ORDER BY kode_alat;

-- A.2 Uji ROLLBACK Penuh (TC08): Ubah stok total lalu batalkan
UPDATE ALAT SET jumlah_total = 99 WHERE kode_alat = 'AUD-001';
ROLLBACK;

-- Verifikasi TC08: jumlah_total AUD-001 kembali ke nilai semula (6)
SELECT kode_alat, jumlah_total AS setelah_rollback_penuh
FROM ALAT
WHERE kode_alat = 'AUD-001';

-- A.3 Uji SAVEPOINT & ROLLBACK TO SAVEPOINT (TC09)
-- Perubahan 1 (Valid): Tambah 2 unit baru pada TRP-001
UPDATE ALAT
SET jumlah_total    = jumlah_total + 2,
    jumlah_tersedia = jumlah_tersedia + 2
WHERE kode_alat = 'TRP-001';

SAVEPOINT sp_tambah_tripod;

-- Perubahan 2 (Simulasi salah input): Tambah 10 unit pada AUD-001
UPDATE ALAT
SET jumlah_total    = jumlah_total + 10,
    jumlah_tersedia = jumlah_tersedia + 10
WHERE kode_alat = 'AUD-001';

-- Batalkan hanya Perubahan 2, pertahankan Perubahan 1
ROLLBACK TO sp_tambah_tripod;

-- Simpan permanen Perubahan 1
COMMIT;

-- Verifikasi TC09: TRP-001 bertambah 2 unit (jadi 8), AUD-001 tetap 6
SELECT kode_alat, nama_alat, jumlah_total, jumlah_tersedia
FROM ALAT
WHERE kode_alat IN ('AUD-001', 'TRP-001')
ORDER BY kode_alat;

-- ============================================================================
-- BAGIAN B : IMPLEMENTASI VIEW (UPDATABLE, CHECK OPTION, READ ONLY, AGGREGATE)
-- ============================================================================

-- B.1 Simple Updatable View dengan WITH CHECK OPTION (TC10)
CREATE OR REPLACE VIEW V_ANGGOTA_AKTIF AS
SELECT id_anggota, nama, email, no_hp, jurusan, status_anggota
FROM ANGGOTA
WHERE status_anggota = 'AKTIF'
WITH CHECK OPTION CONSTRAINT ck_view_anggota_aktif;

-- Uji UPDATE valid melalui view (mengubah jurusan masih mempertahankan status AKTIF)
UPDATE V_ANGGOTA_AKTIF
SET jurusan = 'Teknik Informatika'
WHERE id_anggota = 1;

COMMIT;

-- Uji UPDATE tidak valid pada WITH CHECK OPTION (Diharapkan ditolak: ORA-01402)
BEGIN
    UPDATE V_ANGGOTA_AKTIF
    SET status_anggota = 'NONAKTIF'
    WHERE id_anggota = 1;
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[TC10 PASS - WITH CHECK OPTION MENOLAK] ' || SQLERRM);
END;
/

-- B.2 Join View dengan WITH READ ONLY untuk Laporan Peminjaman (TC11)
CREATE OR REPLACE VIEW V_LAPORAN_PEMINJAMAN AS
SELECT 
    p.no_pinjam,
    ag.nama AS nama_anggota,
    ag.jurusan,
    pt.nama_petugas,
    al.kode_alat,
    al.nama_alat,
    dp.jumlah_pinjam,
    p.tgl_pinjam,
    p.tgl_tenggat,
    dp.tgl_kembali,
    dp.status_detail,
    p.status_pinjam
FROM PEMINJAMAN p
INNER JOIN ANGGOTA ag ON p.id_anggota = ag.id_anggota
INNER JOIN PETUGAS pt ON p.id_petugas = pt.id_petugas
INNER JOIN DETAIL_PINJAM dp ON p.no_pinjam = dp.no_pinjam
INNER JOIN ALAT al ON dp.kode_alat = al.kode_alat
WITH READ ONLY;

SELECT * FROM V_LAPORAN_PEMINJAMAN ORDER BY no_pinjam, kode_alat;

-- Uji DML pada View WITH READ ONLY (Diharapkan ditolak: ORA-42399)
BEGIN
    DELETE FROM V_LAPORAN_PEMINJAMAN WHERE no_pinjam = 'PJM-2026-001';
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[TC11 PASS - WITH READ ONLY MENOLAK] ' || SQLERRM);
END;
/

-- B.3 Aggregate View untuk Rekap Inventaris & Peminjaman per Kategori
CREATE OR REPLACE VIEW V_REKAP_KATEGORI AS
SELECT 
    k.id_kategori,
    k.nama_kategori,
    k.lokasi_rak,
    COUNT(DISTINCT a.kode_alat) AS jumlah_jenis_alat,
    NVL(SUM(a.jumlah_total), 0) AS total_unit_inventaris,
    NVL(SUM(a.jumlah_tersedia), 0) AS total_unit_tersedia
FROM KATEGORI k
LEFT JOIN ALAT a ON k.id_kategori = a.id_kategori
GROUP BY k.id_kategori, k.nama_kategori, k.lokasi_rak;

SELECT * FROM V_REKAP_KATEGORI ORDER BY nama_kategori;

-- B.4 Demonstrasi DROP VIEW pada Objek Uji Sementara
CREATE OR REPLACE VIEW V_SEMENTARA_UJI AS
SELECT id_petugas, nama_petugas, jabatan FROM PETUGAS;

DROP VIEW V_SEMENTARA_UJI;

SELECT view_name, read_only
FROM user_views
WHERE view_name LIKE 'V_%'
ORDER BY view_name;

-- ============================================================================
-- BAGIAN C : OPTIMASI INDEKS & ANALISIS EXECUTION PLAN (EXPLAIN PLAN)
-- ============================================================================

-- Bersihkan indeks non-unik lama jika skrip dijalankan ulang
BEGIN
    FOR idx IN (
        SELECT index_name FROM user_indexes 
        WHERE index_name IN (
            'IDX_ALAT_KATEGORI',
            'IDX_PINJAM_ANGGOTA',
            'IDX_PINJAM_PETUGAS',
            'IDX_PINJAM_STATUS_TENGGAT',
            'IDX_DETAIL_KODE_STATUS'
        )
    ) LOOP
        EXECUTE IMMEDIATE 'DROP INDEX ' || idx.index_name;
    END LOOP;
END;
/

-- C.1 EXPLAIN PLAN SEBELUM PEMBUATAN INDEKS
EXPLAIN PLAN SET STATEMENT_ID = 'PLAN_SEBELUM_INDEX' FOR
SELECT p.no_pinjam, ag.nama, al.nama_alat, dp.jumlah_pinjam, p.tgl_tenggat
FROM PEMINJAMAN p
JOIN ANGGOTA ag ON p.id_anggota = ag.id_anggota
JOIN DETAIL_PINJAM dp ON p.no_pinjam = dp.no_pinjam
JOIN ALAT al ON dp.kode_alat = al.kode_alat
WHERE p.status_pinjam = 'BERJALAN'
  AND dp.status_detail = 'DIPINJAM';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'PLAN_SEBELUM_INDEX', 'BASIC +COST +ROWS'));

-- C.2 Pembuatan Indeks pada Kolom Foreign Key & Filter Pencarian
CREATE INDEX idx_alat_kategori ON ALAT (id_kategori);
CREATE INDEX idx_pinjam_anggota ON PEMINJAMAN (id_anggota);
CREATE INDEX idx_pinjam_petugas ON PEMINJAMAN (id_petugas);
CREATE INDEX idx_pinjam_status_tenggat ON PEMINJAMAN (status_pinjam, tgl_tenggat);
CREATE INDEX idx_detail_kode_status ON DETAIL_PINJAM (kode_alat, status_detail);

-- C.3 EXPLAIN PLAN SESUDAH PEMBUATAN INDEKS
EXPLAIN PLAN SET STATEMENT_ID = 'PLAN_SESUDAH_INDEX' FOR
SELECT p.no_pinjam, ag.nama, al.nama_alat, dp.jumlah_pinjam, p.tgl_tenggat
FROM PEMINJAMAN p
JOIN ANGGOTA ag ON p.id_anggota = ag.id_anggota
JOIN DETAIL_PINJAM dp ON p.no_pinjam = dp.no_pinjam
JOIN ALAT al ON dp.kode_alat = al.kode_alat
WHERE p.status_pinjam = 'BERJALAN'
  AND dp.status_detail = 'DIPINJAM';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'PLAN_SESUDAH_INDEX', 'BASIC +COST +ROWS'));

-- ============================================================================
-- BAGIAN D : KEAMANAN & MANAJEMEN PRIVILEGE (LEAST PRIVILEGE PRINCIPLE)
-- ============================================================================

-- Buat user aplikasi terpisah (tanpa hak DBA) untuk operasional petugas
BEGIN
    EXECUTE IMMEDIATE 'DROP USER petugas_inventaris CASCADE';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE <> -1918 THEN RAISE; END IF; -- Abaikan jika user belum ada
END;
/

CREATE USER petugas_inventaris IDENTIFIED BY "PetugasLab2026"
DEFAULT TABLESPACE USERS
QUOTA 10M ON USERS;

-- Berikan hak akses minimal (hanya koneksi & transaksi operasional, tanpa DROP/DELETE master)
GRANT CREATE SESSION TO petugas_inventaris;
GRANT SELECT ON ANGGOTA TO petugas_inventaris;
GRANT SELECT ON PETUGAS TO petugas_inventaris;
GRANT SELECT ON KATEGORI TO petugas_inventaris;
GRANT SELECT, UPDATE ON ALAT TO petugas_inventaris;
GRANT SELECT, INSERT, UPDATE ON PEMINJAMAN TO petugas_inventaris;
GRANT SELECT, INSERT, UPDATE, DELETE ON DETAIL_PINJAM TO petugas_inventaris;
GRANT SELECT ON V_LAPORAN_PEMINJAMAN TO petugas_inventaris;
GRANT SELECT ON V_REKAP_KATEGORI TO petugas_inventaris;

-- Demonstrasi REVOKE: Cabut hak DELETE pada DETAIL_PINJAM agar riwayat audit terjaga
REVOKE DELETE ON DETAIL_PINJAM FROM petugas_inventaris;

-- Verifikasi daftar privilege aktif milik user petugas_inventaris
SELECT grantee, table_name, privilege
FROM user_tab_privs
WHERE grantee = 'PETUGAS_INVENTARIS'
ORDER BY table_name, privilege;
