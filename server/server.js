require('./env')();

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
const { signToken, verifyToken } = require('./auth');
const {
  computeVoucherDiscount,
  computePointsRedemption,
  pointsForTotal,
  canTransition,
  canCancel,
} = require('./pricing');

const app = express();
const PORT = process.env.PORT || 3000;

app.set('trust proxy', 1);

const UPLOAD_DIR = path.join(__dirname, 'uploads');
if (!fs.existsSync(UPLOAD_DIR)) fs.mkdirSync(UPLOAD_DIR, { recursive: true });
app.use(bodyParser.json({ limit: '6mb' }));

// --- Error & async helpers ---
class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}
const fail = (status, message) => {
  throw new HttpError(status, message);
};
const ah = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

// --- Rate Limiter in-memory ---
function createRateLimiter({ windowMs, max }) {
  const hits = new Map();
  const timer = setInterval(() => {
    const now = Date.now();
    for (const [ip, entry] of hits) {
      if (!entry || entry.resetAt < now) hits.delete(ip);
    }
  }, Math.max(60_000, windowMs));
  if (timer.unref) timer.unref();
  return (req, res, next) => {
    const ip = req.ip || req.socket?.remoteAddress || 'unknown';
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
    return next();
  };
}
const loginLimiter = createRateLimiter({ windowMs: 60 * 1000, max: 10 });
const registerLimiter = createRateLimiter({ windowMs: 10 * 60 * 1000, max: 5 });
const forgotLimiter = createRateLimiter({ windowMs: 10 * 60 * 1000, max: 5 });

// --- Validasi ---
function validateLogin(body) {
  const { email, password } = body || {};
  if (!email || !String(email).trim()) return 'Identifier (email/NIM/username) wajib diisi';
  if (!password || !String(password)) return 'Password wajib diisi';
  return null;
}

function validateRegister(body) {
  const { email, password, nama, nim } = body || {};
  if (!email || !String(email).trim()) return 'Email wajib diisi';
  if (!String(email).includes('@')) return 'Email tidak valid';
  if (!password || String(password).length < 6) return 'Password minimal 6 karakter';
  if (!nama || String(nama).trim().length < 2) return 'Nama minimal 2 karakter';
  if (!nim || String(nim).trim().length < 3) return 'NIM/identitas minimal 3 karakter';
  return null;
}

function parsePagination(req, defaultLimit = 200) {
  const rawLimit = Number(req.query.limit);
  const rawOffset = Number(req.query.offset);
  const limit = Number.isFinite(rawLimit) && rawLimit > 0 ? Math.min(Math.floor(rawLimit), 500) : defaultLimit;
  const offset = Number.isFinite(rawOffset) && rawOffset > 0 ? Math.floor(rawOffset) : 0;
  return { limit, offset };
}

// --- Pemetaan baris MySQL -> JSON ---
const toBool = (v) => v === 1 || v === true || v === '1';

function mapUser(r) {
  return {
    id: r.id,
    email: r.email,
    nama: r.nama,
    nim: r.nim,
    role: r.role,
    kelas: r.kelas,
    points: Number(r.points) || 0,
  };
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
    userId: String(r.userId),
    customerNama: r.customerNama,
    nim: r.nim,
    username: r.username,
    kelas: r.kelas,
    items,
    subtotal: Number(r.subtotal) || 0,
    diskonVoucher: Number(r.diskonVoucher) || 0,
    diskonPoin: Number(r.diskonPoin) || 0,
    poinDipakai: Number(r.poinDipakai) || 0,
    voucherKode: r.voucherKode || null,
    totalHarga: Number(r.totalHarga) || 0,
    status: r.status,
    catatan: r.catatan,
    paymentMethod: r.paymentMethod,
    buktiBayarUrl: r.buktiBayarUrl || null,
    pointsAwarded: toBool(r.pointsAwarded),
    createdAt: r.createdAt,
  };
}

function mapChat(r) {
  return {
    id: r.id,
    pesananId: String(r.pesananId),
    senderId: String(r.senderId),
    senderNama: r.senderNama,
    senderRole: r.senderRole,
    text: r.text,
    readByReceiver: toBool(r.readByReceiver),
    createdAt: r.createdAt,
  };
}

function mapVoucher(r) {
  return {
    id: r.id,
    kode: r.kode,
    nama: r.nama,
    diskonPersen: Number(r.diskonPersen) || 0,
    diskonNominal: r.diskonNominal === null || r.diskonNominal === undefined ? null : Number(r.diskonNominal),
    minBelanja: Number(r.minBelanja) || 0,
    aktif: toBool(r.aktif),
    berlakuHingga: r.berlakuHingga,
    usedCount: Number(r.usedCount) || 0,
  };
}

const SETTING_DEFAULTS = {
  tokoBuka: true,
  jamBuka: '06:00',
  jamTutup: '22:00',
  namaKantin: 'Nongkrongin Univ',
  alamatKantin: 'Jl. Adisucipto No. 1, Kampus UNHASY',
  deskripsiKantin: 'Kantin kampus yang menyediakan makanan dan minuman segar untuk mahasiswa.',
  tampilMenuHabis: false,
};

async function getSettingsMap(pool = getPool()) {
  const [rows] = await pool.query('SELECT `key`, `value` FROM settings');
  const result = { ...SETTING_DEFAULTS };
  for (const row of rows) {
    if (row.key === 'tokoBuka' || row.key === 'tampilMenuHabis') {
      result[row.key] = row.value === 'true';
    } else {
      result[row.key] = row.value;
    }
  }
  return result;
}

