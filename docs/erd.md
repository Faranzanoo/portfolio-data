# ERD basis data aplikasi hotel

18 tabel, 13 relasi (foreign key). Diagram dibuat otomatis dari `information_schema` (Mermaid; tampil langsung di GitHub).

```mermaid
erDiagram
    kamar ||--o{ blokir_kamar : "kamar_id"
    reservasi ||--o{ deposit : "reservasi_id"
    reservasi ||--o{ folio : "reservasi_id"
    tipe_kamar ||--o{ foto : "tipe_id"
    tipe_kamar ||--o{ kamar : "tipe_id"
    reservasi ||--o{ pembayaran : "reservasi_id"
    kamar ||--o{ reservasi : "kamar_id"
    users ||--o{ reservasi : "user_id"
    users ||--o{ reset_password : "user_id"
    roles ||--o{ role_permission : "role"
    reservasi ||--o{ ulasan : "reservasi_id"
    tipe_kamar ||--o{ ulasan : "tipe_id"
    roles ||--o{ users : "role"
    audit_log {
        BIGINT id PK
        TIMESTAMP waktu
        INT user_id
        VARCHAR user_nama
        VARCHAR halaman
        VARCHAR aksi
        TEXT detail
        SMALLINT kode
        VARCHAR ip
    }
    blokir_kamar {
        INT id PK
        INT kamar_id FK
        DATE dari
        DATE sampai
        VARCHAR alasan
        VARCHAR dibuat_oleh
        TIMESTAMP dibuat
    }
    deposit {
        INT id PK
        INT reservasi_id UK FK
        INT jumlah
        INT dipotong
        ENUM status
        INT dikembalikan
        DATETIME diterima_at
        DATETIME dikembalikan_at
        VARCHAR oleh
    }
    folio {
        INT id PK
        INT reservasi_id FK
        ENUM jenis
        VARCHAR item
        SMALLINT qty
        INT harga
        TINYINT lunas
        TIMESTAMP dibuat
        VARCHAR oleh
        SMALLINT malam
        VARCHAR kategori
        VARCHAR foto
    }
    foto {
        INT id PK
        ENUM kategori
        INT tipe_id FK
        VARCHAR file
        VARCHAR keterangan
        INT urutan
        TIMESTAMP dibuat
    }
    jenis_denda {
        INT id PK
        VARCHAR nama
        ENUM kategori
        INT nominal
        TINYINT aktif
    }
    kamar {
        INT id PK
        VARCHAR nomor UK
        INT tipe_id FK
        TINYINT lantai
        ENUM status
        ENUM kebersihan
    }
    pembayaran {
        INT id PK
        INT reservasi_id FK
        VARCHAR metode
        VARCHAR kode UK
        INT jumlah
        ENUM status
        TIMESTAMP dibuat
        DATETIME dibayar
    }
    pengaturan {
        VARCHAR kunci PK
        VARCHAR nilai
    }
    promo {
        INT id PK
        VARCHAR kode UK
        ENUM jenis
        INT nilai
        TINYINT min_malam
        DATE berlaku_dari
        DATE berlaku_sampai
        INT kuota
        INT terpakai
        TINYINT aktif
    }
    reservasi {
        INT id PK
        INT user_id FK
        VARCHAR nama_tamu
        ENUM sumber
        INT kamar_id FK
        DATE checkin
        DATE checkout
        INT malam
        TINYINT jumlah_tamu
        VARCHAR permintaan
        VARCHAR no_identitas
        INT total
        ENUM status
        ENUM bayar
        DATETIME bayar_batas
        TIMESTAMP created_at
        DATETIME checkin_at
        DATETIME checkout_at
        VARCHAR kode_promo
        INT diskon
        TINYINT late_waived
    }
    reset_password {
        INT id PK
        INT user_id FK
        CHAR token_hash
        DATETIME kedaluwarsa
        TINYINT dipakai
    }
    roles {
        VARCHAR nama PK
        VARCHAR keterangan
        TINYINT bawaan
    }
    role_permission {
        VARCHAR role PK FK
        VARCHAR permission PK
    }
    tarif_musim {
        INT id PK
        VARCHAR nama
        DATE dari
        DATE sampai
        SMALLINT persen
    }
    tipe_kamar {
        INT id PK
        VARCHAR nama
        INT harga
        TINYINT kapasitas
        VARCHAR deskripsi
        VARCHAR fasilitas
        SMALLINT luas
        VARCHAR tempat_tidur
    }
    ulasan {
        INT id PK
        INT reservasi_id UK FK
        INT user_id
        INT tipe_id FK
        TINYINT rating
        VARCHAR komentar
        TIMESTAMP dibuat
    }
    users {
        INT id PK
        VARCHAR nama
        VARCHAR email UK
        VARCHAR password
        VARCHAR role FK
        TIMESTAMP created_at
    }
```

## Ringkasan tabel

| Tabel | Fungsi |
|---|---|
| `audit_log` | Jejak aktivitas POST |
| `blokir_kamar` | Kamar diblokir untuk perawatan |
| `deposit` | Deposit jaminan |
| `folio` | Tagihan tambahan: layanan, late check-out, denda |
| `foto` | Galeri foto |
| `jenis_denda` | Master jenis denda |
| `kamar` | Kamar fisik, lantai, kebersihan |
| `pembayaran` | Pembayaran (QRIS simulasi, tunai, deposit) |
| `pengaturan` | Pengaturan hotel (jam, tarif weekend, dll.) |
| `promo` | Kode promo |
| `reservasi` | Reservasi tamu (inti transaksi) |
| `reset_password` | Token reset password (simulasi) |
| `roles` | Daftar role |
| `role_permission` | Hak akses per role (RBAC) |
| `tarif_musim` | Kenaikan harga per musim/hari libur |
| `tipe_kamar` | Tipe kamar, harga dasar, fasilitas |
| `ulasan` | Ulasan dan rating |
| `users` | Akun pengguna dan peran |
