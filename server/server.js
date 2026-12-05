const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
const bcrypt = require('bcryptjs');
const http = require('http');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { Server } = require('socket.io');
const { initDb, getPool } = require('./db');

const app = express();
const PORT = process.env.PORT || 3000;

// Folder untuk menyimpan gambar yang di-upload.
const UPLOAD_DIR = path.join(__dirname, 'uploads');
if (!fs.existsSync(UPLOAD_DIR)) fs.mkdirSync(UPLOAD_DIR, { recursive: true });
// Batas ukuran body untuk menerima base64 gambar (sampai ~5MB).
app.use(bodyParser.json({ limit: '6mb' }));

const server = http.createServer(app);
const io = new Server(server, { cors: { origin: '*' } });

io.on('connection', (socket) => {
  // Client bisa join room berdasarkan userId agar dapat update status pesanan pribadi.
  socket.on('join', (userId) => {
    if (userId) socket.join(`user:${userId}`);
  });
  // Admin/kasir join room 'staff' untuk dapat semua perubahan.
  socket.on('join-staff', () => socket.join('staff'));
  // Client join room per pesanan untuk chat real-time.
  socket.on('join-order', (pesananId) => {
    if (pesananId) socket.join(`order:${pesananId}`);
  });
});

function broadcastOrder(pesanan) {
  // Kirim ke customer yang bersangkutan + semua staff.
  if (pesanan && pesanan.userId) io.to(`user:${pesanan.userId}`).emit('order:update', pesanan);
  io.to('staff').emit('order:update', pesanan);
}

// Middleware
app.use(cors());
// bodyParser.json sudah di-set dengan limit di atas (hindari duplikat).
// Static serving untuk gambar yang di-upload: /uploads/<file>
app.use('/uploads', express.static(UPLOAD_DIR));

// Healthcheck endpoint untuk Railway / monitoring.
app.get('/api/health', (_req, res) => {
  res.status(200).json({ status: 'ok', timestamp: new Date().toISOString() });
});

// --- Rate Limiter in-memory (tanpa dependensi eksternal) ---
// Membatasi jumlah request per IP dalam jendela waktu tertentu.
function createRateLimiter({ windowMs, max }) {
  const hits = new Map(); // ip -> { count, resetAt }
  return (req, res, next) => {
    const ip = req.ip || (req.connection && req.connection.remoteAddress) || 'unknown';
    const now = Date.now();
    const entry = hits.get(ip);
    if (!entry || entry.resetAt < now) {
      hits.set(ip, { count: 1, resetAt: now + windowMs });
      return next();
    }
    entry.count += 1;
    if (entry.count > max) {
      const retryAfter = Math.ceil((entry.resetAt - now) / 1000);
      res.set('Retry-After', String(retryAfter));
      return res.status(429).json({
        message: `Terlalu banyak percobaan. Coba lagi dalam ${retryAfter} detik.`,
      });
    }
    next();
  };
}

const loginLimiter = createRateLimiter({ windowMs: 60 * 1000, max: 5 }); // 5x / menit
const registerLimiter = createRateLimiter({ windowMs: 10 * 60 * 1000, max: 3 }); // 3x / 10 menit

// --- Validasi ---
// Identifier login bisa berupa email, NIM, atau username.
function validateLogin(body) {
  const { email, password } = body || {};
  if (!email || !String(email).trim()) return 'Identifier (email/NIM/username) wajib diisi';
  if (!password || !String(password)) return 'Password wajib diisi';
  return null;
}

function validateRegister(body) {
  const { email, password, nama, nim, role } = body || {};
  if (!email || !String(email).trim()) return 'Email wajib diisi';
  if (!password || String(password).length < 6) return 'Password minimal 6 karakter';
  if (!nama || String(nama).trim().length < 2) return 'Nama minimal 2 karakter';
  if (!nim || String(nim).trim().length < 3) return 'NIM/identitas minimal 3 karakter';
  if (role && !['admin', 'kasir', 'customer'].includes(role)) return 'Role tidak valid';
  return null;
}

