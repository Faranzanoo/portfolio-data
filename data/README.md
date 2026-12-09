# Data

**Dataset mentah tidak disertakan** (16 MB). Unduh `hotel_bookings.csv` dari salah satu sumber berikut dan simpan sebagai `data/hotel_bookings.csv`:

- Kaggle: https://www.kaggle.com/datasets/jessemostipak/hotel-booking-demand (cek tab *Data Card* untuk lisensi)
- Artikel asli: https://doi.org/10.1016/j.dib.2018.11.126 (CC BY 4.0)

Sitasi: Antonio, N., de Almeida, A., & Nunes, L. (2019). Hotel booking demand datasets. *Data in Brief*, 22, 41-49.

Struktur yang benar: sekitar 119 ribu baris dan 32 kolom; kolom `hotel` berisi *Resort Hotel* dan *City Hotel*. Dataset lain dari penulis yang sama (data pelanggan hotel 2020) berlisensi berbeda dan **tidak** dipakai di sini.

## Tabel agregat hasil analisis (disertakan)

| File | Isi |
|---|---|
| `agg_musiman_bulanan.csv` | indeks ADR dan keterisian relatif per bulan, per hotel |
| `agg_hari_dalam_minggu.csv` | selisih ADR (disesuaikan musim) per hari dalam seminggu |
| `agg_leadtime_batal.csv` | tingkat pembatalan menurut kelompok lead time |
| `agg_segmen.csv` | reservasi, pembatalan, dan ADR per segmen pasar |
| `agg_kamar_terjual_harian.csv` | kamar terjual per malam per hotel (jendela analisis) |
| `forecast_mingguan.csv` | data mingguan, prediksi, selang 80%, dan skenario musiman |
