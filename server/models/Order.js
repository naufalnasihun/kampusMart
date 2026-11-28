const mongoose = require('mongoose');

const orderSchema = new mongoose.Schema({
    nomor: { type: String }, // nomor pesanan (snapshot, mis. NU-24001)
    userId: { type: String, required: true }, // users._id
    customerNama: { type: String },
    nim: { type: String },
    username: { type: String },
    kelas: { type: String },
    items: [{
        menuId: { type: String },
        nama: String,
        harga: Number,
        qty: Number
    }],
    totalHarga: { type: Number, required: true },
    status: { 
        type: String, 
        enum: ['menunggu', 'diproses', 'siapDiambil', 'selesai', 'dibatalkan'], 
        default: 'menunggu' 
    },
    catatan: String,
    paymentMethod: { type: String, default: 'Tunai' }
}, { timestamps: true });

module.exports = mongoose.model('Order', orderSchema);
