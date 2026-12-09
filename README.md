# Hotel Analytics: dari data pemesanan ke keputusan bisnis

Proyek di domain perhotelan dengan dua bagian: **analisis data** yang menjawab pertanyaan bisnis (risiko pembatalan, pola musim dan hari, peramalan permintaan) dan **aplikasi web** pemesanan hotel (PHP + MySQL, [repositori terpisah](https://github.com/Faranzanoo/hotel)). Dataset publik yang sama dipakai di keduanya: analisis memakai data aslinya, sedangkan aplikasi memakai sampel hasil ETL sebagai data demo. Bagian analisis memakai dataset publik **Hotel Booking Demand** (dua hotel di Portugal, 114.701 reservasi setelah pembersihan, kedatangan Juli 2015 sampai Agustus 2017).

Dibuat oleh **Titan Faranzano**.

> **Seluruh temuan berasal dari dataset asli**, bukan dari data aplikasi (tanggal digeser, nama tamu fiktif, sebagian transaksi sintetis).

**Dashboard interaktif:** `dashboard/index.html` [Dashboard interaktif](https://faranzanoo.github.io/portfolio-data/dashboard/). **ERD:** `docs/erd.md`.

## Temuan utama

| Pertanyaan | Temuan | Rekomendasi |
|---|---|---|
| Seberapa besar pembatalan? | **36,6%** reservasi batal (City Hotel 41,2%, Resort 28,0%); nilai kamar yang batal = 42,7% (City) dan 33,5% (Resort) dari total | Perlakukan pembatalan sebagai risiko pendapatan utama |
| Apa yang memprediksinya? | Lead time panjang (di City: 12,1% batal pada 0-7 hari vs 71,1% di atas 365 hari), segmen *Groups* (59,8%), agen, dan negara | Beri deposit/konfirmasi ulang bertingkat menurut risiko |
| Seberapa baik modelnya? | ROC-AUC **0,859**, PR-AUC 0,812 (pembanding tanpa model: 0,554 / 0,416); 20% reservasi berisiko tertinggi menangkap **44,1%** pembatalan | Pakai skor untuk menetapkan tingkat kebijakan, bukan satu ambang |
| Bagaimana pola musim? | Resort sangat musiman: indeks ADR **2,07** (Agu) vs **0,57** (Nov); keterisian relatif 97-99% pada musim ramai vs 45% pada Januari. City lebih datar | Besaran kenaikan musim harus dikalibrasi per hotel dengan data historis |
| Apakah akhir pekan lebih mahal? | **Hampir tidak**: ADR Jumat 4,6% dan Sabtu 4,2% di atas Senin-Kamis (Resort); Minggu malam justru paling sepi (76% keterisian relatif) | Jangan mengandalkan kenaikan weekend besar tanpa uji harga |
| Bisakah permintaan diramal? | Untuk horizon 4 minggu, **tidak ada model yang mengalahkan pembanding naif** (Resort: naif MAE 81,6; City: 129,6); data hanya sekitar 2 siklus tahunan | Mulai dari model sederhana, kumpulkan data 3-5 tahun |

## Visual

![Pola musiman](reports/figures/fig02_musiman.png)
![Pembatalan menurut lead time](reports/figures/fig05_leadtime.png)
![Kurva ROC, PR, dan kalibrasi](reports/figures/fig07_model_roc_pr_kalibrasi.png)
![Peramalan mingguan](reports/figures/fig14_prediksi.png)

## Isi repositori

```
notebooks/
  01_eda_musiman.ipynb            EDA, kualitas data, musim, hari, lead time, segmen, dasar tarif
  02_prediksi_pembatalan.ipynb    model, ablasi, kalibrasi, nilai kebijakan deposit
  03_forecasting_permintaan.ipynb backtest rolling-origin dan peramalan
src/data.py                       pemuatan dan pembersihan data (dipakai semua notebook)
sql/queries_bisnis.sql            12 query bisnis (CTE rekursif, fungsi jendela) pada skema aplikasi
docs/erd.md                       ERD aplikasi (18 tabel, 13 relasi) dalam Mermaid
dashboard/index.html              dashboard statis interaktif (Chart.js lokal, tanpa server)
data/                             tabel agregat hasil analisis (dataset mentah TIDAK disertakan)
reports/                          gambar dan ringkasan metrik (JSON)
```

## Cara menjalankan

1. `pip install -r requirements.txt`
2. Unduh `hotel_bookings.csv` (lihat `data/README.md`) dan taruh di `data/hotel_bookings.csv`.
3. Jalankan notebook berurutan (`jupyter lab`). Notebook 02 memerlukan beberapa menit pada satu CPU.
4. Untuk SQL: impor skema aplikasi lalu jalankan blok pada `sql/queries_bisnis.sql` (MySQL 8 atau MariaDB 10.5+).

## Keputusan metodologis dan hal yang saya temukan

- **Artefak data yang ditangani, bukan diabaikan.** City Hotel pada Juli-Agustus 2015 hanya mencatat sekitar seperenam volume tahun berikutnya, dengan median lead time 257 hari dan 67% batal: ciri data terpotong. Periode itu dibuang, dan buktinya ada di notebook 01.
- **Tanpa kebocoran data.** `reservation_status` dan fitur yang baru muncul setelah pemesanan dikeluarkan. Fitur-fitur itu menaikkan ROC-AUC ke 0,891 dan ditampilkan hanya sebagai pembanding.
- **Pembagian berdasarkan waktu**, bukan acak: latih sebelum 2017, uji Januari-Agustus 2017.
- **Ketergantungan model diperiksa.** Tanpa fitur negara, ROC-AUC turun ke 0,816; negara adalah proksi kebangsaan sehingga perlu pertimbangan etika sebelum dipakai.
- **Ambang F1 tidak dipakai untuk keputusan:** ia menandai sebagian besar reservasi (sekitar 77%) karena tingkat batal tinggi. Keputusan dinilai lewat analisis nilai kebijakan dengan asumsi yang dinyatakan terbuka (hasilnya 7,4%–44,8% dari nilai kamar yang batal, bergantung asumsi).
- **Anomali deposit.** Reservasi *Non Refund* tercatat batal 99,3%, kemungkinan besar artefak pencatatan. Data ini **tidak** membuktikan bahwa deposit mengurangi pembatalan; rekomendasi deposit perlu diuji A/B. Tanpa fitur `deposit_type`, ROC-AUC 0,853.
- **Hasil negatif dilaporkan.** Pada forecasting, model musiman tidak mengalahkan pembanding naif; itu kesimpulan yang sah dengan data sependek ini.

## Batasan

- Dua hotel di Portugal, sekitar 2 tahun: besaran dan perilaku tidak otomatis berlaku di hotel lain (misalnya di Indonesia); yang berpindah adalah **metodenya**.
- Dataset tidak memuat jumlah kamar, sehingga okupansi mutlak tidak dapat dihitung; dipakai indeks keterisian relatif.
- Temuan bersifat korelasional. Nilai kebijakan deposit bergantung asumsi dan perlu uji A/B.
- Volume City Hotel pada November 2015-Februari 2016 masih rendah dibanding tahun berikutnya; bisa pertumbuhan, bisa sisa kekurangan cakupan.

## Hubungan dengan aplikasi web

Aplikasi demo hotel (repositori terpisah) memakai kenaikan harga weekend 20% untuk Jumat-Minggu sebagai **kebijakan demo**, bukan hasil analisis ini. Temuan di atas menunjukkan bahwa pada dataset ini selisih ADR akhir pekan jauh lebih kecil, sehingga angka di aplikasi sebaiknya dibaca sebagai asumsi yang bisa diubah dari menu Pengaturan.

## Sumber data dan lisensi

Antonio, N., de Almeida, A., & Nunes, L. (2019). *Hotel booking demand datasets.* Data in Brief, 22, 41-49. https://doi.org/10.1016/j.dib.2018.11.126 (lisensi **CC BY 4.0**). Data dimodifikasi sebagaimana dijelaskan di atas. Chart.js (MIT) disertakan di `dashboard/`.

© 2026 Titan Faranzano. Kode dan notebook dalam repositori ini dilisensikan di bawah [MIT License](LICENSE). Dataset Hotel Booking Demand © Antonio, de Almeida & Nunes (2019), CC BY 4.0, dan tidak disertakan di repositori ini. Chart.js © kontributor Chart.js (MIT).
