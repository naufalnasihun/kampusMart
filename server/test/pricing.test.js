const test = require('node:test');
const assert = require('node:assert/strict');
const {
  computeVoucherDiscount,
  computePointsRedemption,
  pointsForTotal,
  canTransition,
  canCancel,
} = require('../pricing');

const voucher = (over = {}) => ({
  aktif: 1,
  diskonPersen: 10,
  diskonNominal: null,
  minBelanja: 0,
  berlakuHingga: null,
  ...over,
});

test('diskon persen dihitung dari subtotal', () => {
  assert.equal(computeVoucherDiscount(voucher(), 20000), 2000);
});

test('diskon nominal dibatasi subtotal', () => {
  assert.equal(computeVoucherDiscount(voucher({ diskonNominal: 50000 }), 20000), 20000);
});

test('voucher nonaktif, kedaluwarsa, dan min belanja tidak berlaku', () => {
  assert.equal(computeVoucherDiscount(voucher({ aktif: 0 }), 20000), 0);
  assert.equal(computeVoucherDiscount(voucher({ berlakuHingga: '2000-01-01' }), 20000), 0);
  assert.equal(computeVoucherDiscount(voucher({ minBelanja: 50000 }), 20000), 0);
});

test('penukaran poin tidak melebihi batas diskon', () => {
  assert.deepEqual(computePointsRedemption(500, 2500), { pointsUsed: 250, discount: 2500 });
  assert.deepEqual(computePointsRedemption(10, 2500), { pointsUsed: 10, discount: 100 });
  assert.deepEqual(computePointsRedemption(0, 2500), { pointsUsed: 0, discount: 0 });
});

test('poin didapat 1 per Rp1.000', () => {
  assert.equal(pointsForTotal(25500), 25);
  assert.equal(pointsForTotal(999), 0);
});

test('transisi status harus berurutan', () => {
  assert.equal(canTransition('menunggu', 'diproses'), true);
  assert.equal(canTransition('menunggu', 'selesai'), false);
  assert.equal(canTransition('selesai', 'dibatalkan'), false);
});

test('hanya status awal yang bisa dibatalkan', () => {
  assert.equal(canCancel('menunggu'), true);
  assert.equal(canCancel('verifikasi'), true);
  assert.equal(canCancel('diproses'), false);
});
