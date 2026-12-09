/* Operasyon panosu hesapları. Saf fonksiyonlar. */
import { normName } from './shiftplan';
import { beoKey } from './beo';

export const CAPACITY = 450;

const market = r => String(r.market || '').trim().toUpperCase();
const moveSeg = r => (market(r) === 'CASINO' ? 'Casino' : market(r) === 'MICE' ? 'Grup' : 'Sejour');
const endSeg = r => ({ CASINO: 'Casino', COMPLIMENTARY: 'Comp', 'HOUSE USE': 'House Use' }[market(r)] || 'Otel');
const isHoneymoon = r => normName(r.vip).includes('balay') || String(r.special || '').toUpperCase().includes('HONEYMOON');
/* Weekly Setup'ta seçilen kurallar; özel durum hücresinde birden çok değer olabilir */
export const vipMatch = (r, rule) => {
  const have = normName(r[rule.field]), want = normName(rule.value);
  return rule.field === 'special' ? have.includes(want) : have === want;
};
export const isHoneymoonValue = v => isHoneymoon({ vip: v, special: v });

const sum = list => list.reduce((t, r) => ({ rooms: t.rooms + r.rooms, pax: t.pax + r.adults + r.children }), { rooms: 0, pax: 0 });
const split = (list, keys, of) => keys.map(name => ({ name, ...sum(list.filter(r => of(r) === name)) }));
const status = (r, date) => (r.arrival === date ? 'Giriş' : r.departure === date ? 'Çıkış' : 'İçeride');

/* Skor: giriş %45, çıkış %25, doluluk %20, VIP / balayı / etkinlik %10. Giriş ve çıkışta 300 oda tam puandır. */
export function densityScore({ arrivals, departures, occupied, special, events }) {
  const cap = v => Math.min(100, v);
  const score = Math.round(cap(arrivals / 3) * .45 + cap(departures / 3) * .25 + cap(occupied * 100 / CAPACITY) * .2 + cap(special * 4 + events * 20) * .1);
  const level = score >= 75 ? 'Çok Yoğun' : score >= 55 ? 'Yoğun' : score >= 35 ? 'Normal' : 'Sakin';
  return { score, level };
}

/* Grup adı önce Gruplar ekranındaki kayıttan (acente + tarih eşleşmesi), yoksa listedeki 0 odalı toplu kaydın voucher'ından gelir: "1-4 ARALIK 2026 // TARIM // ..." */
function groupsOf(all, date, defs = []) {
  const mice = all.filter(r => market(r) === 'MICE');
  const masters = mice.filter(r => !r.rooms && r.voucher?.includes('//'))
    .map(r => ({ ...r, name: r.voucher.split('//')[1].trim() }));
  const norm = v => (v || '').toString().trim().toLocaleLowerCase('tr');
  const vname = v => (v?.includes('//') ? v.split('//')[1].trim() : '');
  const named = mice.filter(x => x.rooms && vname(x.voucher));
  const gap = (a, b) => Math.abs(Date.parse(a) - Date.parse(b));
  const out = new Map();
  for (const r of mice.filter(x => x.rooms && x.arrival <= date && x.departure >= date)) {
    const m = masters.filter(x => norm(x.agency) === norm(r.agency) && x.arrival <= r.departure && x.departure >= r.arrival)
      .sort((a, b) => gap(a.departure, r.departure) - gap(b.departure, r.departure) || gap(a.arrival, r.arrival) - gap(b.arrival, r.arrival))[0];
    const def = defs.filter(x => x.status !== 'cancelled' && x.agency && beoKey(x.agency) === beoKey(r.agency) && x.arrival <= r.departure && x.departure >= r.arrival)
      .sort((a, b) => gap(a.departure, r.departure) - gap(b.departure, r.departure) || gap(a.arrival, r.arrival) - gap(b.arrival, r.arrival))[0];
    const nm = def?.name || m?.name || vname(r.voucher);
    const sib = vname(r.voucher) ? null : named
  .filter(x => norm(x.agency) === norm(r.agency) && x.arrival <= r.departure && x.departure >= r.arrival)
  .sort((a, b) => gap(a.departure, r.departure) - gap(b.departure, r.departure) || gap(a.arrival, r.arrival) - gap(b.arrival, r.arrival))[0];
const nm = def?.name || m?.name || vname(r.voucher) || (sib ? vname(sib.voucher) : '');
    const key = `${r.agency}|${nm}`;
    const g = out.get(key) || { key, agency: r.agency, name: nm || '—', arrival: m?.arrival || r.arrival, departure: m?.departure || r.departure, list: [] };
    if (!m) { if (r.arrival < g.arrival) g.arrival = r.arrival; if (r.departure > g.departure) g.departure = r.departure; }
    g.list.push(r); out.set(key, g);
  }
  return [...out.values()].map(({ list, ...g }) => ({ ...g, ...sum(list), status: status(g, date) })).sort((a, b) => b.rooms - a.rooms);
}

export function dayStats(all, date, eventCount = 0, rules = [], groupDefs = []) {
  const isVip = r => !isHoneymoon(r) && rules.some(x => vipMatch(r, x));
  const rows = all.filter(r => r.rooms > 0);
  const arr = rows.filter(r => r.arrival === date);
  const dep = rows.filter(r => r.departure === date);
  const occ = rows.filter(r => r.arrival <= date && r.departure > date);
  const guests = test => {
    const order = { 'Giriş': 1, 'İçeride': 2, 'Çıkış': 0 };
    const list = rows.filter(r => test(r) && r.arrival <= date && r.departure >= date)
      .map(r => ({ id: r.id, room: r.room_no, name: r.guests, tag: [r.vip, rules.find(x => x.field === 'voucher' && x.label && vipMatch(r, x))?.label].filter(Boolean).join(' · ') || rules.find(x => x.field === 'special' && vipMatch(r, x))?.value || 'VIP', status: status(r, date) }))
      .sort((a, b) => order[a.status] - order[b.status] || String(a.room).localeCompare(String(b.room), 'tr', { numeric: true }));
    return { list, ...sum(occ.filter(test)) };
  };
  const vip = guests(isVip), honeymoon = guests(isHoneymoon);
  const moves = ['Sejour', 'Grup', 'Casino'];
  const occupied = sum(occ);
  return {
    arrivals: { ...sum(arr), split: split(arr, moves, moveSeg) },
    departures: { ...sum(dep), split: split(dep, moves, moveSeg) },
    occupied, occupancy: Math.round(occupied.rooms * 100 / CAPACITY),
    segments: split(occ, ['Otel', 'Casino', 'Comp', 'House Use'], endSeg),
    vip, honeymoon, groups: groupsOf(all, date, groupDefs),
    ...densityScore({ arrivals: sum(arr).rooms, departures: sum(dep).rooms, occupied: occupied.rooms, special: vip.rooms + honeymoon.rooms, events: eventCount })
  };
}