// --- Auth middleware ---
async function authenticate(req, _res, next) {
  try {
    const header = req.headers.authorization || '';
    const token = header.startsWith('Bearer ') ? header.slice(7).trim() : '';
    if (!token) throw new Error('Token tidak ada');
    const payload = verifyToken(token);
    const [rows] = await getPool().query(
      'SELECT id, email, nama, nim, role, kelas, points FROM users WHERE id = ? LIMIT 1',
      [payload.sub]
    );
    if (rows.length === 0) throw new Error('Pengguna tidak ditemukan');
    req.user = mapUser(rows[0]);
    next();
  } catch (_) {
    next(new HttpError(401, 'Sesi tidak valid. Silakan login ulang.'));
  }
}

function requireRole(...roles) {
  return (req, _res, next) => {
    if (!req.user) return next(new HttpError(401, 'Sesi tidak valid.'));
    if (!roles.includes(req.user.role)) return next(new HttpError(403, 'Akses ditolak.'));
    return next();
  };
}

// --- Socket.IO: autentikasi token + room otomatis ---
const server = http.createServer(app);
const io = new Server(server, { cors: { origin: process.env.CORS_ORIGIN || '*' } });

io.use((socket, next) => {
  try {
    const token = socket.handshake.auth?.token;
    const payload = verifyToken(token);
    socket.data.user = { id: payload.sub, role: payload.role };
    next();
  } catch (_) {
    next(new Error('unauthorized'));
  }
});

io.on('connection', (socket) => {
  const me = socket.data.user;
  socket.join(`user:${me.id}`);
  if (me.role === 'admin' || me.role === 'kasir') socket.join('staff');

  socket.on('join-order', async (pesananId) => {
    try {
      const [rows] = await getPool().query('SELECT userId FROM orders WHERE id = ? LIMIT 1', [pesananId]);
      if (rows.length === 0) return;
      const owner = String(rows[0].userId);
      if (me.role !== 'admin' && me.role !== 'kasir' && owner !== String(me.id)) return;
      socket.join(`order:${pesananId}`);
    } catch (_) {
      // abaikan room yang tidak valid
    }
  });
});

function broadcastOrder(pesanan) {
  if (pesanan && pesanan.userId) io.to(`user:${pesanan.userId}`).emit('order:update', pesanan);
  io.to('staff').emit('order:update', pesanan);
}

app.use(cors({ origin: process.env.CORS_ORIGIN || '*' }));
app.use('/uploads', express.static(UPLOAD_DIR));

app.get('/api/health', (_req, res) => {
  res.status(200).json({ status: 'ok', timestamp: new Date().toISOString() });
});

// --- Auth Endpoints ---
app.post('/api/register', registerLimiter, ah(async (req, res) => {
  const validationError = validateRegister(req.body);
  if (validationError) throw new HttpError(400, validationError);

  const { email, password, nama, nim, kelas } = req.body;
  const pool = getPool();
  const [existing] = await pool.query(
    'SELECT id FROM users WHERE email = ? OR nim = ? LIMIT 1',
    [email, nim]
  );
  if (existing.length > 0) throw new HttpError(400, 'Email atau NIM sudah terdaftar');

  const hash = await bcrypt.hash(password, 10);
  const [result] = await pool.query(
    'INSERT INTO users (email, password, nama, nim, kelas, role) VALUES (?, ?, ?, ?, ?, ?)',
    [email, hash, nama, nim, kelas || null, 'customer']
  );
  const [rows] = await pool.query(
    'SELECT id, email, nama, nim, role, kelas, points FROM users WHERE id = ?',
    [result.insertId]
  );
  res.status(201).json({ message: 'Registrasi berhasil', user: mapUser(rows[0]), token: signToken(rows[0]) });
}));

app.post('/api/login', loginLimiter, ah(async (req, res) => {
  const validationError = validateLogin(req.body);
  if (validationError) throw new HttpError(400, validationError);

  const identifier = String(req.body.email).trim();
  const [rows] = await getPool().query(
    'SELECT * FROM users WHERE email = ? OR nim = ? LIMIT 1',
    [identifier, identifier]
  );
  if (rows.length === 0) throw new HttpError(401, 'Email/NIM atau password salah');

  const user = rows[0];
  const cocok = await bcrypt.compare(String(req.body.password), user.password);
  if (!cocok) throw new HttpError(401, 'Email/NIM atau password salah');

  res.json({ token: signToken(user), user: mapUser(user) });
}));

app.get('/api/me', authenticate, ah(async (req, res) => {
  res.json(mapUser(req.user));
}));

// --- Password Reset (kode tidak pernah dikembalikan ke client) ---
const resetCodes = new Map();

app.post('/api/forgot-password', forgotLimiter, ah(async (req, res) => {
  const email = String(req.body.email || '').trim();
  if (!email) throw new HttpError(400, 'Email wajib diisi');

  const [rows] = await getPool().query('SELECT id FROM users WHERE email = ? LIMIT 1', [email]);
  if (rows.length > 0) {
    const code = String(Math.floor(100000 + Math.random() * 900000));
    resetCodes.set(email, {
      hash: crypto.createHash('sha256').update(code).digest('hex'),
      expiresAt: Date.now() + 10 * 60 * 1000,
      attempts: 0,
    });
    if (process.env.NODE_ENV !== 'production') {
      console.log(`[RESET] Kode untuk ${email}: ${code}`);
    }
  }
  // Respons selalu sama agar tidak bisa dipakai menebak email terdaftar.
  res.json({ message: 'Jika email terdaftar, kode reset telah dikirim.' });
}));

