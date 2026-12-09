"""Pemuatan dan pembersihan dataset Hotel Booking Demand.

Sumber: Antonio, N., de Almeida, A., & Nunes, L. (2019). Hotel booking demand datasets.
Data in Brief, 22, 41-49. https://doi.org/10.1016/j.dib.2018.11.126  (lisensi CC BY 4.0)
"""
from pathlib import Path
import numpy as np
import pandas as pd

BULAN = {m: i + 1 for i, m in enumerate(
    "January February March April May June July August September October November December".split())}
HARI = ["Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Minggu"]


def cari_csv(path=None):
    """Cari hotel_bookings.csv (atau .zip berisi satu CSV) di beberapa lokasi umum."""
    kandidat = [path, "data/hotel_bookings.csv", "../data/hotel_bookings.csv", "hotel_bookings.csv",
                "data/hotel_bookings_csv.zip"]
    for k in kandidat:
        if k and Path(k).exists():
            return str(k)
    raise FileNotFoundError("hotel_bookings.csv tidak ditemukan. Unduh dari Kaggle (lihat data/README.md).")


def load_raw(path=None):
    return pd.read_csv(cari_csv(path))


def load_clean(path=None, buang_artefak=True):
    """Kembalikan (df_bersih, laporan_kualitas). Aturan pembersihan didokumentasikan di notebook 01.

    buang_artefak=True membuang City Hotel yang tiba sebelum 2015-09-01: cakupan data bulan-bulan itu
    tidak lengkap (lihat bagian 2 notebook 01), sehingga memengaruhi analisis musiman dan model."""
    d = load_raw(path)
    n0 = len(d)
    lap = {"baris_awal": n0}
    d["arrival_date"] = pd.to_datetime(dict(year=d.arrival_date_year,
                                            month=d.arrival_date_month.map(BULAN),
                                            day=d.arrival_date_day_of_month))
    d["nights"] = d.stays_in_weekend_nights + d.stays_in_week_nights
    d["guests"] = d.adults + d.children.fillna(0) + d.babies
    lap["nights_nol"] = int((d.nights == 0).sum())
    lap["tamu_nol"] = int((d.guests == 0).sum())
    lap["adr_nol_atau_negatif"] = int((d.adr <= 0).sum())
    lap["adr_outlier_gt_1000"] = int((d.adr > 1000).sum())
    lap["children_kosong"] = int(d.children.isna().sum())
    lap["country_kosong"] = int(d.country.isna().sum())
    lap["agent_kosong"] = int(d.agent.isna().sum())
    lap["company_kosong"] = int(d.company.isna().sum())
    artefak = (d.hotel == "City Hotel") & (d.arrival_date < "2015-09-01")
    lap["city_sebelum_sep_2015_tidak_lengkap"] = int(artefak.sum())
    d["children"] = d.children.fillna(0).astype(int)
    d["country"] = d.country.fillna("Unknown")
    d["agent"] = d.agent.fillna(0).astype(int).astype(str).replace("0", "none")
    d["company"] = d.company.fillna(0).astype(int).astype(str).replace("0", "none")
    # baris yang tidak masuk akal sebagai reservasi: 0 malam atau 0 tamu
    d = d[(d.nights > 0) & (d.guests > 0) & ~(artefak if buang_artefak else False)].copy()
    d["adr_valid"] = (d.adr > 0) & (d.adr <= 1000)          # dipakai untuk analisis harga/pendapatan
    d["booking_date"] = d.arrival_date - pd.to_timedelta(d.lead_time, unit="D")
    d["departure_date"] = d.arrival_date + pd.to_timedelta(d.nights, unit="D")
    d["revenue"] = np.where(d.adr_valid, d.adr * d.nights, np.nan)   # nilai kamar reservasi (EUR)
    d["arrival_month"] = d.arrival_date.dt.to_period("M")
    d["arrival_dow"] = d.arrival_date.dt.dayofweek
    lap["baris_dibuang"] = n0 - len(d)
    lap["baris_akhir"] = len(d)
    return d.reset_index(drop=True), lap


def malam_menginap(d):
    """Perluas tiap reservasi menjadi baris per malam (hanya yang tidak batal)."""
    x = d[(d.is_canceled == 0) & d.adr_valid][["hotel", "arrival_date", "nights", "adr"]].copy()
    x = x.loc[x.index.repeat(x.nights)]
    x["offset"] = x.groupby(level=0).cumcount()
    x["malam"] = x.arrival_date + pd.to_timedelta(x.offset, unit="D")
    return x[["hotel", "malam", "adr"]].reset_index(drop=True)
