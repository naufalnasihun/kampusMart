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

// Konfigurasi koneksi MySQL.
// Prioritas: connection string (MYSQL_URL / DATABASE_URL) → env vars per field → default Laragon.
const fromUrl = process.env.MYSQL_URL ? parseDbUrl(process.env.MYSQL_URL) : (process.env.DATABASE_URL ? parseDbUrl(process.env.DATABASE_URL) : null);
const DB = fromUrl || {
  host: process.env.DB_HOST || '127.0.0.1',
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'nongkrongin',
};

let pool;

/// Membuat database + tabel bila belum ada, lalu seed data awal.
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
  await seed(pool);
  return pool;
}

function getPool() {
  return pool;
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
      totalHarga INT NOT NULL DEFAULT 0,
      status VARCHAR(20) NOT NULL DEFAULT 'menunggu',
      catatan TEXT NULL,
      paymentMethod VARCHAR(50) DEFAULT 'Tunai',
      buktiBayarUrl TEXT NULL,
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
      createdAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    ) ENGINE=InnoDB;
  `);

  // Migrasi kolom tambahan untuk database lama yang sudah ada.
  try { await p.query('ALTER TABLE users ADD COLUMN points INT NOT NULL DEFAULT 0'); } catch (_) {}
  try { await p.query('ALTER TABLE menus ADD COLUMN rating DOUBLE NOT NULL DEFAULT 0'); } catch (_) {}
  try { await p.query('ALTER TABLE menus ADD COLUMN ratingCount INT NOT NULL DEFAULT 0'); } catch (_) {}
  // Migrasi kolom gambar agar bisa menampung URL panjang atau base64.
  try { await p.query('ALTER TABLE menus MODIFY COLUMN gambar TEXT NULL'); } catch (_) {}
  // Migrasi kolom bukti bayar untuk database lama.
  try { await p.query('ALTER TABLE orders ADD COLUMN buktiBayarUrl TEXT NULL'); } catch (_) {}
}

async function seed(p) {
  const [[userCount]] = await p.query('SELECT COUNT(*) AS total FROM users');
  if (userCount.total === 0) {
    const initialUsers = [
      ['admin@unhasy.ac.id', 'admin123', 'Admin UNHASY', 'ADM001', 'admin', null],
      ['kasir@unhasy.ac.id', 'kasir123', 'Kasir Kantin', 'KSR001', 'kasir', null],
      ['210701001', 'budi123', 'Budi Mahasiswa', '210701001', 'customer', 'TI-3A'],
      ['210701015', 'sari123', 'Sari Wulandari', '210701015', 'customer', 'SI-2B'],
    ];
    for (const [email, plain, nama, nim, role, kelas] of initialUsers) {
      const hash = await bcrypt.hash(plain, 10);
      await p.query(
        'INSERT INTO users (email, password, nama, nim, role, kelas) VALUES (?, ?, ?, ?, ?, ?)',
        [email, hash, nama, nim, role, kelas]
      );
    }
    console.log('Initial users seeded');
  }

  const [[menuCount]] = await p.query('SELECT COUNT(*) AS total FROM menus');
  const menuImages = {
    'Ayam Geprek': 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image?prompt=Indonesian%20ayam%20geprek%20crispy%20fried%20chicken%20with%20spicy%20sambal%20food%20photography&image_size=square',
    'Es Teh Manis': 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image?prompt=Indonesian%20iced%20sweet%20tea%20es%20teh%20manis%20in%20a%20glass%20with%20ice%20food%20photography&image_size=square',
    'Nasi Goreng': 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image?prompt=Indonesian%20nasi%20goreng%20fried%20rice%20with%20fried%20egg%20food%20photography&image_size=square',
  };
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
    // Lengkapi gambar menu bawaan yang masih kosong (untuk database lama).
    for (const [nama, gambar] of Object.entries(menuImages)) {
      await p.query("UPDATE menus SET gambar = ? WHERE nama = ? AND (gambar IS NULL OR gambar = '')", [gambar, nama]);
    }
  }
}

module.exports = { initDb, getPool };
