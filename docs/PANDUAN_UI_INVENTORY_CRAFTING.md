# Panduan UI Inventory, Crafting, dan Progres Misi

## Kontrol

- `E`: ambil item / gunakan objek / pasang Fuse / aktifkan tuas.
- `I`: buka atau tutup Inventory.
- Klik kiri pada dialog saat efek mengetik berjalan: tampilkan seluruh kalimat.
- Tujuan misi sekarang ditampilkan permanen di bar HUD; tombol Tab tidak lagi membuka panel objective.

## Inventory

Inventory memakai kartu visual dengan ikon item, jumlah, dan status alat. Kartu diperbarui ketika jumlah item atau status peralatan berubah.

- Copper Wire, Alloy Parts, Static Patch, Energy Cell, Medkit, dan Compatible Fuse menampilkan jumlah.
- Insulation Gloves dan Diagnostic Scanner menampilkan `READY` setelah dibuat.
- Stage 1 juga menampilkan status Access Card.
- Stage 2 menampilkan jumlah Fuse yang sudah terpasang.
- Stage 3 menampilkan progres aktivasi empat Core Lever.
- Tombol Use Energy Cell hanya aktif jika ada Energy Cell dan Energy belum penuh.
- Tombol Use Medkit hanya aktif jika ada Medkit dan Life belum maksimal.

## Supply Terminal — Stage 2

Material yang tersedia ditampilkan sebagai chip ikon dengan jumlah `OWNED`.

| Resep | Bahan | Hasil |
|---|---|---|
| Insulation Gloves | 2 Copper Wire + 1 Alloy Parts | Insulation Gloves |
| Circuit Diagnostic Scanner | 1 Copper Wire + 2 Alloy Parts | Diagnostic Scanner |
| Energy Cell | 2 Copper Wire + 2 Alloy Parts | 1 Energy Cell |
| Medkit | 1 Static Patch | 1 Medkit |

Tombol Craft / Exchange otomatis nonaktif jika bahan tidak mencukupi atau alat sudah dimiliki. Resep dan biaya tidak diubah.

## Fuse puzzle — Stage 2

- Scan setiap Fuse menghabiskan 20 Energy.
- Fuse yang sudah diperiksa berubah menjadi gambar Compatible atau Incompatible.
- Banner hasil scan menunjukkan identitas Fuse, hasil pemeriksaan, dan apakah item ditambahkan ke Repair Inventory.
- Hanya empat Fuse Compatible yang masuk ke Repair Inventory.
- Semua enam kandidat harus diperiksa sebelum pemasangan diizinkan.
- Petunjuk ketika mendekati socket berubah sesuai keadaan: perlu scan, tidak ada Fuse, jumlah Fuse tersedia, atau socket sudah terpasang.
- Setiap pemasangan mengurangi Compatible Fuse satu buah dan memperbarui tracker `SOCKETS x/4`.

## Core Control — Stage 3

- Hazard listrik tepat di bawah Core Diagnostic Terminal harus dinonaktifkan lebih dulu menggunakan Insulation Gloves.
- Setelah hazard mati, gunakan Diagnostic Scanner di Core Diagnostics Terminal (20 Energy).
- Tracker permanen menampilkan status scanner, urutan `x/4`, dan tindakan berikutnya.
- Petunjuk pada lever berubah untuk menunjukkan lever mana yang harus diaktifkan berikutnya.
- Urutan dan penalti jika salah tidak diubah.

## Tracker HUD permanen

- Stage 1: status Maintenance Note, hatch, Access Card, Copper Wire, dan Alloy Parts.
- Stage 2: status Insulation Gloves, Scanner, status hazard listrik, jumlah Fuse yang di-scan, Fuse Compatible, dan socket terpasang.
- Stage 3: status scanner, jumlah lever aktif, dan langkah berikutnya.

## Catatan pengujian

Project ini dibuat untuk Godot 4.7. File dan referensi `res://` diperiksa secara statis, tetapi game tidak dapat dijalankan di lingkungan penyusunan file ini karena executable Godot tidak tersedia. Jalankan project di Godot 4.7 untuk tes interaksi, layout, dan output runtime.
