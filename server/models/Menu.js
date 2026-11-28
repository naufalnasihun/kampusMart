const mongoose = require('mongoose');

const menuSchema = new mongoose.Schema({
    nama: { type: String, required: true },
    kategori: { type: String, required: true }, // Makanan, Minuman, Snack
    harga: { type: Number, required: true },
    deskripsi: { type: String },
    stok: { type: Number, default: 0 },
    tersedia: { type: Boolean, default: true },
    gambar: { type: String } // URL or path
}, { timestamps: true });

module.exports = mongoose.model('Menu', menuSchema);
