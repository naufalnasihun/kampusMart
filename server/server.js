const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
const bcrypt = require('bcryptjs');
const { initDb, getPool } = require('./db');

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors());
app.use(bodyParser.json());

// --- Helper pemetaan baris MySQL -> JSON ---
const toBool = (v) => v === 1 || v === true || v === '1';

function mapUser(r) {
  return { id: r.id, email: r.email, nama: r.nama, nim: r.nim, role: r.role, kelas: r.kelas };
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
app.post('/api/register', async (req, res) => {
  try {
    const { email, password, nama, nim, kelas, role } = req.body;
    if (!email || !password || !nama || !nim) {
      return res.status(400).json({ message: 'Semua field wajib diisi' });
    }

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
app.post('/api/login', async (req, res) => {
  try {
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
  try {
    const { nomor, userId, customerNama, nim, username, kelas, items, totalHarga, catatan, paymentMethod } = req.body;
    const [result] = await getPool().query(
      'INSERT INTO orders (nomor, userId, customerNama, nim, username, kelas, items, totalHarga, status, catatan, paymentMethod) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [nomor || null, userId, customerNama || null, nim || null, username || null, kelas || null, JSON.stringify(items || []), totalHarga || 0, 'menunggu', catatan || null, paymentMethod || 'Tunai']
    );
    res.status(201).json({ id: result.insertId, nomor, userId, status: 'menunggu', totalHarga: totalHarga || 0 });
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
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
    res.status(201).json({ id, pesananId, senderId, senderNama, senderRole, text, readByReceiver: false });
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
    res.json({ message: 'Ditandai sudah dibaca', affected: result.affectedRows });
  } catch (error) {
    res.status(500).json({ message: 'Server error' });
  }
});

initDb()
  .then(() => {
    app.listen(PORT, () => {
      console.log(`Server running on http://localhost:${PORT}`);
    });
  })
  .catch((err) => {
    console.error('Gagal terhubung ke MySQL:', err.message);
    process.exit(1);
  });
