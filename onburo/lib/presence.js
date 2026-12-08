/* Kullanım takibi hesapları (saf fonksiyonlar, Node'da test edilir). Zamanlar milisaniyedir. */
import { slotOf } from './shiftplan.js';
import { zonedIso } from './util.js';

export const ONLINE_MS = 5 * 60e3; // son 5 dakikada görülen "sistemde" sayılır

const span = (row, types) => {
  const s = slotOf(row, types);
  return s && { from: Date.parse(zonedIso(s.startDate, s.startTime)), to: Date.parse(zonedIso(s.endDate, s.endTime)) };
};

// Seçilen gün ve vardiya kodunun gerçek zaman aralığı
export const shiftWindow = (code, date, types) => span({ plan_date: date, start_code: code, end_code: code }, types) || null;

// Seçilen aralık için kayıt var mı? since: tablodaki en eski kayıt (yoksa null)
export const coverage = ({ from, to, since, now }) =>
  from > now ? 'future' : since == null || to <= since ? 'norecord' : from < since ? 'partial' : 'ok';

const range = hits => hits.length
  ? { first: Math.min(...hits.map(h => Date.parse(h.first_seen))), last: Math.max(...hits.map(h => Date.parse(h.last_seen))) }
  : { first: null, last: null };

/* [from, to) aralığında vardiyası olanlar. İlk / son saat kişinin kendi vardiya saatleriyle sınırlıdır.
   extras: listede olmayıp şu an sistemde olan hesaplar. */
export function roster({ from, to, staff, rows, types, presence, people, now }) {
  const byUser = {};
  for (const p of presence) (byUser[p.user_id] ||= []).push(p);
  const active = new Set(people.filter(p => p.active).map(p => p.id));
  const online = id => (byUser[id] || []).some(h => now - Date.parse(h.last_seen) <= ONLINE_MS);

  const list = [], listed = new Set();
  for (const s of staff) {
    const mine = rows.filter(r => r.staff_id === s.id && !r.absence_code)
      .map(r => ({ r, t: span(r, types) }))
      .filter(x => x.t && x.t.from < to && x.t.to > from);
    if (!mine.length) continue;
    const uncertain = mine.some(x => x.r.uncertain);
    if (!active.has(s.profile_id)) { list.push({ staff: s, status: 'noaccount', first: null, last: null, uncertain }); continue; }
    listed.add(s.profile_id);
    const hits = (byUser[s.profile_id] || []).filter(h => mine.some(({ t }) => Date.parse(h.last_seen) >= t.from && Date.parse(h.first_seen) < t.to));
    const isNow = mine.some(({ t }) => t.from <= now && now < t.to);
    list.push({ staff: s, status: isNow && online(s.profile_id) ? 'online' : hits.length ? 'seen' : 'none', ...range(hits), uncertain });
  }
  const extras = Object.keys(byUser).filter(id => !listed.has(id) && online(id)).map(userId => ({ userId, ...range(byUser[userId]) }));
  return { list, extras };
}
