const test = require('node:test');
const assert = require('node:assert/strict');

process.env.AUTH_SECRET = 'test-secret';
const { signToken, verifyToken } = require('../auth');

test('token valid bisa diverifikasi', () => {
  const token = signToken({ id: 7, role: 'admin' });
  const payload = verifyToken(token);
  assert.equal(payload.sub, 7);
  assert.equal(payload.role, 'admin');
});

test('token yang diubah ditolak', () => {
  const token = signToken({ id: 7, role: 'admin' });
  const tampered = `${token.slice(0, -2)}xx`;
  assert.throws(() => verifyToken(tampered));
});

test('token kedaluwarsa ditolak', () => {
  const token = signToken({ id: 7, role: 'customer' }, -10);
  assert.throws(() => verifyToken(token), /kedaluwarsa/);
});

test('token tanpa secret produksi ditolak', () => {
  const previous = process.env.AUTH_SECRET;
  delete process.env.AUTH_SECRET;
  const previousNodeEnv = process.env.NODE_ENV;
  process.env.NODE_ENV = 'production';
  assert.throws(() => signToken({ id: 1, role: 'admin' }), /AUTH_SECRET/);
  process.env.AUTH_SECRET = previous;
  process.env.NODE_ENV = previousNodeEnv;
});
