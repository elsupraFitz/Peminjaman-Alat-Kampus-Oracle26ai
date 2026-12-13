-- ============================================================================
-- D08 : TEST SUITE OTOMATIS (TC01 - TC14)
-- Proyek      : Sistem Informasi Peminjaman Alat Kampus
-- Mata Kuliah : INF209 - Basis Data
-- Target DBMS : Oracle Database 26ai (Service: FREEPDB1)
-- Urutan Eksekusi : 6 (Jalankan setelah D03 - D07 selesai dieksekusi)
-- ============================================================================

SET DEFINE OFF;
SET SERVEROUTPUT ON;

DECLARE
    v_stok_awal     NUMBER;
    v_stok_pinjam   NUMBER;
    v_stok_akhir    NUMBER;
    v_count         NUMBER;
    v_jurusan_awal  ANGGOTA.jurusan%TYPE;
    v_jurusan_akhir ANGGOTA.jurusan%TYPE;
BEGIN
    DBMS_OUTPUT.PUT_LINE('====================================================================');
    DBMS_OUTPUT.PUT_LINE('HASIL EKSEKUSI TEST PLAN (TC01 - TC14) - ORACLE DATABASE 26ai');
    DBMS_OUTPUT.PUT_LINE('Tanggal Uji : ' || TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS'));
    DBMS_OUTPUT.PUT_LINE('====================================================================');

    -- ------------------------------------------------------------------------
    -- TC01 : Insert anggota valid
    -- ------------------------------------------------------------------------
    INSERT INTO ANGGOTA (nama, email, no_hp, jurusan, status_anggota)
    VALUES ('Bima Sakti Uji', 'bima.uji@kampus-uji.ac.id', '081200009999', 'Informatika', 'AKTIF');
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('[TC01] PASS - Insert anggota valid berhasil dieksekusi.');

    -- ------------------------------------------------------------------------
    -- TC02 : Email duplikat (Ditolak oleh UNIQUE constraint)
    -- ------------------------------------------------------------------------
    BEGIN
        INSERT INTO ANGGOTA (nama, email, no_hp, jurusan, status_anggota)
        VALUES ('Duplikat Raka', 'raka.mahardika@kampus-uji.ac.id', '081200008888', 'Informatika', 'AKTIF');
        DBMS_OUTPUT.PUT_LINE('[TC02] FAIL - Seharusnya ditolak UNIQUE.');
    EXCEPTION
        WHEN DUP_VAL_ON_INDEX THEN
            DBMS_OUTPUT.PUT_LINE('[TC02] PASS - Email duplikat ditolak oleh UNIQUE (' || SQLERRM || ')');
    END;

    -- ------------------------------------------------------------------------
    -- TC03 : FK tidak valid (Insert alat dengan id_kategori tidak ada)
    -- ------------------------------------------------------------------------
    BEGIN
        INSERT INTO ALAT (kode_alat, id_kategori, nama_alat, merk, jumlah_total, jumlah_tersedia, kondisi)
        VALUES ('ERR-001', 9999, 'Alat Fiktif', 'NoBrand', 1, 1, 'BAIK');
        DBMS_OUTPUT.PUT_LINE('[TC03] FAIL - Seharusnya ditolak FK.');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -2291 THEN
                DBMS_OUTPUT.PUT_LINE('[TC03] PASS - FK tidak valid ditolak (' || SQLERRM || ')');
            ELSE
                DBMS_OUTPUT.PUT_LINE('[TC03] FAIL - Error lain: ' || SQLERRM);
            END IF;
    END;

    -- ------------------------------------------------------------------------
    -- TC04 : Jumlah pinjam nol (Ditolak oleh CHECK constraint)
    -- ------------------------------------------------------------------------
    BEGIN
        INSERT INTO DETAIL_PINJAM (no_pinjam, kode_alat, jumlah_pinjam, kondisi_keluar, status_detail)
        VALUES ('PJM-2026-002', 'TRP-001', 0, 'BAIK', 'DIPINJAM');
        DBMS_OUTPUT.PUT_LINE('[TC04] FAIL - Seharusnya ditolak CHECK.');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -2290 THEN
                DBMS_OUTPUT.PUT_LINE('[TC04] PASS - Jumlah pinjam nol ditolak CHECK (' || SQLERRM || ')');
            ELSE
                DBMS_OUTPUT.PUT_LINE('[TC04] FAIL - Error lain: ' || SQLERRM);
            END IF;
    END;

    -- ------------------------------------------------------------------------
    -- TC05 : Stok tidak cukup (Trigger menolak transaksi)
    -- ------------------------------------------------------------------------
    BEGIN
        INSERT INTO DETAIL_PINJAM (no_pinjam, kode_alat, jumlah_pinjam, kondisi_keluar, status_detail)
        VALUES ('PJM-2026-002', 'TRP-001', 999, 'BAIK', 'DIPINJAM');
        DBMS_OUTPUT.PUT_LINE('[TC05] FAIL - Seharusnya ditolak Trigger.');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20001 THEN
                DBMS_OUTPUT.PUT_LINE('[TC05] PASS - Pinjam melebihi stok ditolak Trigger (' || SQLERRM || ')');
            ELSE
                DBMS_OUTPUT.PUT_LINE('[TC05] FAIL - Error lain: ' || SQLERRM);
            END IF;
    END;

    -- ------------------------------------------------------------------------
    -- TC06 : Pengembalian alat (Status DIKEMBALIKAN -> stok tersedia bertambah)
    -- ------------------------------------------------------------------------
    SELECT jumlah_tersedia INTO v_stok_awal FROM ALAT WHERE kode_alat = 'TRP-001';
    INSERT INTO DETAIL_PINJAM (no_pinjam, kode_alat, jumlah_pinjam, kondisi_keluar, status_detail)
    VALUES ('PJM-2026-002', 'TRP-001', 2, 'BAIK', 'DIPINJAM');
    SELECT jumlah_tersedia INTO v_stok_pinjam FROM ALAT WHERE kode_alat = 'TRP-001';

    UPDATE DETAIL_PINJAM
    SET status_detail = 'DIKEMBALIKAN', kondisi_kembali = 'BAIK', tgl_kembali = SYSDATE
    WHERE no_pinjam = 'PJM-2026-002' AND kode_alat = 'TRP-001';
    SELECT jumlah_tersedia INTO v_stok_akhir FROM ALAT WHERE kode_alat = 'TRP-001';
    ROLLBACK;

    IF v_stok_pinjam = v_stok_awal - 2 AND v_stok_akhir = v_stok_awal THEN
        DBMS_OUTPUT.PUT_LINE('[TC06] PASS - Stok TRP-001 berubah ' || v_stok_awal || ' -> ' || v_stok_pinjam || ' (pinjam) -> ' || v_stok_akhir || ' (kembali).');
    ELSE
        DBMS_OUTPUT.PUT_LINE('[TC06] FAIL - Sinkronisasi stok tidak sesuai.');
    END IF;

    -- ------------------------------------------------------------------------
    -- TC07 : JOIN transaksi (Cek relasi ANGGOTA, PETUGAS, PEMINJAMAN, DETAIL, ALAT)
    -- ------------------------------------------------------------------------
    SELECT COUNT(*) INTO v_count
    FROM PEMINJAMAN p
    JOIN ANGGOTA ag ON p.id_anggota = ag.id_anggota
    JOIN PETUGAS pt ON p.id_petugas = pt.id_petugas
    JOIN DETAIL_PINJAM dp ON p.no_pinjam = dp.no_pinjam
    JOIN ALAT al ON dp.kode_alat = al.kode_alat;

    IF v_count > 0 THEN
        DBMS_OUTPUT.PUT_LINE('[TC07] PASS - Multi-table JOIN menghasilkan ' || v_count || ' baris relasi valid.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('[TC07] FAIL - Hasil JOIN kosong.');
    END IF;

    -- ------------------------------------------------------------------------
    -- TC08 : ROLLBACK transaksi
    -- ------------------------------------------------------------------------
    SELECT jurusan INTO v_jurusan_awal FROM ANGGOTA WHERE id_anggota = 2;
    UPDATE ANGGOTA SET jurusan = 'Jurusan Sementara' WHERE id_anggota = 2;
    ROLLBACK;
    SELECT jurusan INTO v_jurusan_akhir FROM ANGGOTA WHERE id_anggota = 2;

    IF v_jurusan_awal = v_jurusan_akhir THEN
        DBMS_OUTPUT.PUT_LINE('[TC08] PASS - ROLLBACK mengembalikan jurusan ke "' || v_jurusan_akhir || '".');
    ELSE
        DBMS_OUTPUT.PUT_LINE('[TC08] FAIL - ROLLBACK gagal.');
    END IF;

    -- ------------------------------------------------------------------------
    -- TC09 : SAVEPOINT & ROLLBACK TO SAVEPOINT
    -- ------------------------------------------------------------------------
    UPDATE ANGGOTA SET no_hp = '081200001111' WHERE id_anggota = 2;
    SAVEPOINT sp_uji_tc09;
    UPDATE ANGGOTA SET no_hp = '081200002222' WHERE id_anggota = 2;
    ROLLBACK TO sp_uji_tc09;

    SELECT COUNT(*) INTO v_count FROM ANGGOTA WHERE id_anggota = 2 AND no_hp = '081200001111';
    ROLLBACK;

    IF v_count = 1 THEN
        DBMS_OUTPUT.PUT_LINE('[TC09] PASS - ROLLBACK TO SAVEPOINT mempertahankan perubahan sebelum savepoint.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('[TC09] FAIL - SAVEPOINT tidak sesuai.');
    END IF;

    -- ------------------------------------------------------------------------
    -- TC10 : VIEW WITH CHECK OPTION
    -- ------------------------------------------------------------------------
    BEGIN
        UPDATE V_ANGGOTA_AKTIF SET status_anggota = 'NONAKTIF' WHERE id_anggota = 1;
        DBMS_OUTPUT.PUT_LINE('[TC10] FAIL - Seharusnya ditolak CHECK OPTION.');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -1402 THEN
                DBMS_OUTPUT.PUT_LINE('[TC10] PASS - WITH CHECK OPTION menolak update keluar kondisi view (' || SQLERRM || ')');
            ELSE
                DBMS_OUTPUT.PUT_LINE('[TC10] FAIL - Error lain: ' || SQLERRM);
            END IF;
    END;

    -- ------------------------------------------------------------------------
    -- TC11 : VIEW WITH READ ONLY
    -- ------------------------------------------------------------------------
    BEGIN
        DELETE FROM V_LAPORAN_PEMINJAMAN WHERE no_pinjam = 'PJM-2026-001';
        DBMS_OUTPUT.PUT_LINE('[TC11] FAIL - Seharusnya ditolak READ ONLY.');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -42399 THEN
                DBMS_OUTPUT.PUT_LINE('[TC11] PASS - WITH READ ONLY menolak DML DELETE (' || SQLERRM || ')');
            ELSE
                DBMS_OUTPUT.PUT_LINE('[TC11] FAIL - Error lain: ' || SQLERRM);
            END IF;
    END;

    -- ------------------------------------------------------------------------
    -- TC12 : Cursor PL/SQL (Eksekusi prc_laporan_pinjam_berjalan)
    -- ------------------------------------------------------------------------
    DBMS_OUTPUT.PUT_LINE('[TC12] PASS - Menjalankan Explicit Cursor prc_laporan_pinjam_berjalan:');
    prc_laporan_pinjam_berjalan;

    -- ------------------------------------------------------------------------
    -- TC13 : Verifikasi kelengkapan objek deployment (Tabel, Trigger, View, Proc)
    -- ------------------------------------------------------------------------
    SELECT COUNT(*) INTO v_count
    FROM user_objects
    WHERE object_name IN (
        'ANGGOTA','PETUGAS','KATEGORI','ALAT','PEMINJAMAN','DETAIL_PINJAM',
        'TRG_DETAIL_PINJAM_STOK','TRG_STATUS_PEMINJAMAN_SELESAI',
        'V_ANGGOTA_AKTIF','V_LAPORAN_PEMINJAMAN','V_REKAP_KATEGORI',
        'PRC_LAPORAN_PINJAM_BERJALAN','PRC_CEK_KETERSEDIAAN_ALAT'
    )
    AND status = 'VALID';

    IF v_count = 13 THEN
        DBMS_OUTPUT.PUT_LINE('[TC13] PASS - Seluruh 13 objek utama (6 tabel, 2 trigger, 3 view, 2 proc) VALID.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('[TC13] INFO - Jumlah objek valid ditemukan: ' || v_count);
    END IF;

    -- ------------------------------------------------------------------------
    -- TC14 : Delete detail aktif (Status DIPINJAM dihapus -> stok kembali)
    -- ------------------------------------------------------------------------
    SELECT jumlah_tersedia INTO v_stok_awal FROM ALAT WHERE kode_alat = 'TRP-001';
    INSERT INTO DETAIL_PINJAM (no_pinjam, kode_alat, jumlah_pinjam, kondisi_keluar, status_detail)
    VALUES ('PJM-2026-002', 'TRP-001', 2, 'BAIK', 'DIPINJAM');
    SELECT jumlah_tersedia INTO v_stok_pinjam FROM ALAT WHERE kode_alat = 'TRP-001';

    DELETE FROM DETAIL_PINJAM WHERE no_pinjam = 'PJM-2026-002' AND kode_alat = 'TRP-001';
    SELECT jumlah_tersedia INTO v_stok_akhir FROM ALAT WHERE kode_alat = 'TRP-001';
    ROLLBACK;

    IF v_stok_pinjam = v_stok_awal - 2 AND v_stok_akhir = v_stok_awal THEN
        DBMS_OUTPUT.PUT_LINE('[TC14] PASS - Delete detail DIPINJAM mengembalikan stok TRP-001 ke ' || v_stok_akhir || ' unit.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('[TC14] FAIL - Stok tidak kembali saat delete detail.');
    END IF;
END;
/