app.post('/api/reset-password', ah(async (req, res) => {
  const { email, code, newPassword } = req.body || {};
  if (!email || !code || !newPassword) throw new HttpError(400, 'Data tidak lengkap');
  if (String(newPassword).length < 6) throw new HttpError(400, 'Password minimal 6 karakter');

  const entry = resetCodes.get(email);
  if (!entry || entry.expiresAt < Date.now() || entry.attempts >= 5) {
    resetCodes.delete(email);
    throw new HttpError(400, 'Kode tidak valid atau kedaluwarsa');
  }
  entry.attempts += 1;
  const incoming = crypto.createHash('sha256').update(String(code)).digest('hex');
  if (entry.hash !== incoming) throw new HttpError(400, 'Kode tidak valid atau kedaluwarsa');

  const hash = await bcrypt.hash(String(newPassword), 10);
  const [result] = await getPool().query('UPDATE users SET password = ? WHERE email = ?', [hash, email]);
  if (result.affectedRows === 0) throw new HttpError(404, 'Email tidak terdaftar');
  resetCodes.delete(email);
  res.json({ message: 'Password berhasil direset' });
}));

// --- User Endpoints ---
app.get('/api/users', authenticate, requireRole('admin'), ah(async (req, res) => {
  const { limit, offset } = parsePagination(req);
  const [rows] = await getPool().query(
    'SELECT id, email, nama, nim, role, kelas, points FROM users ORDER BY id ASC LIMIT ? OFFSET ?',
    [limit, offset]
  );
  res.json(rows.map(mapUser));
}));

app.post('/api/users', authenticate, requireRole('admin'), ah(async (req, res) => {
  const { email, password, nama, nim, role, kelas } = req.body || {};
  const validationError = validateRegister(req.body);
  if (validationError) throw new HttpError(400, validationError);
  if (!['admin', 'kasir', 'customer'].includes(role)) throw new HttpError(400, 'Role tidak valid');

  const [existing] = await getPool().query(
    'SELECT id FROM users WHERE email = ? OR nim = ? LIMIT 1',
    [email, nim]
  );
  if (existing.length > 0) throw new HttpError(400, 'Email atau NIM sudah terdaftar');

  const hash = await bcrypt.hash(password, 10);
  const [result] = await getPool().query(
    'INSERT INTO users (email, password, nama, nim, role, kelas) VALUES (?, ?, ?, ?, ?, ?)',
    [email, hash, nama, nim, role, kelas || null]
  );
  const [rows] = await getPool().query(
    'SELECT id, email, nama, nim, role, kelas, points FROM users WHERE id = ?',
    [result.insertId]
  );
  res.status(201).json(mapUser(rows[0]));
}));

app.put('/api/users/:id', authenticate, ah(async (req, res) => {
  const targetId = Number(req.params.id);
  const isAdmin = req.user.role === 'admin';
  const isSelf = String(req.user.id) === String(req.params.id);
  if (!isAdmin && !isSelf) throw new HttpError(403, 'Akses ditolak.');

  const pool = getPool();
  const [rows] = await pool.query('SELECT id FROM users WHERE id = ? LIMIT 1', [targetId]);
  if (rows.length === 0) throw new HttpError(404, 'Pengguna tidak ditemukan');

  const { nama, email, nim, role, kelas, password } = req.body || {};
  const fields = [];
  const values = [];
  if (nama !== undefined) { fields.push('nama = ?'); values.push(nama); }
  if (email !== undefined) { fields.push('email = ?'); values.push(email); }
  if (kelas !== undefined) { fields.push('kelas = ?'); values.push(kelas || null); }
  if (password) { fields.push('password = ?'); values.push(await bcrypt.hash(String(password), 10)); }
  if (isAdmin) {
    if (nim !== undefined) { fields.push('nim = ?'); values.push(nim); }
    if (role !== undefined) {
      if (!['admin', 'kasir', 'customer'].includes(role)) throw new HttpError(400, 'Role tidak valid');
      fields.push('role = ?');
      values.push(role);
    }
  }

  if (fields.length === 0) throw new HttpError(400, 'Tidak ada data yang diubah');
  values.push(targetId);
  try {
    await pool.query(`UPDATE users SET ${fields.join(', ')} WHERE id = ?`, values);
  } catch (error) {
    if (error.code === 'ER_DUP_ENTRY') throw new HttpError(400, 'Email atau NIM sudah dipakai');
    throw error;
  }

  const [updated] = await pool.query(
    'SELECT id, email, nama, nim, role, kelas, points FROM users WHERE id = ?',
    [targetId]
  );
  res.json(mapUser(updated[0]));
}));

app.delete('/api/users/:id', authenticate, requireRole('admin'), ah(async (req, res) => {
  if (String(req.user.id) === String(req.params.id)) {
    throw new HttpError(400, 'Tidak bisa menghapus akun sendiri');
  }
  const [result] = await getPool().query('DELETE FROM users WHERE id = ?', [req.params.id]);
  if (result.affectedRows === 0) throw new HttpError(404, 'Pengguna tidak ditemukan');
  res.json({ message: 'Pengguna dihapus' });
}));

// --- Upload Gambar (disimpan di database agar tahan redeploy) ---
const ALLOWED_MIME = { 'image/jpeg': 'jpg', 'image/png': 'png', 'image/webp': 'webp' };
const MAX_IMAGE_BYTES = 3 * 1024 * 1024;

