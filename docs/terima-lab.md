# Terima Lab

Terima Lab mencatat kode sampel yang diterima di laboratorium. Pengguna dapat menyimpan penerimaan secara offline, lalu mengunggahnya ketika jaringan tersedia. Form SmartLab dilengkapi oleh pengguna SmartLab di web.

## Alur

1. Buka `Terima Lab` dari halaman Sampel Pupuk.
2. Pindai QR label satu per satu atau ketik kode sampel. Kode yang tidak dikenal tetap dapat ditambahkan dan diperiksa server saat unggah.
3. Tinjau daftar, hapus kode yang salah dan pilih `Simpan penerimaan`.
4. Pilih unggah sekarang atau nanti. Setiap penerimaan memiliki `clientUuid` dan waktu terima yang tetap saat dicoba ulang.
5. SampleTrack mencatat penerimaan sampel sistem dan membuat Draft SmartLab. Sampel dengan surat berbeda dipisahkan menjadi draft berbeda; kode tanpa surat yang diketahui masuk kelompok tersendiri.
6. Pengguna SmartLab membuka draft yang sudah dibuat, melengkapi data dan menyimpannya. Worker SampleTrack tetap menyinkronkan estimasi dan sertifikat.

Tidak ada input nomor surat, jenis pupuk, parameter, foto atau data pengirim pada penerimaan baru di mobile. Master data SmartLab tidak diperlukan untuk membuka layar ini.

## Validasi dan status

Sampel sistem harus sudah dikirim ke lab dan belum diterima. Kode yang sama tidak dapat ditambahkan dua kali atau dipakai pada penerimaan lokal lain. Kode yang diketik dan dikenal sebagai sampel sistem mengikuti validasi yang sama dengan kode hasil pindai. Kode yang tidak memiliki record SampleTrack tidak mengubah tracking SampleTrack.

| Status | Arti |
| --- | --- |
| `not_uploaded` | Tersimpan di perangkat dan menunggu unggah |
| `uploaded` | Penerimaan dikirim dan Draft SmartLab dibuat; form web belum tentu selesai |
| `error` retryable | Unggah dapat dicoba lagi dengan UUID, waktu dan kode yang sama |
| `error` tidak retryable | Periksa pesan; jika penerimaan sudah tercatat di server, hubungi administrator sebelum mengubahnya |

Nomor lab dan KUPA dapat kosong sampai pengguna SmartLab menyelesaikan draft. Satu penerimaan mobile dapat menghasilkan beberapa draft SmartLab.

Penerimaan lama yang sudah tersimpan dengan form dan foto tetap disimpan di perangkat dan menggunakan kontrak unggah lama. Jangan hapus data lokal sebelum memastikan penerimaan lama telah ditangani.

## Pemeriksaan manual

- Buka layar tanpa master SmartLab, tambahkan kode manual, simpan dan unggah saat jaringan tersedia.
- Pindai sampel yang sudah dikirim dan coba pindai ulang kode yang sama.
- Tambahkan sampel dari surat yang berbeda dan pastikan SmartLab membuat draft terpisah.
- Putuskan jaringan saat unggah, lalu coba lagi dengan penerimaan yang sama.
- Buka draft di SmartLab, lengkapi data dan pastikan sync memperbarui estimasi tanpa mengubah waktu terima mobile.
