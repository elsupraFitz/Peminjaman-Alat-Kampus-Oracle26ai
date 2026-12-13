-- ============================================================================
-- D04 : TRIGGER STOK, COMPOUND TRIGGER, EXPLICIT CURSOR & EXCEPTION HANDLING
-- Proyek      : Sistem Informasi Peminjaman Alat Kampus
-- Mata Kuliah : INF209 - Basis Data
-- Target DBMS : Oracle Database 26ai (Service: FREEPDB1)
-- Urutan Eksekusi : 2 (Jalankan setelah D03_ddl_schema.sql)
-- ============================================================================

SET DEFINE OFF;
SET SERVEROUTPUT ON;

-- ============================================================================
-- 1. TRIGGER PENGELOLA STOK & VALIDASI (INSERT, UPDATE, DELETE)
-- ============================================================================
CREATE OR REPLACE TRIGGER trg_detail_pinjam_stok
BEFORE INSERT OR UPDATE OF status_detail OR DELETE ON DETAIL_PINJAM
FOR EACH ROW
DECLARE
    v_tersedia       ALAT.jumlah_tersedia%TYPE;
    v_kondisi_alat   ALAT.kondisi%TYPE;
    v_status_anggota ANGGOTA.status_anggota%TYPE;
BEGIN
    IF INSERTING THEN
        -- Cek status keaktifan anggota dari header PEMINJAMAN
        SELECT a.status_anggota
        INTO v_status_anggota
        FROM PEMINJAMAN p
        JOIN ANGGOTA a ON p.id_anggota = a.id_anggota
        WHERE p.no_pinjam = :NEW.no_pinjam;

        IF v_status_anggota <> 'AKTIF' THEN
            RAISE_APPLICATION_ERROR(-20003, 'Transaksi ditolak: Status anggota NONAKTIF.');
        END IF;

        -- Kunci baris alat (FOR UPDATE) agar stok aman dari bentrok transaksi bersamaan
        SELECT jumlah_tersedia, kondisi
        INTO v_tersedia, v_kondisi_alat
        FROM ALAT
        WHERE kode_alat = :NEW.kode_alat
        FOR UPDATE;

        IF v_kondisi_alat <> 'BAIK' THEN
            RAISE_APPLICATION_ERROR(-20002, 'Transaksi ditolak: Alat ' || :NEW.kode_alat || ' sedang dalam kondisi ' || v_kondisi_alat || '.');
        END IF;

        IF :NEW.jumlah_pinjam > v_tersedia THEN
            RAISE_APPLICATION_ERROR(-20001, 'Stok tidak mencukupi untuk alat ' || :NEW.kode_alat || '. Tersedia: ' || v_tersedia || ', diminta: ' || :NEW.jumlah_pinjam || '.');
        END IF;

        -- Kurangi stok tersedia saat alat dipinjam
        IF :NEW.status_detail = 'DIPINJAM' THEN
            UPDATE ALAT
            SET jumlah_tersedia = jumlah_tersedia - :NEW.jumlah_pinjam
            WHERE kode_alat = :NEW.kode_alat;
        END IF;

    ELSIF UPDATING('status_detail') THEN
        -- Tambah kembali stok saat status berubah dari DIPINJAM menjadi DIKEMBALIKAN
        IF :OLD.status_detail = 'DIPINJAM' AND :NEW.status_detail = 'DIKEMBALIKAN' THEN
            UPDATE ALAT
            SET jumlah_tersedia = jumlah_tersedia + :OLD.jumlah_pinjam
            WHERE kode_alat = :OLD.kode_alat;

            IF :NEW.tgl_kembali IS NULL THEN
                :NEW.tgl_kembali := TRUNC(SYSDATE);
            END IF;
        END IF;

    ELSIF DELETING THEN
        -- Kembalikan stok jika baris detail yang masih DIPINJAM dihapus (TC14)
        IF :OLD.status_detail = 'DIPINJAM' THEN
            UPDATE ALAT
            SET jumlah_tersedia = jumlah_tersedia + :OLD.jumlah_pinjam
            WHERE kode_alat = :OLD.kode_alat;
        END IF;
    END IF;
END;
/

-- ============================================================================
-- 2. COMPOUND TRIGGER: OTOMATIS UBAH STATUS PEMINJAMAN JADI 'SELESAI'
--    (Aturan Bisnis 10: Selesai jika seluruh alat pada transaksi dikembalikan)
-- ============================================================================
CREATE OR REPLACE TRIGGER trg_status_peminjaman_selesai
FOR UPDATE OF status_detail ON DETAIL_PINJAM
COMPOUND TRIGGER

    TYPE t_no_pinjam_tab IS TABLE OF PEMINJAMAN.no_pinjam%TYPE INDEX BY PLS_INTEGER;
    g_no_pinjam_list t_no_pinjam_tab;

    AFTER EACH ROW IS
    BEGIN
        IF :NEW.status_detail = 'DIKEMBALIKAN' THEN
            g_no_pinjam_list(g_no_pinjam_list.COUNT + 1) := :NEW.no_pinjam;
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_sisa_dipinjam NUMBER;
    BEGIN
        FOR i IN 1 .. g_no_pinjam_list.COUNT LOOP
            SELECT COUNT(*)
            INTO v_sisa_dipinjam
            FROM DETAIL_PINJAM
            WHERE no_pinjam = g_no_pinjam_list(i)
              AND status_detail = 'DIPINJAM';

            IF v_sisa_dipinjam = 0 THEN
                UPDATE PEMINJAMAN
                SET status_pinjam = 'SELESAI'
                WHERE no_pinjam = g_no_pinjam_list(i)
                  AND status_pinjam = 'BERJALAN';
            END IF;
        END LOOP;
    END AFTER STATEMENT;

