// Aturan bisnis murni (tanpa DB) agar mudah diuji.
const STATUS_FLOW = ['verifikasi', 'menunggu', 'diproses', 'siapDiambil', 'selesai'];
const CANCELABLE = ['verifikasi', 'menunggu'];
const POINT_VALUE = 10; // 100 poin = Rp1.000

function computeVoucherDiscount(voucher, total) {
  if (!voucher) return 0;
  if (Number(voucher.aktif) !== 1 && voucher.aktif !== true) return 0;
  if (voucher.berlakuHingga && new Date(voucher.berlakuHingga).getTime() < Date.now()) return 0;
  const subtotal = Math.max(0, Number(total) || 0);
  if (subtotal < (Number(voucher.minBelanja) || 0)) return 0;
  const nominal = Number(voucher.diskonNominal) || 0;
  if (nominal > 0) return Math.min(nominal, subtotal);
  const percent = Number(voucher.diskonPersen) || 0;
  if (percent <= 0) return 0;
  return Math.min(Math.floor((subtotal * percent) / 100), subtotal);
}

function computePointsRedemption(points, maxDiscount) {
  const available = Math.max(0, Number(points) || 0);
  const cap = Math.max(0, Number(maxDiscount) || 0);
  const usable = Math.min(available, Math.floor(cap / POINT_VALUE));
  return { pointsUsed: usable, discount: usable * POINT_VALUE };
}

function pointsForTotal(total) {
  return Math.floor(Math.max(0, Number(total) || 0) / 1000);
}

function nextStatus(current) {
  const idx = STATUS_FLOW.indexOf(current);
  if (idx < 0 || idx >= STATUS_FLOW.length - 1) return null;
  return STATUS_FLOW[idx + 1];
}

function canTransition(from, to) {
  return nextStatus(from) === to;
}

function canCancel(status) {
  return CANCELABLE.includes(status);
}

module.exports = {
  STATUS_FLOW,
  CANCELABLE,
  POINT_VALUE,
  computeVoucherDiscount,
  computePointsRedemption,
  pointsForTotal,
  nextStatus,
  canTransition,
  canCancel,
};
