// Çalıştırma: cd onburo && node --test test/presence.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import { shiftWindow, roster, coverage } from '../lib/presence.js';

const types = {
  A: { start_time: '08:00:00', start_offset: 0, end_time: '16:00:00', end_offset: 0 },
  B: { start_time: '16:00:00', start_offset: 0, end_time: '00:00:00', end_offset: 1 },
  C: { start_time: '00:00:00', start_offset: 1, end_time: '08:00:00', end_offset: 1 }
};
const ms = s => Date.parse(s); // Aralık: Kıbrıs UTC+2
const staff = [
  { id: 's1', full_name: 'Bir', profile_id: 'u1' }, { id: 's2', full_name: 'İki', profile_id: 'u2' },
  { id: 's3', full_name: 'Üç', profile_id: 'u3' }, { id: 's4', full_name: 'Dört', profile_id: null },
  { id: 's5', full_name: 'Beş', profile_id: 'u5' }
];
const people = ['u1', 'u2', 'u3', 'u9'].map(id => ({ id, active: true })).concat({ id: 'u5', active: false });
const row = (staff_id, plan_date, code) => ({ staff_id, plan_date, start_code: code, end_code: code, absence_code: null });
const seen = (user_id, first, last = first) => ({ user_id, first_seen: first, last_seen: last });
const run = o => roster({ staff, people, types, rows: [], presence: [], ...o });
const status = r => Object.fromEntries(r.list.map(x => [x.staff.id, x.status]));

test('C vardiyası ertesi gün 00:00-08:00', () => {
  assert.deepEqual(shiftWindow('C', '2026-12-07', types), { from: ms('2026-12-07T22:00:00Z'), to: ms('2026-12-08T06:00:00Z') });
  assert.equal(shiftWindow('X', '2026-12-07', types), null);
});

test('şu anki vardiya: dört durum', () => {
  const now = ms('2026-12-08T08:00:00Z'); // 10:00
  const r = run({
    from: now, to: now + 1, now,
    rows: ['s1', 's2', 's3', 's4', 's5'].map(s => row(s, '2026-12-08', 'A')),
    presence: [seen('u1', '2026-12-08T06:10:00Z', '2026-12-08T07:58:00Z'), seen('u2', '2026-12-08T06:30:00Z', '2026-12-08T07:00:00Z'), seen('u3', '2026-12-08T04:00:00Z')]
  });
  assert.deepEqual(status(r), { s1: 'online', s2: 'seen', s3: 'none', s4: 'noaccount', s5: 'noaccount' });
});

test('gece vardiyası dünün plan satırından bulunur', () => {
  const now = ms('2026-12-07T23:00:00Z'); // 8 Aralık 01:00
  const r = run({ from: now, to: now + 1, now, rows: [row('s1', '2026-12-07', 'C'), row('s2', '2026-12-08', 'C')] });
  assert.deepEqual(status(r), { s1: 'none' });
});

test('izinli listelenmez, vardiya dışı sistemde olan ayrı döner', () => {
  const now = ms('2026-12-08T08:00:00Z');
  const r = run({
    from: now, to: now + 1, now,
    rows: [{ staff_id: 's1', plan_date: '2026-12-08', start_code: null, end_code: null, absence_code: 'OFF' }],
    presence: [seen('u9', '2026-12-08T07:59:00Z'), seen('u2', '2026-12-08T07:00:00Z')]
  });
  assert.deepEqual(r.list, []);
  assert.deepEqual(r.extras.map(x => x.userId), ['u9']);
});

test('geçmiş vardiya: ilk ve son saat kişinin kendi vardiyasıyla sınırlı', () => {
  const r = run({
    ...shiftWindow('A', '2026-12-07', types), now: ms('2026-12-08T08:00:00Z'),
    rows: [row('s1', '2026-12-07', 'A'), row('s2', '2026-12-07', 'B')],
    presence: [seen('u1', '2026-12-07T05:00:00Z'), seen('u1', '2026-12-07T07:00:00Z'), seen('u1', '2026-12-07T09:00:00Z', '2026-12-07T09:04:00Z')]
  });
  assert.deepEqual(status(r), { s1: 'seen' });
  assert.equal(r.list[0].first, ms('2026-12-07T07:00:00Z'));
  assert.equal(r.list[0].last, ms('2026-12-07T09:04:00Z'));
});

test('kayıt kapsamı: başlamamış, kayıt öncesi, kısmi, tam', () => {
  const now = 1000;
  assert.equal(coverage({ from: 2000, to: 3000, since: 100, now }), 'future');
  assert.equal(coverage({ from: 100, to: 200, since: 500, now }), 'norecord');
  assert.equal(coverage({ from: 100, to: 200, since: null, now }), 'norecord');
  assert.equal(coverage({ from: 400, to: 600, since: 500, now }), 'partial');
  assert.equal(coverage({ from: 600, to: 700, since: 500, now }), 'ok');
});