app.get('/api/uploads/:id', ah(async (req, res) => {
  const [rows] = await getPool().query('SELECT mime, data FROM uploaded_files WHERE id = ? LIMIT 1', [req.params.id]);
  if (rows.length === 0) throw new HttpError(404, 'Gambar tidak ditemukan');
  res.set('Content-Type', rows[0].mime);
  res.set('Cache-Control', 'public, max-age=31536000, immutable');
  res.send(rows[0].data);
}));

app.post('/api/upload', authenticate, ah(async (req, res) => {
  const { data } = req.body || {};
  if (!data || typeof data !== 'string') throw new HttpError(400, 'Data gambar wajib diisi');
  const match = data.match(/^data:([^;]+);base64,(.+)$/);
  if (!match) throw new HttpError(400, 'Format data URL tidak valid');
  const mime = match[1];
  if (!ALLOWED_MIME[mime]) throw new HttpError(400, 'Tipe file tidak diizinkan (hanya JPG/PNG/WEBP)');
  const buffer = Buffer.from(match[2], 'base64');
  if (buffer.length > MAX_IMAGE_BYTES) throw new HttpError(400, 'Ukuran gambar terlalu besar (maks 3MB)');

  const id = crypto.randomBytes(16).toString('hex');
  await getPool().query('INSERT INTO uploaded_files (id, mime, data) VALUES (?, ?, ?)', [id, mime, buffer]);
  res.status(201).json({ url: `/api/uploads/${id}` });
}));

// --- Menu Endpoints ---
app.get('/api/menus', authenticate, ah(async (req, res) => {
  const { limit, offset } = parsePagination(req);
  const [rows] = await getPool().query('SELECT * FROM menus ORDER BY id ASC LIMIT ? OFFSET ?', [limit, offset]);
  res.json(rows.map(mapMenu));
}));

app.post('/api/menus', authenticate, requireRole('admin'), ah(async (req, res) => {
  const { nama, kategori, harga, deskripsi, stok, tersedia, gambar } = req.body || {};
  if (!nama || !kategori || harga === undefined) throw new HttpError(400, 'Nama, kategori, dan harga wajib diisi');
  const [result] = await getPool().query(
    'INSERT INTO menus (nama, kategori, harga, deskripsi, stok, tersedia, gambar) VALUES (?, ?, ?, ?, ?, ?, ?)',
    [nama, kategori, harga, deskripsi || null, stok || 0, tersedia === false ? 0 : 1, gambar || null]
  );
  const [rows] = await getPool().query('SELECT * FROM menus WHERE id = ?', [result.insertId]);
  res.status(201).json(mapMenu(rows[0]));
}));

app.put('/api/menus/:id', authenticate, requireRole('admin'), ah(async (req, res) => {
  const { nama, kategori, harga, deskripsi, stok, tersedia, gambar } = req.body || {};
  const fields = [];
  const values = [];
  if (nama !== undefined) { fields.push('nama = ?'); values.push(nama); }
  if (kategori !== undefined) { fields.push('kategori = ?'); values.push(kategori); }
  if (harga !== undefined) { fields.push('harga = ?'); values.push(harga); }
  if (deskripsi !== undefined) { fields.push('deskripsi = ?'); values.push(deskripsi); }
  if (stok !== undefined) { fields.push('stok = ?'); values.push(stok); }
  if (tersedia !== undefined) { fields.push('tersedia = ?'); values.push(tersedia ? 1 : 0); }
  if (gambar !== undefined) { fields.push('gambar = ?'); values.push(gambar); }
  if (fields.length === 0) throw new HttpError(400, 'Tidak ada data yang diubah');

  values.push(req.params.id);
  const [result] = await getPool().query(`UPDATE menus SET ${fields.join(', ')} WHERE id = ?`, values);
  if (result.affectedRows === 0) throw new HttpError(404, 'Menu tidak ditemukan');
  const [rows] = await getPool().query('SELECT * FROM menus WHERE id = ?', [req.params.id]);
  res.json(mapMenu(rows[0]));
}));

app.delete('/api/menus/:id', authenticate, requireRole('admin'), ah(async (req, res) => {
  const [result] = await getPool().query('DELETE FROM menus WHERE id = ?', [req.params.id]);
  if (result.affectedRows === 0) throw new HttpError(404, 'Menu tidak ditemukan');
  res.json({ message: 'Menu dihapus' });
}));

