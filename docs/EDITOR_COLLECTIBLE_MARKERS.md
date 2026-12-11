# Mengatur Collectible Stage 1 di Godot Editor

Collectible Stage 1 sekarang diletakkan dengan node `Marker2D`, bukan lagi memakai array koordinat yang ditulis di `stage1.gd`.

## Lokasi node

Buka `scenes/Stage1.tscn`, lalu expand:

`Stage1 → WorldObjects → PickupMarkers`

Di dalamnya ada 11 marker:
- `CopperWire_01` sampai `CopperWire_04`
- `AlloyParts_01` sampai `AlloyParts_04`
- `MedicalPatch_01` sampai `MedicalPatch_02`
- `EnergyCell_01`

## Menggeser item

1. Pilih salah satu Marker2D pada panel Scene.
2. Di viewport 2D, geser tanda marker memakai Move Tool (shortcut `W`) atau ubah Position X/Y di Inspector.
3. Saat game dijalankan, pickup akan muncul tepat pada posisi marker tersebut.

## Mengubah jenis dan jumlah

Pilih marker, lalu di Inspector buka bagian script `Pickup Spawn Marker`:
- `Item Id`: `copper_wire`, `alloy_parts`, `static_patch`, atau `energy_cell`.
- `Quantity`: jumlah item yang diberikan ketika pickup diambil.

Untuk menambah item, duplicate salah satu Marker2D (Ctrl+D), geser ke lokasi baru, lalu pilih Item Id yang diinginkan. Untuk mengurangi, hapus marker yang tidak dibutuhkan.

Catatan: score Stage 1 memakai konstanta `TOTAL_PICKUPS` di `scripts/stage1.gd`. Sesuaikan nilainya dengan jumlah marker yang benar-benar bisa diambil agar Exploration Score akurat. Jumlah default sekarang tetap 11.
