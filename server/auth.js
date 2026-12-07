const crypto = require('crypto');

const DEV_SECRET = 'dev-only-nongkrongin-secret-change-me';
let warned = false;

function getSecret() {
  if (process.env.AUTH_SECRET) return process.env.AUTH_SECRET;
  if (process.env.NODE_ENV === 'production') {
    throw new Error('AUTH_SECRET wajib diisi di production');
  }
  if (!warned) {
    warned = true;
    console.warn('[AUTH] AUTH_SECRET belum diisi. Memakai secret development.');
  }
  return DEV_SECRET;
}

function b64url(input) {
  return Buffer.from(input).toString('base64url');
}

function sign(data) {
  return crypto.createHmac('sha256', getSecret()).update(data).digest('base64url');
}

function signToken(user, ttlSeconds = 7 * 24 * 60 * 60) {
  const now = Math.floor(Date.now() / 1000);
  const payload = {
    sub: Number(user.id),
    role: user.role,
    iat: now,
    exp: now + ttlSeconds,
  };
  const body = `${b64url(JSON.stringify({ alg: 'HS256', typ: 'JWT' }))}.${b64url(JSON.stringify(payload))}`;
  return `${body}.${sign(body)}`;
}

function verifyToken(token) {
  if (!token || typeof token !== 'string') throw new Error('Token tidak ada');
  const parts = token.split('.');
  if (parts.length !== 3) throw new Error('Token tidak valid');
  const body = `${parts[0]}.${parts[1]}`;
  const expected = Buffer.from(sign(body));
  const actual = Buffer.from(parts[2]);
  if (expected.length !== actual.length || !crypto.timingSafeEqual(expected, actual)) {
    throw new Error('Tanda tangan token tidak valid');
  }
  let payload;
  try {
    payload = JSON.parse(Buffer.from(parts[1], 'base64url').toString('utf8'));
  } catch (_) {
    throw new Error('Payload token tidak valid');
  }
  if (!payload || !payload.sub || !payload.exp) throw new Error('Payload token tidak lengkap');
  if (Number(payload.exp) < Math.floor(Date.now() / 1000)) throw new Error('Token kedaluwarsa');
  return payload;
}

module.exports = { signToken, verifyToken };