// --- Order Endpoints ---
app.post('/api/orders', authenticate, requireRole('customer'), ah(async (req, res) => {
  const settings = await getSettingsMap();
  if (settings.tokoBuka === false) throw new HttpError(400, 'Kantin sedang tutup.');

  const rawItems = Array.isArray(req.body.items) ? req.body.items : [];
  const aggregated = new Map();
  for (const item of rawItems) {
    const menuId = Number(item.menuId);
    const qty = Number(item.qty);
    if (!Number.isInteger(menuId) || !Number.isInteger(qty) || qty <= 0) {
      throw new HttpError(400, 'Item pesanan tidak valid');
    }
    aggregated.set(menuId, (aggregated.get(menuId) || 0) + qty);
  }
  if (aggregated.size === 0) throw new HttpError(400, 'Pesanan minimal berisi 1 item');

  const paymentMethod = req.body.paymentMethod === 'Tunai' ? 'Tunai' : (req.body.paymentMethod || 'Tunai');
  const buktiBayarUrl = req.body.buktiBayarUrl || null;
  if (paymentMethod !== 'Tunai' && !buktiBayarUrl) throw new HttpError(400, 'Bukti bayar wajib diunggah');

  const pool = getPool();
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();

    const [userRows] = await conn.query('SELECT * FROM users WHERE id = ? FOR UPDATE', [req.user.id]);
    if (userRows.length === 0) throw new HttpError(401, 'Pengguna tidak ditemukan');
    const user = userRows[0];

    const items = [];
    let subtotal = 0;
    for (const [menuId, qty] of aggregated) {
      const [menuRows] = await conn.query('SELECT * FROM menus WHERE id = ? FOR UPDATE', [menuId]);
      if (menuRows.length === 0) throw new HttpError(404, `Menu ${menuId} tidak ditemukan`);
      const menu = menuRows[0];
      if (!toBool(menu.tersedia) || Number(menu.stok) < qty) {
        throw new HttpError(400, `Stok ${menu.nama} tidak mencukupi`);
      }
      items.push({
        menuId: String(menu.id),
        nama: menu.nama,
        harga: Number(menu.harga),
        qty,
      });
      subtotal += Number(menu.harga) * qty;
    }

    let voucher = null;
    let voucherDiscount = 0;
    const voucherKode = req.body.voucherKode ? String(req.body.voucherKode).trim() : null;
    if (voucherKode) {
      const [vRows] = await conn.query('SELECT * FROM vouchers WHERE kode = ? LIMIT 1 FOR UPDATE', [voucherKode]);
      if (vRows.length === 0) throw new HttpError(400, 'Voucher tidak ditemukan');
      voucher = vRows[0];
      voucherDiscount = computeVoucherDiscount(voucher, subtotal);
      if (voucherDiscount <= 0) throw new HttpError(400, 'Voucher tidak berlaku untuk belanja ini');
      const [usage] = await conn.query(
        'SELECT id FROM voucher_usages WHERE voucherId = ? AND userId = ? LIMIT 1',
        [voucher.id, req.user.id]
      );
      if (usage.length > 0) throw new HttpError(400, 'Voucher sudah pernah kamu pakai');
    }

    let pointsUsed = 0;
    let pointsDiscount = 0;
    if (req.body.usePoints === true) {
      const redemption = computePointsRedemption(user.points, subtotal - voucherDiscount);
      pointsUsed = redemption.pointsUsed;
      pointsDiscount = redemption.discount;
    }

    const total = Math.max(0, subtotal - voucherDiscount - pointsDiscount);
    const status = paymentMethod === 'Tunai' ? 'menunggu' : 'verifikasi';

    const [result] = await conn.query(
      `INSERT INTO orders
        (nomor, userId, customerNama, nim, username, kelas, items, subtotal, diskonVoucher,
         diskonPoin, poinDipakai, voucherKode, totalHarga, status, catatan, paymentMethod,
         buktiBayarUrl, pointsAwarded, stockApplied)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, 1)`,
      [
        null, String(req.user.id), user.nama, user.nim, user.email, user.kelas,
        JSON.stringify(items), subtotal, voucherDiscount, pointsDiscount, pointsUsed,
        voucherKode, total, status, req.body.catatan || null, paymentMethod, buktiBayarUrl,
      ]
    );
    const orderId = result.insertId;
    const yy = String(new Date().getFullYear() % 100).padStart(2, '0');
    const nomor = `NU-${yy}${String(orderId).padStart(3, '0')}`;
    await conn.query('UPDATE orders SET nomor = ? WHERE id = ?', [nomor, orderId]);

    for (const [menuId, qty] of aggregated) {
      await conn.query('UPDATE menus SET stok = GREATEST(stok - ?, 0) WHERE id = ?', [qty, menuId]);
      await conn.query('UPDATE menus SET tersedia = IF(stok > 0, 1, 0) WHERE id = ?', [menuId]);
    }

    if (voucher) {
      await conn.query(
        'INSERT INTO voucher_usages (voucherId, userId, orderId) VALUES (?, ?, ?)',
        [voucher.id, req.user.id, orderId]
      );
      await conn.query('UPDATE vouchers SET usedCount = usedCount + 1 WHERE id = ?', [voucher.id]);
    }

    if (pointsUsed > 0) {
      const [pointsResult] = await conn.query(
        'UPDATE users SET points = points - ? WHERE id = ? AND points >= ?',
        [pointsUsed, req.user.id, pointsUsed]
      );
      if (pointsResult.affectedRows === 0) throw new HttpError(400, 'Poin tidak mencukupi');
    }

    const [orderRows] = await conn.query('SELECT * FROM orders WHERE id = ?', [orderId]);
    await conn.commit();
    const order = mapOrder(orderRows[0]);
    res.status(201).json({ order });
    // Beri tahu kasir/admin (dan customer) bahwa ada pesanan baru, real-time.
    broadcastOrder(order);
  } catch (error) {
    await conn.rollback();
    throw error;
  } finally {
    conn.release();
  }
}));

app.get('/api/orders', authenticate, ah(async (req, res) => {
  const { limit, offset } = parsePagination(req);
  const staff = req.user.role === 'admin' || req.user.role === 'kasir';
  const [rows] = staff
    ? await getPool().query('SELECT * FROM orders ORDER BY id DESC LIMIT ? OFFSET ?', [limit, offset])
    : await getPool().query(
        'SELECT * FROM orders WHERE userId = ? ORDER BY id DESC LIMIT ? OFFSET ?',
        [String(req.user.id), limit, offset]
      );
  res.json(rows.map(mapOrder));
}));

