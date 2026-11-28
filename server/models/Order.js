const mongoose = require('mongoose');

const orderSchema = new mongoose.Schema({
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    items: [{
        menuId: { type: mongoose.Schema.Types.ObjectId, ref: 'Menu' },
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