// --- Helper pemetaan baris MySQL -> JSON ---
const toBool = (v) => v === 1 || v === true || v === '1';

function mapUser(r) {
  return { id: r.id, email: r.email, nama: r.nama, nim: r.nim, role: r.role, kelas: r.kelas, points: Number(r.points) || 0 };
}

function mapMenu(r) {
  return {
    id: r.id,
    nama: r.nama,
    kategori: r.kategori,
    harga: r.harga,
    deskripsi: r.deskripsi,
    stok: r.stok,
    tersedia: toBool(r.tersedia),
    gambar: r.gambar,
    rating: Number(r.rating) || 0,
    ratingCount: Number(r.ratingCount) || 0,
  };
}

function mapOrder(r) {
  let items = [];
  try {
    items = r.items ? JSON.parse(r.items) : [];
  } catch (_) {
    items = [];
  }
  return {
    id: r.id,
    nomor: r.nomor,
    userId: r.userId,
    customerNama: r.customerNama,
    nim: r.nim,
    username: r.username,
    kelas: r.kelas,
    items,
    totalHarga: r.totalHarga,
    status: r.status,
    catatan: r.catatan,
    paymentMethod: r.paymentMethod,
    buktiBayarUrl: r.buktiBayarUrl || null,
    createdAt: r.createdAt,
  };
}

function mapChat(r) {
  return {
    id: r.id,
    pesananId: r.pesananId,
    senderId: r.senderId,
    senderNama: r.senderNama,
    senderRole: r.senderRole,
    text: r.text,
    readByReceiver: toBool(r.readByReceiver),
    createdAt: r.createdAt,
  };
}

// --- Auth Endpoints ---