END trg_status_peminjaman_selesai;
/

-- ============================================================================
-- 3. STORED PROCEDURE DENGAN EXPLICIT CURSOR (Laporan Transaksi Berjalan)
-- ============================================================================
CREATE OR REPLACE PROCEDURE prc_laporan_pinjam_berjalan AS
    CURSOR c_pinjam_aktif IS
        SELECT 
            p.no_pinjam,
            a.nama AS nama_anggota,
            p.tgl_pinjam,
            p.tgl_tenggat,
            GREATEST(0, TRUNC(SYSDATE) - TRUNC(p.tgl_tenggat)) AS hari_terlambat,
            GREATEST(0, TRUNC(SYSDATE) - TRUNC(p.tgl_tenggat)) * 5000 AS estimasi_denda
        FROM PEMINJAMAN p
        JOIN ANGGOTA a ON p.id_anggota = a.id_anggota
        WHERE p.status_pinjam = 'BERJALAN'
        ORDER BY p.tgl_tenggat ASC;

    r_data c_pinjam_aktif%ROWTYPE;
    v_total_transaksi NUMBER := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('====================================================================');
    DBMS_OUTPUT.PUT_LINE('LAPORAN TRANSAKSI PEMINJAMAN BERJALAN & ESTIMASI DENDA (Rp5.000/hari)');
    DBMS_OUTPUT.PUT_LINE('====================================================================');

    OPEN c_pinjam_aktif;
    LOOP
        FETCH c_pinjam_aktif INTO r_data;
        EXIT WHEN c_pinjam_aktif%NOTFOUND;

        v_total_transaksi := v_total_transaksi + 1;
        DBMS_OUTPUT.PUT_LINE(
            v_total_transaksi || '. [' || r_data.no_pinjam || '] ' || r_data.nama_anggota ||
            ' | Pinjam: ' || TO_CHAR(r_data.tgl_pinjam, 'YYYY-MM-DD') ||
            ' | Tenggat: ' || TO_CHAR(r_data.tgl_tenggat, 'YYYY-MM-DD') ||
            ' | Telat: ' || r_data.hari_terlambat || ' hari' ||
            ' | Denda: Rp' || TO_CHAR(r_data.estimasi_denda, 'FM999,999,990')
        );
    END LOOP;
    CLOSE c_pinjam_aktif;

    IF v_total_transaksi = 0 THEN
        DBMS_OUTPUT.PUT_LINE('Tidak ada transaksi peminjaman yang sedang berjalan.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('--------------------------------------------------------------------');
        DBMS_OUTPUT.PUT_LINE('Total Transaksi Aktif: ' || v_total_transaksi);
    END IF;
END;
/

-- ============================================================================
-- 4. STORED PROCEDURE DENGAN EXCEPTION HANDLING (Cek Stok & Validasi Alat)
-- ============================================================================
CREATE OR REPLACE PROCEDURE prc_cek_ketersediaan_alat (
    p_kode_alat     IN ALAT.kode_alat%TYPE,
    p_jumlah_minta  IN NUMBER
) AS
    v_nama_alat ALAT.nama_alat%TYPE;
    v_tersedia  ALAT.jumlah_tersedia%TYPE;
    v_kondisi   ALAT.kondisi%TYPE;
    e_stok_kurang EXCEPTION;
BEGIN
    IF p_jumlah_minta <= 0 THEN
        RAISE_APPLICATION_ERROR(-20010, 'Jumlah permintaan harus lebih besar dari 0.');
    END IF;

    SELECT nama_alat, jumlah_tersedia, kondisi
    INTO v_nama_alat, v_tersedia, v_kondisi
    FROM ALAT
    WHERE kode_alat = p_kode_alat;

    IF v_tersedia < p_jumlah_minta THEN
        RAISE e_stok_kurang;
    END IF;

    DBMS_OUTPUT.PUT_LINE('[TERSEDIA] ' || p_kode_alat || ' - ' || v_nama_alat ||
                         ' | Stok tersedia: ' || v_tersedia || ' unit (Kondisi: ' || v_kondisi || ')');

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('[ERROR - NO_DATA_FOUND] Kode alat "' || p_kode_alat || '" tidak ditemukan di inventaris.');
    WHEN e_stok_kurang THEN
        DBMS_OUTPUT.PUT_LINE('[ERROR - STOK TIDAK CUKUP] Alat "' || v_nama_alat || '" hanya tersisa ' ||
                             v_tersedia || ' unit (diminta ' || p_jumlah_minta || ' unit).');
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[ERROR SISTEM] ' || SQLERRM);
END;
/

-- ============================================================================
-- 5. VERIFIKASI OBJEK TRIGGER & PROCEDURE TERBENTUK TANPA ERROR
-- ============================================================================
SELECT object_name, object_type, status
FROM user_objects
WHERE object_name IN (
    'TRG_DETAIL_PINJAM_STOK',
    'TRG_STATUS_PEMINJAMAN_SELESAI',
    'PRC_LAPORAN_PINJAM_BERJALAN',
    'PRC_CEK_KETERSEDIAAN_ALAT'
)
ORDER BY object_type, object_name;
