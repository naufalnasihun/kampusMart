const mysql = require('mysql2/promise');
const bcrypt = require('bcryptjs');

/// Parse connection string `mysql://user:pass@host:port/dbname` bila tersedia
/// (Railway menyediakan `MYSQL_URL` atau `DATABASE_URL` untuk service MySQL).
function parseDbUrl(url) {
  try {
    const u = new URL(url);
    return {
      host: u.hostname,
      port: Number(u.port) || 3306,
      user: decodeURIComponent(u.username),
      password: decodeURIComponent(u.password),
      database: u.pathname.replace(/^\//, ''),
    };
  } catch (_) {
    return null;
  }
}

const fromUrl = process.env.MYSQL_URL
  ? parseDbUrl(process.env.MYSQL_URL)
  : process.env.DATABASE_URL
    ? parseDbUrl(process.env.DATABASE_URL)
    : null;

const DB = fromUrl || {
  host: process.env.DB_HOST || '127.0.0.1',
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'nongkrongin',
};

let pool;

async function initDb() {
  const conn = await mysql.createConnection({
    host: DB.host,
    port: DB.port,
    user: DB.user,
    password: DB.password,
  });
  await conn.query(
    `CREATE DATABASE IF NOT EXISTS \`${DB.database}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`
  );
  await conn.end();

  pool = mysql.createPool({
    ...DB,
    waitForConnections: true,
    connectionLimit: 10,
    charset: 'utf8mb4',
  });

  await createTables(pool);
  await migrate(pool);
  await seed(pool);
  return pool;
}

function getPool() {
  return pool;
}

async function tryQuery(p, sql, params = []) {
  try {
    await p.query(sql, params);
  } catch (_) {
    // Migrasi idempoten: kolom/index yang sudah ada diabaikan.
  }
}

async function createTables(p) {
  await p.query(`
    CREATE TABLE IF NOT EXISTS users (
      id INT AUTO_INCREMENT PRIMARY KEY,
      email VARCHAR(150) NOT NULL UNIQUE,
      password VARCHAR(255) NOT NULL,
      nama VARCHAR(150) NOT NULL,
      nim VARCHAR(50) NOT NULL UNIQUE,
      role VARCHAR(20) NOT NULL DEFAULT 'customer',
      kelas VARCHAR(50) NULL,
      points INT NOT NULL DEFAULT 0,
      createdAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      updatedAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
    ) ENGINE=InnoDB;
  `);

  await p.query(`
    CREATE TABLE IF NOT EXISTS menus (
      id INT AUTO_INCREMENT PRIMARY KEY,
      nama VARCHAR(150) NOT NULL,
      kategori VARCHAR(50) NOT NULL,
      harga INT NOT NULL,
      deskripsi TEXT NULL,
      stok INT NOT NULL DEFAULT 0,
      tersedia TINYINT(1) NOT NULL DEFAULT 1,
      gambar TEXT NULL,
      rating DOUBLE NOT NULL DEFAULT 0,
      ratingCount INT NOT NULL DEFAULT 0,
      createdAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      updatedAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
    ) ENGINE=InnoDB;
  `);

  await p.query(`
    CREATE TABLE IF NOT EXISTS orders (
      id INT AUTO_INCREMENT PRIMARY KEY,
      nomor VARCHAR(50) NULL,
      userId VARCHAR(50) NOT NULL,
      customerNama VARCHAR(150) NULL,
      nim VARCHAR(50) NULL,
      username VARCHAR(150) NULL,
      kelas VARCHAR(50) NULL,
      items TEXT NULL,
      subtotal INT NOT NULL DEFAULT 0,
      diskonVoucher INT NOT NULL DEFAULT 0,
      diskonPoin INT NOT NULL DEFAULT 0,
      poinDipakai INT NOT NULL DEFAULT 0,
      voucherKode VARCHAR(50) NULL,
      totalHarga INT NOT NULL DEFAULT 0,
      status VARCHAR(20) NOT NULL DEFAULT 'menunggu',
      catatan TEXT NULL,
      paymentMethod VARCHAR(50) DEFAULT 'Tunai',
      buktiBayarUrl TEXT NULL,
      pointsAwarded TINYINT(1) NOT NULL DEFAULT 0,
      stockApplied TINYINT(1) NOT NULL DEFAULT 0,
      createdAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      updatedAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
    ) ENGINE=InnoDB;
  `);

  await p.query(`
    CREATE TABLE IF NOT EXISTS chats (
      id VARCHAR(50) PRIMARY KEY,
      pesananId VARCHAR(50) NOT NULL,
      senderId VARCHAR(50) NOT NULL,
      senderNama VARCHAR(150) NULL,
      senderRole VARCHAR(20) NULL,
      text TEXT NULL,
      readByReceiver TINYINT(1) NOT NULL DEFAULT 0,
      createdAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    ) ENGINE=InnoDB;
  `);

  await p.query(`
    CREATE TABLE IF NOT EXISTS reviews (
      id INT AUTO_INCREMENT PRIMARY KEY,
      menuId VARCHAR(50) NOT NULL,
      userId VARCHAR(50) NOT NULL,
      userName VARCHAR(150) NULL,
      rating INT NOT NULL DEFAULT 5,
      comment TEXT NULL,
      createdAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    ) ENGINE=InnoDB;
  `);

  await p.query(`
    CREATE TABLE IF NOT EXISTS vouchers (
      id INT AUTO_INCREMENT PRIMARY KEY,
      kode VARCHAR(50) NOT NULL UNIQUE,
      nama VARCHAR(150) NOT NULL,
      diskonPersen INT NOT NULL DEFAULT 0,
      diskonNominal INT NULL,
      minBelanja INT NOT NULL DEFAULT 0,
      aktif TINYINT(1) NOT NULL DEFAULT 1,
      berlakuHingga DATETIME NULL,
      usedCount INT NOT NULL DEFAULT 0,
      createdAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    ) ENGINE=InnoDB;
  `);

  await p.query(`
    CREATE TABLE IF NOT EXISTS voucher_usages (
      id INT AUTO_INCREMENT PRIMARY KEY,
      voucherId INT NOT NULL,
      userId INT NOT NULL,
      orderId INT NULL,
      createdAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      UNIQUE KEY uq_voucher_user (voucherId, userId),
      KEY idx_usage_order (orderId),
      CONSTRAINT fk_usage_voucher FOREIGN KEY (voucherId) REFERENCES vouchers(id) ON DELETE CASCADE,
      CONSTRAINT fk_usage_user FOREIGN KEY (userId) REFERENCES users(id) ON DELETE CASCADE,
      CONSTRAINT fk_usage_order FOREIGN KEY (orderId) REFERENCES orders(id) ON DELETE SET NULL
    ) ENGINE=InnoDB;
  `);

  await p.query(`
    CREATE TABLE IF NOT EXISTS settings (
      \`key\` VARCHAR(64) PRIMARY KEY,
      \`value\` TEXT NULL
    ) ENGINE=InnoDB;
  `);

  await p.query(`
    CREATE TABLE IF NOT EXISTS uploaded_files (
      id VARCHAR(64) PRIMARY KEY,
      mime VARCHAR(64) NOT NULL,
      data LONGBLOB NOT NULL,
      createdAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    ) ENGINE=InnoDB;
  `);
}

async function migrate(p) {
  // Kolom baru untuk database lama.
  await tryQuery(p, "ALTER TABLE orders ADD COLUMN subtotal INT NOT NULL DEFAULT 0");
  await tryQuery(p, "ALTER TABLE orders ADD COLUMN diskonVoucher INT NOT NULL DEFAULT 0");
  await tryQuery(p, "ALTER TABLE orders ADD COLUMN diskonPoin INT NOT NULL DEFAULT 0");
  await tryQuery(p, "ALTER TABLE orders ADD COLUMN poinDipakai INT NOT NULL DEFAULT 0");
  await tryQuery(p, "ALTER TABLE orders ADD COLUMN voucherKode VARCHAR(50) NULL");
  await tryQuery(p, "ALTER TABLE orders ADD COLUMN pointsAwarded TINYINT(1) NOT NULL DEFAULT 0");
  await tryQuery(p, "ALTER TABLE orders ADD COLUMN stockApplied TINYINT(1) NOT NULL DEFAULT 0");
  await tryQuery(p, "ALTER TABLE orders ADD COLUMN buktiBayarUrl TEXT NULL");
  await tryQuery(p, "ALTER TABLE vouchers ADD COLUMN usedCount INT NOT NULL DEFAULT 0");
  await tryQuery(p, "ALTER TABLE users ADD COLUMN points INT NOT NULL DEFAULT 0");
  await tryQuery(p, "ALTER TABLE menus ADD COLUMN rating DOUBLE NOT NULL DEFAULT 0");
  await tryQuery(p, "ALTER TABLE menus ADD COLUMN ratingCount INT NOT NULL DEFAULT 0");
  await tryQuery(p, "ALTER TABLE menus MODIFY COLUMN gambar TEXT NULL");

  // Index untuk query yang sering dipakai.
  await tryQuery(p, "CREATE INDEX idx_orders_user ON orders (userId)");
  await tryQuery(p, "CREATE INDEX idx_orders_status ON orders (status)");
  await tryQuery(p, "CREATE INDEX idx_chats_order ON chats (pesananId)");
  await tryQuery(p, "CREATE INDEX idx_chats_sender ON chats (senderId)");
  await tryQuery(p, "CREATE INDEX idx_reviews_menu ON reviews (menuId)");
  await tryQuery(p, "CREATE INDEX idx_menus_kategori ON menus (kategori)");
}

/// Buat akun jika belum ada (berdasarkan email atau NIM). Bila akun sudah ada
/// tetapi email/password-nya tidak cocok, akun diselaraskan agar bisa login.
async function ensureAccount(p, email, plain, nama, nim, role) {
  const hash = await bcrypt.hash(plain, 10);

  // 1. Akun dengan email ini sudah ada: pastikan password & role benar.
  const [byEmail] = await p.query('SELECT id, password FROM users WHERE email = ? LIMIT 1', [email]);
  if (byEmail.length > 0) {
    const cocok = await bcrypt.compare(plain, byEmail[0].password);
    if (!cocok) {
      await p.query('UPDATE users SET password = ?, role = ? WHERE id = ?', [hash, role, byEmail[0].id]);
      console.log(`[SEED] Password akun ${role} diselaraskan: ${email}`);
    }
    return;
  }

  // 2. Email belum terdaftar, tetapi NIM sudah dipakai akun lain (mis. akun lama
  //    dengan email berbeda). Selaraskan email, password, nama, dan role-nya.
  const [byNim] = await p.query('SELECT id FROM users WHERE nim = ? LIMIT 1', [nim]);
  if (byNim.length > 0) {
    await p.query(
      'UPDATE users SET email = ?, password = ?, nama = ?, role = ? WHERE id = ?',
      [email, hash, nama, role, byNim[0].id]
    );
    console.log(`[SEED] Akun ${role} diselaraskan: ${email}`);
    return;
  }

  // 3. Belum ada sama sekali: buat akun baru.
  await p.query(
    'INSERT INTO users (email, password, nama, nim, role, kelas) VALUES (?, ?, ?, ?, ?, NULL)',
    [email, hash, nama, nim, role]
  );
  console.log(`[SEED] Akun ${role} dibuat: ${email}`);
}

async function seed(p) {
  const [[userCount]] = await p.query('SELECT COUNT(*) AS total FROM users');
  if (userCount.total === 0) {
    const adminEmail = process.env.ADMIN_EMAIL;
    const adminPassword = process.env.ADMIN_PASSWORD;
    const demoAllowed = process.env.NODE_ENV !== 'production' || process.env.SEED_DEMO_DATA === 'true';

    const initialUsers = [];
    if (adminEmail && adminPassword) {
      initialUsers.push([adminEmail, adminPassword, process.env.ADMIN_NAMA || 'Administrator', process.env.ADMIN_NIM || 'ADM001', 'admin', null]);
    } else if (demoAllowed) {
      initialUsers.push(
        ['admin@unhasy.ac.id', 'admin123', 'Admin UNHASY', 'ADM001', 'admin', null],
        ['kasir@unhasy.ac.id', 'kasir123', 'Kasir Kantin', 'KSR001', 'kasir', null],
        ['210701001', 'budi123', 'Budi Mahasiswa', '210701001', 'customer', 'TI-3A'],
        ['210701015', 'sari123', 'Sari Wulandari', '210701015', 'customer', 'SI-2B'],
      );
      console.warn('[SEED] Akun demo dibuat. Jangan pakai di production!');
    } else {
      console.warn('[SEED] Tidak ada user. Set ADMIN_EMAIL + ADMIN_PASSWORD untuk membuat admin pertama.');
    }

    for (const [email, plain, nama, nim, role, kelas] of initialUsers) {
      const hash = await bcrypt.hash(plain, 10);
      await p.query(
        'INSERT INTO users (email, password, nama, nim, role, kelas) VALUES (?, ?, ?, ?, ?, ?)',
        [email, hash, nama, nim, role, kelas]
      );
    }
    if (initialUsers.length > 0) console.log(`Initial users seeded (${initialUsers.length})`);
  }

  // Pastikan akun kasir & admin selalu tersedia agar dapat login (idempoten).
  // Dibuat hanya jika belum ada, sehingga aman dijalankan berulang kali.
  await ensureAccount(p, 'admin@unhasy.ac.id', 'admin123', 'Admin UNHASY', 'ADM001', 'admin');
  await ensureAccount(p, 'kasir@unhasy.ac.id', 'kasir123', 'Kasir Kantin', 'KSR001', 'kasir');

  const menuImages = {
    'Ayam Geprek': 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image?prompt=Indonesian%20ayam%20geprek%20crispy%20fried%20chicken%20with%20spicy%20sambal%20food%20photography&image_size=square',
    'Es Teh Manis': 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image?prompt=Indonesian%20iced%20sweet%20tea%20es%20teh%20manis%20in%20a%20glass%20with%20ice%20food%20photography&image_size=square',
    'Nasi Goreng': 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image?prompt=Indonesian%20nasi%20goreng%20fried%20rice%20with%20fried%20egg%20food%20photography&image_size=square',
  };
  const [[menuCount]] = await p.query('SELECT COUNT(*) AS total FROM menus');
  if (menuCount.total === 0) {
    const initialMenus = [
      ['Ayam Geprek', 'Makanan', 15000, 'Ayam goreng tepung dengan sambal korek', 50, 1, menuImages['Ayam Geprek']],
      ['Es Teh Manis', 'Minuman', 5000, 'Teh segar dengan gula asli', 100, 1, menuImages['Es Teh Manis']],
      ['Nasi Goreng', 'Makanan', 12000, 'Nasi goreng spesial telur', 30, 1, menuImages['Nasi Goreng']],
    ];
    for (const menu of initialMenus) {
      await p.query(
        'INSERT INTO menus (nama, kategori, harga, deskripsi, stok, tersedia, gambar) VALUES (?, ?, ?, ?, ?, ?, ?)',
        menu
      );
    }
    console.log('Initial menus seeded');
  } else {
    for (const [nama, gambar] of Object.entries(menuImages)) {
      await p.query("UPDATE menus SET gambar = ? WHERE nama = ? AND (gambar IS NULL OR gambar = '')", [gambar, nama]);
    }
  }

  const defaults = {
    tokoBuka: 'true',
    jamBuka: '06:00',
    jamTutup: '22:00',
    namaKantin: 'Nongkrongin Univ',
    alamatKantin: 'Jl. Adisucipto No. 1, Kampus UNHASY',
    deskripsiKantin: 'Kantin kampus yang menyediakan makanan dan minuman segar untuk mahasiswa.',
    tampilMenuHabis: 'false',
  };
  for (const [key, value] of Object.entries(defaults)) {
    await p.query('INSERT IGNORE INTO settings (`key`, `value`) VALUES (?, ?)', [key, value]);
  }
}

module.exports = { initDb, getPool };