// Register
app.post('/api/register', registerLimiter, async (req, res) => {
  try {
    const validationError = validateRegister(req.body);
    if (validationError) {
      return res.status(400).json({ message: validationError });
    }

    const { email, password, nama, nim, kelas, role } = req.body;

    const pool = getPool();
    const [existing] = await pool.query(
      'SELECT id FROM users WHERE email = ? OR nim = ? LIMIT 1',
      [email, nim]
    );
    if (existing.length > 0) {
      return res.status(400).json({ message: 'Email atau NIM sudah terdaftar' });
    }

    const hash = await bcrypt.hash(password, 10);
    const [result] = await pool.query(
      'INSERT INTO users (email, password, nama, nim, kelas, role) VALUES (?, ?, ?, ?, ?, ?)',
      [email, hash, nama, nim, kelas || null, role || 'customer']
    );

    res.status(201).json({
      message: 'Registrasi berhasil',
      user: { id: result.insertId, email, nama, role: role || 'customer' },
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Server error' });
  }
});

// Login
app.post('/api/login', loginLimiter, async (req, res) => {
  try {
    const validationError = validateLogin(req.body);
    if (validationError) {
      return res.status(400).json({ message: validationError });
    }

    const { email, password } = req.body;
    const pool = getPool();
    const [rows] = await pool.query('SELECT * FROM users WHERE email = ? LIMIT 1', [email]);
    if (rows.length === 0) {
      return res.status(401).json({ message: 'Email atau password salah' });
    }

    const user = rows[0];
    const cocok = await bcrypt.compare(password, user.password);
    if (!cocok) {
      return res.status(401).json({ message: 'Email atau password salah' });
    }

    const token = Buffer.from(`${user.id}:${Date.now()}`).toString('base64');
    res.json({ token, user: mapUser(user) });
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

    const pool = getPool();
    const [rows] = await pool.query('SELECT id FROM users WHERE email = ? LIMIT 1', [email]);
    if (rows.length === 0) return res.status(404).json({ message: 'Email tidak terdaftar' });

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

    const pool = getPool();
    const [rows] = await pool.query('SELECT id FROM users WHERE email = ? LIMIT 1', [email]);
    if (rows.length === 0) return res.status(404).json({ message: 'Email tidak terdaftar' });

    const hash = await bcrypt.hash(newPassword, 10);
    await pool.query('UPDATE users SET password = ? WHERE email = ?', [hash, email]);
    resetCodes.delete(email);

    res.json({ message: 'Password berhasil direset' });
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

// --- User Endpoints (admin) ---
app.get('/api/users', async (req, res) => {
  try {
    const [rows] = await getPool().query(
      'SELECT id, email, nama, nim, role, kelas FROM users ORDER BY id ASC'
    );
    res.json(rows.map(mapUser));
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

app.put('/api/users/:id', async (req, res) => {
  try {
    const { nama, email, nim, role, kelas, password } = req.body;
    const pool = getPool();
    const [rows] = await pool.query('SELECT id FROM users WHERE id = ? LIMIT 1', [req.params.id]);
    if (rows.length === 0) return res.status(404).json({ message: 'Pengguna tidak ditemukan' });

    const fields = [];
    const values = [];
    if (nama !== undefined) { fields.push('nama = ?'); values.push(nama); }
    if (email !== undefined) { fields.push('email = ?'); values.push(email); }
    if (nim !== undefined) { fields.push('nim = ?'); values.push(nim); }
    if (role !== undefined) { fields.push('role = ?'); values.push(role); }
    if (kelas !== undefined) { fields.push('kelas = ?'); values.push(kelas); }
    if (password) { fields.push('password = ?'); values.push(await bcrypt.hash(password, 10)); }

    if (fields.length > 0) {
      values.push(req.params.id);
      await pool.query(`UPDATE users SET ${fields.join(', ')} WHERE id = ?`, values);
    }
    res.json({ message: 'Pengguna diperbarui' });
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

app.delete('/api/users/:id', async (req, res) => {
  try {
    await getPool().query('DELETE FROM users WHERE id = ?', [req.params.id]);
    res.json({ message: 'Pengguna dihapus' });
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

// --- Upload Gambar ---
// Menerima base64 data URL, menyimpan ke folder uploads/, mengembalikan URL publik.
const ALLOWED_MIME = { 'image/jpeg': 'jpg', 'image/png': 'png', 'image/webp': 'webp' };
const MAX_IMAGE_BYTES = 3 * 1024 * 1024; // 3MB

app.post('/api/upload', async (req, res) => {
  try {
    const { data } = req.body || {};
    if (!data || typeof data !== 'string') {
      return res.status(400).json({ message: 'Data gambar wajib diisi' });
    }
    // Format: data:image/jpeg;base64,xxxx
    const match = data.match(/^data:([^;]+);base64,(.+)$/);
    if (!match) {
      return res.status(400).json({ message: 'Format data URL tidak valid' });
    }
    const mime = match[1];
    const ext = ALLOWED_MIME[mime];
    if (!ext) {
      return res.status(400).json({ message: 'Tipe file tidak diizinkan (hanya JPG/PNG/WEBP)' });
    }
    const buffer = Buffer.from(match[2], 'base64');
    if (buffer.length > MAX_IMAGE_BYTES) {
      return res.status(400).json({ message: 'Ukuran gambar terlalu besar (maks 3MB)' });
    }
    const filename = `${Date.now()}-${crypto.randomBytes(6).toString('hex')}.${ext}`;
    const filepath = path.join(UPLOAD_DIR, filename);
    fs.writeFileSync(filepath, buffer);
    // Kembalikan URL relatif agar frontend bisa menyesuaikan base URL.
    res.status(201).json({ url: `/uploads/${filename}` });
  } catch (error) {
    console.error('[UPLOAD]', error);
    res.status(500).json({ message: 'Gagal mengupload gambar' });
  }
});

// --- Menu Endpoints ---
app.get('/api/menus', async (req, res) => {
  try {
    const [rows] = await getPool().query('SELECT * FROM menus ORDER BY id ASC');
    res.json(rows.map(mapMenu));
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
    const [result] = await getPool().query(
      'INSERT INTO menus (nama, kategori, harga, deskripsi, stok, tersedia, gambar) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [nama, kategori, harga, deskripsi || null, stok || 0, tersedia === false ? 0 : 1, gambar || null]
    );
    res.status(201).json({ id: result.insertId, nama, kategori, harga, deskripsi, stok, tersedia: tersedia !== false, gambar });
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

app.put('/api/menus/:id', async (req, res) => {
  try {
    const { nama, kategori, harga, deskripsi, stok, tersedia, gambar } = req.body;
    const fields = [];
    const values = [];
    if (nama !== undefined) { fields.push('nama = ?'); values.push(nama); }
    if (kategori !== undefined) { fields.push('kategori = ?'); values.push(kategori); }
    if (harga !== undefined) { fields.push('harga = ?'); values.push(harga); }
    if (deskripsi !== undefined) { fields.push('deskripsi = ?'); values.push(deskripsi); }
    if (stok !== undefined) { fields.push('stok = ?'); values.push(stok); }
    if (tersedia !== undefined) { fields.push('tersedia = ?'); values.push(tersedia ? 1 : 0); }
    if (gambar !== undefined) { fields.push('gambar = ?'); values.push(gambar); }

    if (fields.length > 0) {
      values.push(req.params.id);
      await getPool().query(`UPDATE menus SET ${fields.join(', ')} WHERE id = ?`, values);
    }
    res.json({ message: 'Menu diperbarui' });
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

app.delete('/api/menus/:id', async (req, res) => {
  try {
    await getPool().query('DELETE FROM menus WHERE id = ?', [req.params.id]);
    res.json({ message: 'Menu dihapus' });
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

// --- Order Endpoints ---
app.post('/api/orders', async (req, res) => {
  const conn = await getPool().getConnection();
  try {
    await conn.beginTransaction();

    const { nomor, userId, customerNama, nim, username, kelas, items, totalHarga, catatan, paymentMethod, buktiBayarUrl } = req.body;
    const [result] = await conn.query(
      'INSERT INTO orders (nomor, userId, customerNama, nim, username, kelas, items, totalHarga, status, catatan, paymentMethod, buktiBayarUrl) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [nomor || null, userId, customerNama || null, nim || null, username || null, kelas || null, JSON.stringify(items || []), totalHarga || 0, 'menunggu', catatan || null, paymentMethod || 'Tunai', buktiBayarUrl || null]
    );

    // Kurangi stok menu secara atomik bersamaan dengan pembuatan pesanan.
    const itemList = Array.isArray(items) ? items : [];
    for (const item of itemList) {
      const menuId = item.menuId;
      const qty = Number(item.qty) || 0;
      if (menuId && qty > 0) {
        await conn.query(
          'UPDATE menus SET stok = GREATEST(stok - ?, 0), tersedia = CASE WHEN GREATEST(stok - ?, 0) > 0 THEN 1 ELSE 0 END WHERE id = ?',
          [qty, qty, menuId]
        );
      }
    }

    await conn.commit();
    res.status(201).json({ id: result.insertId, nomor, userId, status: 'menunggu', totalHarga: totalHarga || 0 });
  } catch (error) {
    await conn.rollback();
    console.error(error);
    res.status(500).json({ message: 'Server error' });
  } finally {
    conn.release();
  }
});

app.get('/api/orders', async (req, res) => {
  try {
    const [rows] = await getPool().query('SELECT * FROM orders ORDER BY id DESC');
    res.json(rows.map(mapOrder));
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

app.get('/api/orders/user/:userId', async (req, res) => {
  try {
    const [rows] = await getPool().query('SELECT * FROM orders WHERE userId = ? ORDER BY id DESC', [req.params.userId]);
    res.json(rows.map(mapOrder));
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

app.put('/api/orders/:id/status', async (req, res) => {
  try {
    const { status } = req.body;
    const [result] = await getPool().query('UPDATE orders SET status = ? WHERE id = ?', [status, req.params.id]);
    if (result.affectedRows === 0) return res.status(404).json({ message: 'Pesanan tidak ditemukan' });

    // Ambil data pesanan lengkap untuk broadcast & pemberian poin.
    const [rows] = await getPool().query('SELECT * FROM orders WHERE id = ?', [req.params.id]);
    if (rows.length > 0) {
      const order = mapOrder(rows[0]);
      // Beri poin loyalti saat pesanan selesai (1 poin per Rp1.000).
      if (status === 'selesai') {
        const points = Math.floor((order.totalHarga || 0) / 1000);
        if (points > 0 && order.userId) {
          await getPool().query('UPDATE users SET points = points + ? WHERE id = ?', [points, order.userId]);
        }
      }
      broadcastOrder(order);
    }

    res.json({ message: 'Status diperbarui', status });
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

// --- Chat Endpoints ---
app.get('/api/chats', async (req, res) => {
  try {
    const [rows] = await getPool().query('SELECT * FROM chats ORDER BY createdAt ASC');
    res.json(rows.map(mapChat));
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

app.get('/api/chats/user/:userId', async (req, res) => {
  try {
    const [rows] = await getPool().query(
      'SELECT * FROM chats WHERE senderId = ? OR pesananId IN (SELECT id FROM orders WHERE userId = ?) ORDER BY createdAt ASC',
      [req.params.userId, req.params.userId]
    );
    res.json(rows.map(mapChat));
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

app.post('/api/chats', async (req, res) => {
  try {
    const { id, pesananId, senderId, senderNama, senderRole, text } = req.body;
    if (!id || !pesananId || !senderId) {
      return res.status(400).json({ message: 'Data chat tidak lengkap' });
    }
    await getPool().query(
      'INSERT INTO chats (id, pesananId, senderId, senderNama, senderRole, text, readByReceiver) VALUES (?, ?, ?, ?, ?, ?, 0)',
      [id, pesananId, senderId, senderNama || null, senderRole || null, text || null]
    );
    const chat = { id, pesananId, senderId, senderNama, senderRole, text, readByReceiver: false, createdAt: new Date() };
    // Broadcast ke semua device di room pesanan + staff.
    io.to(`order:${pesananId}`).emit('chat:new', chat);
    io.to('staff').emit('chat:new', chat);
    res.status(201).json(chat);
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

app.put('/api/chats/read', async (req, res) => {
  try {
    const { pesananId, myId } = req.body;
    if (!pesananId || !myId) return res.status(400).json({ message: 'Data tidak lengkap' });
    const [result] = await getPool().query(
      'UPDATE chats SET readByReceiver = 1 WHERE pesananId = ? AND senderId <> ?',
      [pesananId, myId]
    );
    // Broadcast status sudah dibaca ke semua device di room pesanan.
    io.to(`order:${pesananId}`).emit('chat:read', { pesananId, senderId: myId });
    res.json({ message: 'Ditandai sudah dibaca', affected: result.affectedRows });
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

// --- Review Endpoints ---
app.get('/api/reviews/:menuId', async (req, res) => {
  try {
    const [rows] = await getPool().query(
      'SELECT * FROM reviews WHERE menuId = ? ORDER BY createdAt DESC LIMIT 50',
      [req.params.menuId]
    );
    res.json(rows.map((r) => ({
      id: r.id,
      menuId: r.menuId,
      userId: r.userId,
      userName: r.userName,
      rating: r.rating,
      comment: r.comment,
      createdAt: r.createdAt,
    })));
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

app.post('/api/reviews', async (req, res) => {
  try {
    const { menuId, userId, userName, rating, comment } = req.body;
    if (!menuId || !userId || !rating) return res.status(400).json({ message: 'Data tidak lengkap' });
    const r = Number(rating);
    if (r < 1 || r > 5) return res.status(400).json({ message: 'Rating harus 1-5' });

    const conn = await getPool().getConnection();
    await conn.beginTransaction();
    try {
      const [result] = await conn.query(
        'INSERT INTO reviews (menuId, userId, userName, rating, comment) VALUES (?, ?, ?, ?, ?)',
        [menuId, userId, userName || null, r, comment || null]
      );
      // Update rating rata-rata menu.
      const [[agg]] = await conn.query(
        'SELECT AVG(rating) AS avg, COUNT(*) AS cnt FROM reviews WHERE menuId = ?',
        [menuId]
      );
      await conn.query(
        'UPDATE menus SET rating = ?, ratingCount = ? WHERE id = ?',
        [Number(agg.avg) || 0, Number(agg.cnt) || 0, menuId]
      );
      await conn.commit();
      res.status(201).json({ id: result.insertId, menuId, rating: r, comment });
    } catch (e) {
      await conn.rollback();
      throw e;
    } finally {
      conn.release();
    }
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Server error' });
  }
});

// --- Voucher Endpoints ---
app.get('/api/vouchers', async (req, res) => {
  try {
    const [rows] = await getPool().query('SELECT * FROM vouchers ORDER BY createdAt DESC');
    res.json(rows.map((r) => ({
      id: r.id,
      kode: r.kode,
      nama: r.nama,
      diskonPersen: r.diskonPersen,
      diskonNominal: r.diskonNominal,
      minBelanja: r.minBelanja,
      aktif: toBool(r.aktif),
      berlakuHingga: r.berlakuHingga,
    })));
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

app.post('/api/vouchers', async (req, res) => {
  try {
    const { kode, nama, diskonPersen, diskonNominal, minBelanja, aktif, berlakuHingga } = req.body;
    if (!kode || !nama) return res.status(400).json({ message: 'Kode & nama wajib diisi' });
    const [result] = await getPool().query(
      'INSERT INTO vouchers (kode, nama, diskonPersen, diskonNominal, minBelanja, aktif, berlakuHingga) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [kode, nama, diskonPersen || 0, diskonNominal || null, minBelanja || 0, aktif === false ? 0 : 1, berlakuHingga || null]
    );
    res.status(201).json({ id: result.insertId, kode, nama });
  } catch (error) {
    if (error.code === 'ER_DUP_ENTRY') return res.status(400).json({ message: 'Kode voucher sudah ada' });
    res.status(500).json({ message: 'Server error' });
  }
});

// Validasi voucher & hitung diskon (tidak mengurangi stok, hanya menghitung).
app.post('/api/vouchers/apply', async (req, res) => {
  try {
    const { kode, total } = req.body;
    if (!kode) return res.status(400).json({ message: 'Kode voucher wajib diisi' });
    const [rows] = await getPool().query('SELECT * FROM vouchers WHERE kode = ? LIMIT 1', [kode]);
    if (rows.length === 0) return res.status(404).json({ message: 'Voucher tidak ditemukan' });
    const v = rows[0];
    if (!toBool(v.aktif)) return res.status(400).json({ message: 'Voucher tidak aktif' });
    if (v.berlakuHingga && new Date(v.berlakuHingga) < new Date()) {
      return res.status(400).json({ message: 'Voucher sudah kadaluarsa' });
    }
    const totalNum = Number(total) || 0;
    if (totalNum < (v.minBelanja || 0)) {
      return res.status(400).json({ message: `Minimal belanja ${v.minBelanja}` });
    }
    let diskon = 0;
    if (v.diskonNominal) diskon = Math.min(Number(v.diskonNominal), totalNum);
    else if (v.diskonPersen) diskon = Math.floor(totalNum * v.diskonPersen / 100);
    res.json({
      kode: v.kode,
      nama: v.nama,
      diskon,
      totalSetelahDiskon: totalNum - diskon,
    });
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

app.delete('/api/vouchers/:id', async (req, res) => {
  try {
    await getPool().query('DELETE FROM vouchers WHERE id = ?', [req.params.id]);
    res.json({ message: 'Voucher dihapus' });
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

initDb()
  .then(() => {
    server.listen(PORT, () => {
      console.log(`Server running on http://localhost:${PORT} (Socket.IO aktif)`);
    });
  })
  .catch((err) => {
    console.error('Gagal terhubung ke MySQL:', err.message);
    process.exit(1);
  });