app.get('/api/orders/user/:userId', authenticate, ah(async (req, res) => {
  const staff = req.user.role === 'admin' || req.user.role === 'kasir';
  if (!staff && String(req.user.id) !== String(req.params.userId)) throw new HttpError(403, 'Akses ditolak.');
  const { limit, offset } = parsePagination(req);
  const [rows] = await getPool().query(
    'SELECT * FROM orders WHERE userId = ? ORDER BY id DESC LIMIT ? OFFSET ?',
    [String(req.params.userId), limit, offset]
  );
  res.json(rows.map(mapOrder));
}));

app.put('/api/orders/:id/status', authenticate, ah(async (req, res) => {
  const next = String(req.body.status || '');
  const allowed = ['menunggu', 'verifikasi', 'diproses', 'siapDiambil', 'selesai', 'dibatalkan'];
  if (!allowed.includes(next)) throw new HttpError(400, 'Status tidak valid');

  const pool = getPool();
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const [rows] = await conn.query('SELECT * FROM orders WHERE id = ? FOR UPDATE', [req.params.id]);
    if (rows.length === 0) throw new HttpError(404, 'Pesanan tidak ditemukan');
    const order = rows[0];

    const staff = req.user.role === 'admin' || req.user.role === 'kasir';
    const owner = String(order.userId) === String(req.user.id);
    if (!staff && !owner) throw new HttpError(403, 'Akses ditolak.');

    if (!staff) {
      if (next !== 'dibatalkan') throw new HttpError(403, 'Customer hanya boleh membatalkan pesanan');
      if (!canCancel(order.status)) throw new HttpError(400, 'Pesanan tidak bisa dibatalkan lagi');
    } else if (next === 'dibatalkan') {
      if (!canCancel(order.status)) throw new HttpError(400, 'Pesanan tidak bisa dibatalkan lagi');
    } else if (!canTransition(order.status, next)) {
      throw new HttpError(400, `Status harus berurutan dari ${order.status}`);
    }

    if (next === 'dibatalkan') {
      if (toBool(order.stockApplied)) {
        let items = [];
        try { items = order.items ? JSON.parse(order.items) : []; } catch (_) { items = []; }
        for (const item of items) {
          const menuId = Number(item.menuId);
          const qty = Number(item.qty) || 0;
          if (menuId && qty > 0) {
            await conn.query('UPDATE menus SET stok = stok + ? WHERE id = ?', [qty, menuId]);
            await conn.query('UPDATE menus SET tersedia = IF(stok > 0, 1, 0) WHERE id = ?', [menuId]);
          }
        }
      }

      const pointsUsed = Number(order.poinDipakai) || 0;
      if (pointsUsed > 0) {
        await conn.query('UPDATE users SET points = points + ? WHERE id = ?', [pointsUsed, order.userId]);
      }
      if (order.voucherKode) {
        const [usage] = await conn.query(
          'SELECT voucherId FROM voucher_usages WHERE orderId = ? LIMIT 1',
          [order.id]
        );
        if (usage.length > 0) {
          await conn.query('DELETE FROM voucher_usages WHERE orderId = ?', [order.id]);
          await conn.query(
            'UPDATE vouchers SET usedCount = GREATEST(usedCount - 1, 0) WHERE id = ?',
            [usage[0].voucherId]
          );
        }
      }
      await conn.query('UPDATE orders SET status = ?, stockApplied = 0 WHERE id = ?', [next, order.id]);
    } else {
      let pointsAwarded = toBool(order.pointsAwarded);
      if (next === 'selesai' && !pointsAwarded) {
        const points = pointsForTotal(order.totalHarga);
        if (points > 0) {
          await conn.query('UPDATE users SET points = points + ? WHERE id = ?', [points, order.userId]);
        }
        await conn.query('UPDATE orders SET status = ?, pointsAwarded = 1 WHERE id = ?', [next, order.id]);
        pointsAwarded = true;
      } else {
        await conn.query('UPDATE orders SET status = ? WHERE id = ?', [next, order.id]);
      }
      void pointsAwarded;
    }

    const [updatedRows] = await conn.query('SELECT * FROM orders WHERE id = ?', [order.id]);
    await conn.commit();
    const updated = mapOrder(updatedRows[0]);
    broadcastOrder(updated);
    res.json({ order: updated });
  } catch (error) {
    await conn.rollback();
    throw error;
  } finally {
    conn.release();
  }
}));

// --- Chat Endpoints ---
async function ensureOrderAccess(pesananId, user) {
  const [rows] = await getPool().query('SELECT userId FROM orders WHERE id = ? LIMIT 1', [pesananId]);
  if (rows.length === 0) throw new HttpError(404, 'Pesanan tidak ditemukan');
  const owner = String(rows[0].userId);
  if (user.role !== 'admin' && user.role !== 'kasir' && owner !== String(user.id)) {
    throw new HttpError(403, 'Akses ditolak.');
  }
  return owner;
}

app.get('/api/chats', authenticate, ah(async (req, res) => {
  const { limit, offset } = parsePagination(req);
  const staff = req.user.role === 'admin' || req.user.role === 'kasir';
  const [rows] = staff
    ? await getPool().query('SELECT * FROM chats ORDER BY createdAt ASC LIMIT ? OFFSET ?', [limit, offset])
    : await getPool().query(
        `SELECT c.* FROM chats c
         JOIN orders o ON o.id = c.pesananId
         WHERE o.userId = ? ORDER BY c.createdAt ASC LIMIT ? OFFSET ?`,
        [String(req.user.id), limit, offset]
      );
  res.json(rows.map(mapChat));
}));

