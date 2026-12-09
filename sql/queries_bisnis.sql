-- ============================================================================
-- Query bisnis untuk basis data aplikasi hotel (MySQL 8 / MariaDB 10.5+)
-- Skema: lihat docs/erd.md. Data demo aplikasi: tanggal digeser, nama tamu fiktif,
-- sampel 15% dari dataset Hotel Booking Demand (promo dan tagihan tambahan sintetis), jadi query ini menunjukkan TEKNIK analisis,
-- bukan temuan bisnis (temuan ada di notebook yang memakai dataset asli).
-- Setiap blok diawali "-- Qnn" agar mudah dijalankan satu per satu.
-- ============================================================================

-- Q01. Okupansi bulanan: kamar-malam terjual / kamar-malam tersedia (kalender via CTE rekursif)
WITH RECURSIVE kal AS (
  SELECT DATE('2026-01-01') AS d UNION ALL SELECT d + INTERVAL 1 DAY FROM kal WHERE d < '2026-12-31'
), kap AS (SELECT COUNT(*) AS kamar FROM kamar WHERE status = 'aktif')
SELECT DATE_FORMAT(kal.d, '%Y-%m')                                        AS bulan,
       COUNT(r.id)                                                        AS kamar_malam_terjual,
       kap.kamar * COUNT(DISTINCT kal.d)                                  AS kamar_malam_tersedia,
       ROUND(COUNT(r.id) / (kap.kamar * COUNT(DISTINCT kal.d)) * 100, 1)  AS okupansi_pct
FROM kal CROSS JOIN kap
LEFT JOIN reservasi r ON kal.d >= r.checkin AND kal.d < r.checkout AND r.status IN ('checkin', 'checkout')
GROUP BY bulan, kap.kamar
ORDER BY bulan;

-- Q02. ADR dan RevPAR per tipe kamar (pendapatan kamar lunas, tidak termasuk layanan)
SELECT t.nama AS tipe,
       SUM(r.malam)                                              AS malam_terjual,
       ROUND(SUM(r.total) / SUM(r.malam))                        AS adr,
       ROUND(SUM(r.total) / (COUNT(DISTINCT k.id) * 365))        AS revpar_tahunan
FROM reservasi r
JOIN kamar k ON k.id = r.kamar_id
JOIN tipe_kamar t ON t.id = k.tipe_id
WHERE r.status IN ('checkin', 'checkout') AND r.bayar = 'lunas' AND YEAR(r.checkin) = 2026
GROUP BY t.id, t.nama
ORDER BY adr DESC;

-- Q03. Tingkat pembatalan per sumber dan per bulan, dengan porsi terhadap total bulan (fungsi jendela)
SELECT DATE_FORMAT(checkin, '%Y-%m') AS bulan, sumber,
       COUNT(*)                                              AS reservasi,
       SUM(status = 'batal')                                 AS batal,
       ROUND(AVG(status = 'batal') * 100, 1)                 AS batal_pct,
       ROUND(COUNT(*) * 100 / SUM(COUNT(*)) OVER (PARTITION BY DATE_FORMAT(checkin, '%Y-%m')), 1) AS porsi_bulan_pct
FROM reservasi
GROUP BY bulan, sumber
ORDER BY bulan, sumber;

-- Q04. Lead time (hari antara pemesanan dan kedatangan) vs pembatalan
SELECT CASE WHEN lead < 8 THEN '1) 0-7' WHEN lead < 31 THEN '2) 8-30' WHEN lead < 91 THEN '3) 31-90' ELSE '4) >90' END AS lead_time,
       COUNT(*) AS reservasi, ROUND(AVG(status = 'batal') * 100, 1) AS batal_pct
FROM (SELECT status, GREATEST(DATEDIFF(checkin, DATE(created_at)), 0) AS lead FROM reservasi) x
GROUP BY lead_time
ORDER BY lead_time;

-- Q05. Pertumbuhan pendapatan bulan-ke-bulan (LAG)
WITH bln AS (
  SELECT DATE_FORMAT(checkin, '%Y-%m') AS bulan, SUM(total) AS pendapatan
  FROM reservasi WHERE status IN ('checkin', 'checkout') AND bayar = 'lunas' GROUP BY bulan
)
SELECT bulan, pendapatan,
       LAG(pendapatan) OVER (ORDER BY bulan) AS bulan_lalu,
       ROUND((pendapatan / LAG(pendapatan) OVER (ORDER BY bulan) - 1) * 100, 1) AS pertumbuhan_pct
