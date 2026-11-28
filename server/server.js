const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
const mongoose = require('mongoose');
const User = require('./models/User');
const Menu = require('./models/Menu');
const Order = require('./models/Order');

const app = express();
const PORT = 3000;
const MONGODB_URI = 'mongodb://127.0.0.1:27017/nongkrongin';

// Middleware
app.use(cors());
app.use(bodyParser.json());

// Database Connection
mongoose.connect(MONGODB_URI)
    .then(() => {
        console.log('Connected to MongoDB');
        seedInitialData();
    })
    .catch(err => console.error('Could not connect to MongoDB', err));

// Initial Data Seeding
async function seedInitialData() {
    try {
        const userCount = await User.countDocuments();
        if (userCount === 0) {
            const initialUsers = [
                { email: 'admin@unhasy.ac.id', password: 'admin123', nama: 'Admin UNHASY', nim: 'ADM001', role: 'admin' },
                { email: 'kasir@unhasy.ac.id', password: 'kasir123', nama: 'Kasir Kantin', nim: 'KSR001', role: 'kasir' },
                { email: '210701001', password: 'budi123', nama: 'Budi Mahasiswa', nim: '210701001', kelas: 'TI-3A', role: 'customer' },
                { email: '210701015', password: 'sari123', nama: 'Sari Wulandari', nim: '210701015', kelas: 'SI-2B', role: 'customer' }
            ];
            for (let u of initialUsers) {
                const user = new User(u);
                await user.save();
            }
            console.log('Initial users seeded');
        }

        const menuCount = await Menu.countDocuments();
        if (menuCount === 0) {
            const initialMenus = [
                { nama: 'Ayam Geprek', kategori: 'Makanan', harga: 15000, deskripsi: 'Ayam goreng tepung dengan sambal korek', stok: 50 },
                { nama: 'Es Teh Manis', kategori: 'Minuman', harga: 5000, deskripsi: 'Teh segar dengan gula asli', stok: 100 },
                { nama: 'Nasi Goreng', kategori: 'Makanan', harga: 12000, deskripsi: 'Nasi goreng spesial telur', stok: 30 }
            ];
            await Menu.insertMany(initialMenus);
            console.log('Initial menus seeded');
        }
    } catch (err) {
        console.error('Seeding error:', err);
    }
}

// --- Auth Endpoints ---

// Register
app.post('/api/register', async (req, res) => {
    try {
        const { email, password, nama, nim, kelas, role } = req.body;
        if (!email || !password || !nama || !nim) {
            return res.status(400).json({ message: 'Semua field wajib diisi' });
        }

        const existing = await User.findOne({ $or: [{ email }, { nim }] });
        if (existing) {
            return res.status(400).json({ message: 'Email atau NIM sudah terdaftar' });
        }

        const user = new User({ email, password, nama, nim, kelas, role });
        await user.save();

        res.status(201).json({ message: 'Registrasi berhasil', user: { id: user._id, email, nama, role: user.role } });
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Server error' });
    }
});