app.get('/api/chats/user/:userId', authenticate, ah(async (req, res) => {
  const staff = req.user.role === 'admin' || req.user.role === 'kasir';
  if (!staff && String(req.user.id) !== String(req.params.userId)) throw new HttpError(403, 'Akses ditolak.');
  const { limit, offset } = parsePagination(req);
  const [rows] = await getPool().query(
    `SELECT c.* FROM chats c
     JOIN orders o ON o.id = c.pesananId
     WHERE o.userId = ? ORDER BY c.createdAt ASC LIMIT ? OFFSET ?`,
    [String(req.params.userId), limit, offset]
  );
  res.json(rows.map(mapChat));
}));

app.post('/api/chats', authenticate, ah(async (req, res) => {
  const { pesananId, text } = req.body || {};
  if (!pesananId || !text || !String(text).trim()) throw new HttpError(400, 'Data chat tidak lengkap');
  const owner = await ensureOrderAccess(pesananId, req.user);

  const id = crypto.randomUUID();
  await getPool().query(
    'INSERT INTO chats (id, pesananId, senderId, senderNama, senderRole, text, readByReceiver) VALUES (?, ?, ?, ?, ?, ?, 0)',
    [id, String(pesananId), String(req.user.id), req.user.nama, req.user.role, String(text).trim()]
  );
  const chat = {
    id,
    pesananId: String(pesananId),
    senderId: String(req.user.id),
    senderNama: req.user.nama,
    senderRole: req.user.role,
    text: String(text).trim(),
    readByReceiver: false,
    createdAt: new Date(),
  };
  io.to(`order:${pesananId}`).emit('chat:new', chat);
  io.to(`user:${owner}`).emit('chat:new', chat);
  io.to('staff').emit('chat:new', chat);
  res.status(201).json(chat);
}));

app.put('/api/chats/read', authenticate, ah(async (req, res) => {
  const { pesananId } = req.body || {};
  if (!pesananId) throw new HttpError(400, 'Data tidak lengkap');
  await ensureOrderAccess(pesananId, req.user);
  const [result] = await getPool().query(
    'UPDATE chats SET readByReceiver = 1 WHERE pesananId = ? AND senderId <> ?',
    [String(pesananId), String(req.user.id)]
  );
  io.to(`order:${pesananId}`).emit('chat:read', { pesananId: String(pesananId), senderId: String(req.user.id) });
  res.json({ message: 'Ditandai sudah dibaca', affected: result.affectedRows });
}));

// --- Review Endpoints ---
app.get('/api/reviews/:menuId', authenticate, ah(async (req, res) => {
  const { limit, offset } = parsePagination(req, 50);
  const [rows] = await getPool().query(
    'SELECT * FROM reviews WHERE menuId = ? ORDER BY createdAt DESC LIMIT ? OFFSET ?',
    [req.params.menuId, limit, offset]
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
}));

app.post('/api/reviews', authenticate, requireRole('customer'), ah(async (req, res) => {
  const menuId = Number(req.body.menuId);
  const rating = Number(req.body.rating);
  if (!menuId || !rating) throw new HttpError(400, 'Data tidak lengkap');
  if (!Number.isInteger(rating) || rating < 1 || rating > 5) throw new HttpError(400, 'Rating harus 1-5');
  const comment = String(req.body.comment || '').trim();

  const pool = getPool();
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const [result] = await conn.query(
      'INSERT INTO reviews (menuId, userId, userName, rating, comment) VALUES (?, ?, ?, ?, ?)',
      [String(menuId), String(req.user.id), req.user.nama, rating, comment || null]
    );
    const [[agg]] = await conn.query(
      'SELECT AVG(rating) AS avg, COUNT(*) AS cnt FROM reviews WHERE menuId = ?',
      [String(menuId)]
    );
    await conn.query(
      'UPDATE menus SET rating = ?, ratingCount = ? WHERE id = ?',
      [Number(agg.avg) || 0, Number(agg.cnt) || 0, menuId]
    );
    await conn.commit();
    res.status(201).json({ id: result.insertId, menuId: String(menuId), rating, comment });
  } catch (error) {
    await conn.rollback();
    throw error;
  } finally {
    conn.release();
  }
}));

// --- Voucher Endpoints ---
app.get('/api/vouchers', authenticate, ah(async (req, res) => {
  const staff = req.user.role === 'admin' || req.user.role === 'kasir';
  const [rows] = staff
    ? await getPool().query('SELECT * FROM vouchers ORDER BY createdAt DESC')
    : await getPool().query('SELECT * FROM vouchers WHERE aktif = 1 AND (berlakuHingga IS NULL OR berlakuHingga >= NOW()) ORDER BY createdAt DESC');
  res.json(rows.map(mapVoucher));
}));

app.post('/api/vouchers', authenticate, requireRole('admin'), ah(async (req, res) => {
  const { kode, nama, diskonPersen, diskonNominal, minBelanja, aktif, berlakuHingga } = req.body || {};
  if (!kode || !nama) throw new HttpError(400, 'Kode & nama wajib diisi');
  try {
    const [result] = await getPool().query(
      'INSERT INTO vouchers (kode, nama, diskonPersen, diskonNominal, minBelanja, aktif, berlakuHingga) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [String(kode).toUpperCase(), nama, diskonPersen || 0, diskonNominal || null, minBelanja || 0, aktif === false ? 0 : 1, berlakuHingga || null]
    );
    const [rows] = await getPool().query('SELECT * FROM vouchers WHERE id = ?', [result.insertId]);
    res.status(201).json(mapVoucher(rows[0]));
  } catch (error) {
    if (error.code === 'ER_DUP_ENTRY') throw new HttpError(400, 'Kode voucher sudah ada');
    throw error;
  }
}));

