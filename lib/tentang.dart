/// Informasi pembuat aplikasi.
class Anggota {
  final String nama;
  final String nim;
  final String peran;
  const Anggota(this.nama, this.nim, this.peran);
}

const String kKelompok = 'Kelompok 7';
const String kMataKuliah = 'Literasi Data & Kecerdasan Artifisial';
const String kTopik =
    'Agentic AI untuk Pemantauan Pengeluaran dan Penghematan Uang Saku dengan Persetujuan Manusia';

const List<Anggota> kTim = [
  Anggota('Muhamad Farhan Yusuf Almajid', '123130028', 'Developer utama dan pengelola server'),
  Anggota('Owen Carol Damero', '123130104', 'Penguji'),
  Anggota('Dimas Andriadi', '123130001', 'Penguji'),
  Anggota('Zaky Albana', '123130058', 'Penguji'),
  Anggota('Saufi Idris', '123130098', 'Penguji'),
];