// Login
app.post('/api/login', async (req, res) => {
    try {
        const { email, password } = req.body;
        const user = await User.findOne({ email });
        if (!user || !(await user.comparePassword(password))) {
            return res.status(401).json({ message: 'Email atau password salah' });
        }

        const token = Buffer.from(`${user._id}:${Date.now()}`).toString('base64');
        res.json({
            token,
            user: {
                id: user._id,
                nama: user.nama,
                email: user.email,
                nim: user.nim,
                role: user.role,
                kelas: user.kelas
            }
        });
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

// --- Password Reset (demo: kode disimpan di memori) ---
const resetCodes = new Map(); // email -> { code, expiresAt }

app.post('/api/forgot-password', async (req, res) => {
    try {
        const { email } = req.body;
        if (!email) return res.status(400).json({ message: 'Email wajib diisi' });

        const user = await User.findOne({ email });
        if (!user) return res.status(404).json({ message: 'Email tidak terdaftar' });

        const code = String(Math.floor(100000 + Math.random() * 900000));
        resetCodes.set(email, { code, expiresAt: Date.now() + 10 * 60 * 1000 });
        console.log(`[RESET] Kode untuk ${email}: ${code}`);

        // Demo tanpa email service: kode dikembalikan agar bisa diuji.
        res.json({ message: 'Kode reset telah dikirim', code });
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

app.post('/api/reset-password', async (req, res) => {
    try {
        const { email, code, newPassword } = req.body;
        if (!email || !code || !newPassword) {
            return res.status(400).json({ message: 'Data tidak lengkap' });
        }

        const entry = resetCodes.get(email);
        if (!entry || entry.code !== code || entry.expiresAt < Date.now()) {
            return res.status(400).json({ message: 'Kode tidak valid atau kedaluwarsa' });
        }

        const user = await User.findOne({ email });
        if (!user) return res.status(404).json({ message: 'Email tidak terdaftar' });

        user.password = newPassword; // di-hash oleh pre('save')
        await user.save();
        resetCodes.delete(email);

        res.json({ message: 'Password berhasil direset' });
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

// --- User Endpoints (admin) ---
app.get('/api/users', async (req, res) => {
    try {
        const users = await User.find().select('-password').sort({ createdAt: 1 });
        res.json(users);
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

app.put('/api/users/:id', async (req, res) => {
    try {
        const { nama, email, nim, role, kelas, password } = req.body;
        const user = await User.findById(req.params.id);
        if (!user) return res.status(404).json({ message: 'Pengguna tidak ditemukan' });

        if (nama !== undefined) user.nama = nama;
        if (email !== undefined) user.email = email;
        if (nim !== undefined) user.nim = nim;
        if (role !== undefined) user.role = role;
        if (kelas !== undefined) user.kelas = kelas;
        if (password) user.password = password; // di-hash oleh pre('save')

        await user.save();
        res.json({ message: 'Pengguna diperbarui' });
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

app.delete('/api/users/:id', async (req, res) => {
    try {
        await User.findByIdAndDelete(req.params.id);
        res.json({ message: 'Pengguna dihapus' });
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

// --- Menu Endpoints ---
app.get('/api/menus', async (req, res) => {
    try {
        const menus = await Menu.find().sort({ createdAt: 1 });
        res.json(menus);
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

app.post('/api/menus', async (req, res) => {
    try {
        const { nama, kategori, harga, deskripsi, stok, tersedia, gambar } = req.body;
        if (!nama || !kategori || harga === undefined) {
            return res.status(400).json({ message: 'Nama, kategori, dan harga wajib diisi' });
        }
        const menu = new Menu({ nama, kategori, harga, deskripsi, stok, tersedia, gambar });
        await menu.save();
        res.status(201).json(menu);
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

app.put('/api/menus/:id', async (req, res) => {
    try {
        const menu = await Menu.findByIdAndUpdate(req.params.id, req.body, { new: true });
        if (!menu) return res.status(404).json({ message: 'Menu tidak ditemukan' });
        res.json(menu);
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

app.delete('/api/menus/:id', async (req, res) => {
    try {
        await Menu.findByIdAndDelete(req.params.id);
        res.json({ message: 'Menu dihapus' });
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

// --- Order Endpoints ---
app.post('/api/orders', async (req, res) => {
    try {
        const { nomor, userId, customerNama, nim, username, kelas, items, totalHarga, catatan, paymentMethod } = req.body;
        const order = new Order({ nomor, userId, customerNama, nim, username, kelas, items, totalHarga, catatan, paymentMethod });
        await order.save();
        res.status(201).json(order);
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

app.get('/api/orders', async (req, res) => {
    try {
        const orders = await Order.find().sort({ createdAt: -1 });
        res.json(orders);
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

app.get('/api/orders/user/:userId', async (req, res) => {
    try {
        const orders = await Order.find({ userId: req.params.userId }).sort({ createdAt: -1 });
        res.json(orders);
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

app.put('/api/orders/:id/status', async (req, res) => {
    try {
        const { status } = req.body;
        const order = await Order.findByIdAndUpdate(req.params.id, { status }, { new: true });
        if (!order) return res.status(404).json({ message: 'Pesanan tidak ditemukan' });
        res.json(order);
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

app.listen(PORT, () => {
    console.log(`Server running on http://localhost:${PORT}`);
});