app.put('/api/vouchers/:id', authenticate, requireRole('admin'), ah(async (req, res) => {
  const { kode, nama, diskonPersen, diskonNominal, minBelanja, aktif, berlakuHingga } = req.body || {};
  const fields = [];
  const values = [];
  if (kode !== undefined) { fields.push('kode = ?'); values.push(String(kode).toUpperCase()); }
  if (nama !== undefined) { fields.push('nama = ?'); values.push(nama); }
  if (diskonPersen !== undefined) { fields.push('diskonPersen = ?'); values.push(diskonPersen || 0); }
  if (diskonNominal !== undefined) { fields.push('diskonNominal = ?'); values.push(diskonNominal || null); }
  if (minBelanja !== undefined) { fields.push('minBelanja = ?'); values.push(minBelanja || 0); }
  if (aktif !== undefined) { fields.push('aktif = ?'); values.push(aktif ? 1 : 0); }
  if (berlakuHingga !== undefined) { fields.push('berlakuHingga = ?'); values.push(berlakuHingga || null); }
  if (fields.length === 0) throw new HttpError(400, 'Tidak ada data yang diubah');

  values.push(req.params.id);
  try {
    const [result] = await getPool().query(`UPDATE vouchers SET ${fields.join(', ')} WHERE id = ?`, values);
    if (result.affectedRows === 0) throw new HttpError(404, 'Voucher tidak ditemukan');
  } catch (error) {
    if (error.code === 'ER_DUP_ENTRY') throw new HttpError(400, 'Kode voucher sudah ada');
    throw error;
  }
  const [rows] = await getPool().query('SELECT * FROM vouchers WHERE id = ?', [req.params.id]);
  res.json(mapVoucher(rows[0]));
}));

app.post('/api/vouchers/apply', authenticate, ah(async (req, res) => {
  const kode = String(req.body.kode || '').trim();
  const total = Number(req.body.total) || 0;
  if (!kode) throw new HttpError(400, 'Kode voucher wajib diisi');
  const [rows] = await getPool().query('SELECT * FROM vouchers WHERE kode = ? LIMIT 1', [kode.toUpperCase()]);
  if (rows.length === 0) throw new HttpError(404, 'Voucher tidak ditemukan');
  const v = rows[0];
  if (!toBool(v.aktif)) throw new HttpError(400, 'Voucher tidak aktif');
  if (v.berlakuHingga && new Date(v.berlakuHingga) < new Date()) throw new HttpError(400, 'Voucher sudah kadaluarsa');
  if (total < (Number(v.minBelanja) || 0)) throw new HttpError(400, `Minimal belanja ${v.minBelanja}`);
  const diskon = computeVoucherDiscount(v, total);
  if (diskon <= 0) throw new HttpError(400, 'Voucher tidak berlaku untuk belanja ini');
  res.json({
    kode: v.kode,
    nama: v.nama,
    diskon,
    totalSetelahDiskon: Math.max(0, total - diskon),
  });
}));

app.delete('/api/vouchers/:id', authenticate, requireRole('admin'), ah(async (req, res) => {
  const [result] = await getPool().query('DELETE FROM vouchers WHERE id = ?', [req.params.id]);
  if (result.affectedRows === 0) throw new HttpError(404, 'Voucher tidak ditemukan');
  res.json({ message: 'Voucher dihapus' });
}));

// --- Settings Endpoints ---
app.get('/api/settings', authenticate, ah(async (_req, res) => {
  res.json(await getSettingsMap());
}));

app.put('/api/settings', authenticate, requireRole('admin'), ah(async (req, res) => {
  const body = req.body || {};
  const allowed = ['tokoBuka', 'jamBuka', 'jamTutup', 'namaKantin', 'alamatKantin', 'deskripsiKantin', 'tampilMenuHabis'];
  const updates = [];
  for (const key of allowed) {
    if (!(key in body)) continue;
    let value;
    if (key === 'tokoBuka' || key === 'tampilMenuHabis') {
      value = body[key] === true || body[key] === 'true' ? 'true' : 'false';
    } else if (key === 'jamBuka' || key === 'jamTutup') {
      value = String(body[key] || '').trim();
      if (!/^([01]\d|2[0-3]):[0-5]\d$/.test(value)) throw new HttpError(400, 'Format jam harus HH:MM');
    } else {
      value = String(body[key] ?? '').trim();
    }
    updates.push([key, value]);
  }
  if (updates.length === 0) throw new HttpError(400, 'Tidak ada pengaturan yang diubah');
  for (const [key, value] of updates) {
    await getPool().query(
      'INSERT INTO settings (`key`, `value`) VALUES (?, ?) ON DUPLICATE KEY UPDATE `value` = VALUES(`value`)',
      [key, value]
    );
  }
  res.json(await getSettingsMap());
}));

// --- 404 & error handler ---
app.use((_req, res) => {
  res.status(404).json({ message: 'Endpoint tidak ditemukan' });
});

app.use((error, _req, res, _next) => {
  const status = Number(error.status) || 500;
  if (status >= 500) console.error(error);
  res.status(status).json({
    message: status >= 500 ? 'Server error' : (error.message || 'Permintaan gagal'),
  });
});

if (process.env.NODE_ENV === 'production' && !process.env.AUTH_SECRET) {
  console.error('[FATAL] AUTH_SECRET wajib diisi saat NODE_ENV=production.');
  process.exit(1);
}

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