FROM bln ORDER BY bulan;

-- Q06. Peringkat tipe kamar per bulan berdasarkan pendapatan (RANK dalam partisi)
SELECT bulan, tipe, pendapatan, RANK() OVER (PARTITION BY bulan ORDER BY pendapatan DESC) AS peringkat
FROM (SELECT DATE_FORMAT(r.checkin, '%Y-%m') AS bulan, t.nama AS tipe, SUM(r.total) AS pendapatan
      FROM reservasi r JOIN kamar k ON k.id = r.kamar_id JOIN tipe_kamar t ON t.id = k.tipe_id
      WHERE r.status IN ('checkin', 'checkout') GROUP BY bulan, t.nama) x
ORDER BY bulan, peringkat;

-- Q07. Efektivitas kode promo: rata-rata nilai, lama menginap, dan pembatalan (dengan vs tanpa promo)
SELECT COALESCE(kode_promo, '(tanpa promo)') AS promo, COUNT(*) AS reservasi,
       ROUND(AVG(total)) AS rata_total, ROUND(AVG(malam), 2) AS rata_malam, ROUND(AVG(diskon)) AS rata_diskon,
       ROUND(AVG(status = 'batal') * 100, 1) AS batal_pct
FROM reservasi GROUP BY promo ORDER BY reservasi DESC;

-- Q08. Pendapatan tambahan: layanan, late check-out, dan denda per jenis/kategori
SELECT jenis, COALESCE(kategori, '-') AS kategori, COUNT(*) AS jumlah, SUM(qty * harga) AS nilai,
       SUM(CASE WHEN lunas = 1 THEN qty * harga ELSE 0 END) AS sudah_dibayar
FROM folio GROUP BY jenis, kategori ORDER BY nilai DESC;

-- Q09. Pola hari dalam seminggu: kamar-malam dan ADR per hari (kalender dengan CTE rekursif)
WITH RECURSIVE kal AS (
  SELECT DATE('2026-01-01') AS d UNION ALL SELECT d + INTERVAL 1 DAY FROM kal WHERE d < '2026-12-31'
)
SELECT ELT(WEEKDAY(kal.d) + 1, 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu') AS hari,
       COUNT(r.id) AS kamar_malam, ROUND(AVG(r.total / r.malam)) AS adr_rata2
FROM kal JOIN reservasi r ON kal.d >= r.checkin AND kal.d < r.checkout AND r.status IN ('checkin', 'checkout') AND r.bayar = 'lunas'
GROUP BY WEEKDAY(kal.d), hari ORDER BY WEEKDAY(kal.d);

-- Q10. Utilisasi per kamar dan kandidat perawatan (kamar dengan terjual terendah dan terbanyak)
SELECT k.nomor, t.nama AS tipe, k.lantai, COALESCE(SUM(r.malam), 0) AS malam_terjual,
       NTILE(4) OVER (ORDER BY COALESCE(SUM(r.malam), 0)) AS kuartil_utilisasi
FROM kamar k JOIN tipe_kamar t ON t.id = k.tipe_id
LEFT JOIN reservasi r ON r.kamar_id = k.id AND r.status IN ('checkin', 'checkout')
GROUP BY k.id, k.nomor, t.nama, k.lantai
ORDER BY malam_terjual DESC;

-- Q11. Rating ulasan per tipe kamar dan sebarannya
SELECT t.nama AS tipe, COUNT(*) AS ulasan, ROUND(AVG(u.rating), 2) AS rata_rating,
       SUM(u.rating = 5) AS bintang5, SUM(u.rating <= 3) AS bintang3_ke_bawah
FROM ulasan u JOIN tipe_kamar t ON t.id = u.tipe_id GROUP BY t.id, t.nama ORDER BY rata_rating DESC;

-- Q12. Uji integritas: tidak boleh ada dua reservasi aktif yang tumpang tindih pada kamar yang sama (harus 0 baris)
SELECT a.id AS reservasi_a, b.id AS reservasi_b, a.kamar_id, a.checkin, a.checkout, b.checkin AS checkin_b, b.checkout AS checkout_b
FROM reservasi a JOIN reservasi b ON a.kamar_id = b.kamar_id AND a.id < b.id
WHERE a.status IN ('dipesan', 'checkin') AND b.status IN ('dipesan', 'checkin') AND a.checkin < b.checkout AND b.checkin < a.checkout;
