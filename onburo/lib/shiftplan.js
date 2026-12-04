/* Haftalık vardiya planı (Excel) okuyucu. Ek bağımlılık kullanmaz:
   .xlsx bir zip dosyasıdır; tarayıcının kendi DecompressionStream'i ile açılır, XML düz metin olarak okunur.
   Bu dosya saf fonksiyonlardan oluşur (React/Supabase yok), bu yüzden Node'da da test edilebilir. */

/* ---------- Ad / metin normalleştirme ---------- */
const TR_FROM = 'İIıŞşĞğÜüÖöÇç';
const TR_TO = 'iiissgguuoocc';
const trFold = s => String(s ?? '').replace(/[İIıŞşĞğÜüÖöÇç]/g, ch => TR_TO[TR_FROM.indexOf(ch)]);
// Kişi anahtarı: Türkçe harfler sadeleşir, küçük harf, tek boşluk. SQL'deki norm_name() ile aynı sonucu vermelidir.
export const normName = s => trFold(s).toLowerCase().replace(/\s+/g, ' ').trim();
const up = s => trFold(s).toUpperCase();

// "RESEPSİYON" -> "Resepsiyon", "REZIDANS" -> "Rezidans" (noktalı İ varsa Türkçe, yoksa İngilizce küçük harf kuralı: REZIDANS "rezıdans" olmasın)
const titleTr = s => {
  const t = String(s).trim().replace(/\s+/g, ' '); const loc = /[İı]/.test(t) ? 'tr' : 'en';
  return t.toLocaleLowerCase(loc).replace(/(^|\s)(\S)/g, (_, a, b) => a + b.toLocaleUpperCase(loc));
};

/* ---------- Zip / XML ---------- */
const dec = new TextDecoder('utf-8');
const xmlText = s => s.replace(/&(#x[0-9a-f]+|#\d+|amp|lt|gt|quot|apos);/gi, (_, e) => {
  if (e[0] === '#') return String.fromCodePoint(e[1] === 'x' || e[1] === 'X' ? parseInt(e.slice(2), 16) : parseInt(e.slice(1), 10));
  return { amp: '&', lt: '<', gt: '>', quot: '"', apos: "'" }[e.toLowerCase()];
});
const attrsOf = tag => { const o = {}; for (const m of tag.matchAll(/([\w:.-]+)\s*=\s*"([^"]*)"/g)) o[m[1]] = xmlText(m[2]); return o; };

async function inflateRaw(bytes) {
  const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream('deflate-raw'));
  return new Uint8Array(await new Response(stream).arrayBuffer());
}

async function openZip(buf) {
  const u8 = new Uint8Array(buf); const dv = new DataView(buf);
  let e = u8.length - 22;
  while (e >= 0 && dv.getUint32(e, true) !== 0x06054b50) e--;
  if (e < 0) throw new Error('Bu bir .xlsx dosyası gibi görünmüyor.');
  const count = dv.getUint16(e + 10, true); let p = dv.getUint32(e + 16, true);
  const entries = {};
  for (let i = 0; i < count; i++) {
    if (dv.getUint32(p, true) !== 0x02014b50) throw new Error('Dosya bozuk görünüyor (zip dizini okunamadı).');
    const method = dv.getUint16(p + 10, true), csize = dv.getUint32(p + 20, true);
    const nlen = dv.getUint16(p + 28, true), elen = dv.getUint16(p + 30, true), clen = dv.getUint16(p + 32, true), lho = dv.getUint32(p + 42, true);
    entries[dec.decode(u8.subarray(p + 46, p + 46 + nlen))] = { method, csize, lho };
    p += 46 + nlen + elen + clen;
  }
  return async name => {
    const en = entries[name]; if (!en) return null;
    const start = en.lho + 30 + dv.getUint16(en.lho + 26, true) + dv.getUint16(en.lho + 28, true);
    const raw = u8.subarray(start, start + en.csize);
    if (en.method === 0) return dec.decode(raw);
    if (en.method === 8) return dec.decode(await inflateRaw(raw));
    throw new Error('Desteklenmeyen sıkıştırma türü.');
  };
}

const colNum = ref => { let n = 0; for (const ch of ref.replace(/\d+/g, '')) n = n * 26 + ch.charCodeAt(0) - 64; return n; };

function readSheet(xml, shared) {
  const cells = new Map(); // "satır:sütun" -> değer
  for (const m of xml.matchAll(/<c\b([^>]*?)(?:\/>|>([\s\S]*?)<\/c>)/g)) {
    const a = attrsOf(m[1]); const body = m[2] || '';
    if (!a.r || !body) continue;
    const v = /<v>([\s\S]*?)<\/v>/.exec(body);
    let val = null;
    if (a.t === 's') val = v && v[1] !== '' ? shared[Number(v[1])] : null;
    else if (a.t === 'd') val = v ? v[1] : null; // ISO tarih
    else if (a.t === 'inlineStr') val = [...body.matchAll(/<t\b[^>]*>([\s\S]*?)<\/t>/g)].map(x => xmlText(x[1])).join('');
    else if (a.t === 'str') val = v ? xmlText(v[1]) : null;
    else if (a.t === 'b') val = v ? v[1] === '1' : null;
    else if (a.t === 'e') val = null;
    else val = v && v[1] !== '' ? Number(v[1]) : null;
    if (val === null || val === '') continue;
    cells.set(`${Number(a.r.replace(/\D+/g, ''))}:${colNum(a.r)}`, val);
  }
  return cells;
}

/* Dosyadaki tüm sayfaları okur: [{ name, cells }] */
export async function readWorkbook(arrayBuffer) {
  const read = await openZip(arrayBuffer);
  const wb = await read('xl/workbook.xml');
  if (!wb) throw new Error('Bu bir Excel (.xlsx) çalışma kitabı değil.');
  const rels = await read('xl/_rels/workbook.xml.rels') || '';
  const target = {};
  for (const m of rels.matchAll(/<Relationship\b([^>]*)\/?>/g)) { const a = attrsOf(m[1]); if (a.Id) target[a.Id] = a.Target; }
  const ssXml = await read('xl/sharedStrings.xml');
  const shared = ssXml ? [...ssXml.matchAll(/<si\b[^>]*>([\s\S]*?)<\/si>/g)].map(m =>
    [...m[1].replace(/<rPh\b[\s\S]*?<\/rPh>/g, '').matchAll(/<t\b[^>]*>([\s\S]*?)<\/t>/g)].map(x => xmlText(x[1])).join('')) : [];
  const out = [];
  for (const m of wb.matchAll(/<sheet\b([^>]*)\/?>/g)) {
    const a = attrsOf(m[1]); const t = target[a['r:id']];
    if (!t) continue;
    const path = t.startsWith('/') ? t.slice(1) : 'xl/' + t.replace(/^\.\//, '');
    const xml = await read(path);
    if (xml) out.push({ name: a.name, cells: readSheet(xml, shared) });
  }
  return out;
}

/* ---------- Plan ayrıştırıcı ---------- */
export const DEFAULT_SHIFT_CODES = ['A', 'B', 'C', 'D', 'E', 'F', 'M'];
// Hücre değerinden vardiya dışı durumlar. Anahtar, normalleştirilmiş (noktasız, boşluksuz, büyük harf) yazımdır.
export const ABSENCE_ALIASES = { OFF: 'OFF', YI: 'Y.I', AI: 'A.I', UI: 'U.I', RI: 'R.I', CITY: 'CITY' };

const serialToIso = n => new Date(Date.UTC(1899, 11, 30) + Math.round(n) * 86400000).toISOString().slice(0, 10);
export const addIso = (s, n) => { const d = new Date(s + 'T00:00:00Z'); d.setUTCDate(d.getUTCDate() + n); return d.toISOString().slice(0, 10); };
const asText = v => (v === null || v === undefined ? '' : String(v).trim());

function toIsoDate(v) {
  if (typeof v === 'number') return serialToIso(v);
  const m = /^(\d{1,2})[./](\d{1,2})[./](\d{4})$/.exec(asText(v));
  return m ? `${m[3]}-${m[2].padStart(2, '0')}-${m[1].padStart(2, '0')}` : null;
}

/* Tek bir gün hücresi:
   boş / "-"            -> { kind: 'none' }
   OFF, Y.I, A.I, ...   -> { kind: 'absence', code }
   "A", "A + F", "B ( C BLOK )", "A + D ?"  -> { kind: 'shift', start, end, block, uncertain }
   "A + F": A'nın başlangıç saati ile başlar, F'nin bitiş saatiyle biter. */
export function parseCell(raw, shiftCodes = DEFAULT_SHIFT_CODES) {
  let s = up(asText(raw));
  if (!s || s === '-') return { kind: 'none' };
  const uncertain = s.includes('?'); s = s.replace(/\?/g, '');
  let block = null;
  s = s.replace(/\(\s*([A-Z0-9]+)\s*BLOK\s*\)/, (_, b) => { block = b; return ''; });
  s = s.replace(/\s+/g, '');
  if (!s || s === '-') return { kind: 'none' };
  const abs = ABSENCE_ALIASES[s.replace(/\./g, '')];
  if (abs) return { kind: 'absence', code: abs, uncertain };
  const m = /^([A-Z])(?:\+([A-Z]))?$/.exec(s);
  if (m && shiftCodes.includes(m[1]) && (!m[2] || shiftCodes.includes(m[2]))) return { kind: 'shift', start: m[1], end: m[2] || m[1], block, uncertain };
  return { kind: 'bad', raw: asText(raw) };
}

const DAY_NAMES = ['PAZARTESI', 'SALI', 'CARSAMBA', 'PERSEMBE', 'CUMA', 'CUMARTESI', 'PAZAR'];
const rangeRe = /^(\d{1,2}:\d{2})\s*-\s*(\d{1,2}:\d{2})$/;

/* Bir sayfayı haftalık plana çevirir.
   Dönen nesne: { sheet, weekStart, dates[7], stats, staff[], legend[], notes[], warnings[] } veya { sheet, skip: 'neden' } */
export function parsePlan(sheet, { shiftCodes = DEFAULT_SHIFT_CODES } = {}) {
  const g = (r, c) => sheet.cells.get(`${r}:${c}`);
  const maxRow = Math.max(0, ...[...sheet.cells.keys()].map(k => Number(k.split(':')[0])));
  const warnings = [];

  // Başlık satırı: D..J sütunlarında PAZARTESİ, SALI...
  let hr = 0;
  for (let r = 1; r <= maxRow && !hr; r++) if (up(asText(g(r, 4))) === DAY_NAMES[0] && up(asText(g(r, 5))) === DAY_NAMES[1]) hr = r;
  if (!hr) return { sheet: sheet.name, skip: 'Gün başlıkları (PAZARTESİ, SALI …) bulunamadı.' };
  const dr = hr + 1;
  const weekStart = toIsoDate(g(dr, 4));
  if (!weekStart) return { sheet: sheet.name, skip: `D${dr} hücresinde Pazartesi tarihi bulunamadı.` };
  if (new Date(weekStart + 'T00:00:00Z').getUTCDay() !== 1) return { sheet: sheet.name, skip: `D${dr} (${weekStart}) bir Pazartesi değil.` };
  const dates = Array.from({ length: 7 }, (_, i) => addIso(weekStart, i));

  // Üst blok: giriş / çıkış / doluluk sayıları
  const stats = { checkin: Array(7).fill(null), checkout: Array(7).fill(null), occ: Array(7).fill(null) };
  const statKey = { 'C/IN': 'checkin', 'C/OUT': 'checkout', 'OCC. ROOM': 'occ', 'OCC ROOM': 'occ', 'OCC.ROOM': 'occ' };
  for (let r = dr + 1; r <= Math.min(maxRow, dr + 8); r++) {
    const k = statKey[up(asText(g(r, 3)))];
    if (k) for (let i = 0; i < 7; i++) { const v = g(r, 4 + i); stats[k][i] = typeof v === 'number' ? v : null; }
  }

  // Personel satırları: B dolu + C (unvan) dolu. B dolu, C boş ise bölüm başlığıdır.
  const staff = []; const seen = new Map();
  let dept = 'Resepsiyon';
  for (let r = dr + 1; r <= maxRow; r++) {
    const name = asText(g(r, 2)).replace(/\s+/g, ' ');
    if (!name || typeof g(r, 2) !== 'string') continue;
    const title = asText(g(r, 3)).replace(/\s+/g, ' ');
    if (!title) { dept = titleTr(name); continue; }
    if (statKey[up(title)]) continue;
    const key = normName(name);
    if (seen.has(key)) warnings.push(`"${name}" dosyada birden fazla satırda var (satır ${seen.get(key)} ve ${r}); ikincisi atlandı.`);
    if (seen.has(key)) continue;
    seen.set(key, r);
    const days = []; const bad = [];
    for (let i = 0; i < 7; i++) {
      const p = parseCell(g(r, 4 + i), shiftCodes);
      if (p.kind === 'bad') { bad.push(`${String.fromCharCode(68 + i)}${r}: "${p.raw}"`); days.push(null); continue; }
      if (p.kind === 'none') { days.push(null); continue; }
      if (p.uncertain) warnings.push(`${name}, ${dates[i]}: "${asText(g(r, 4 + i))}" belirsiz (soru işareti var); olduğu gibi alındı, kontrol ediniz.`);
      days.push({ date: dates[i], ...p });
    }
    for (const b of bad) warnings.push(`Tanınmayan hücre ${b} (${name}); bu gün boş bırakıldı.`);
    staff.push({ row: r, name, nameKey: key, title, dept, sort: staff.length + 1, days, empty: days.every(d => !d) });
  }

  // Sağdaki açıklama tablosu (A 08:00-16:00 ...) ve serbest notlar (P, Q ... sütunları)
  const legend = new Map();
  for (let r = dr; r <= maxRow; r++) {
    const code = up(asText(g(r, 13))); const t = rangeRe.exec(asText(g(r, 14)));
    if (code.length === 1 && t) legend.set(code, `${t[1].padStart(5, '0')}-${t[2].padStart(5, '0')}`);
  }
  const notes = [];
  for (let r = dr; r <= maxRow; r++) {
    const line = [16, 17, 18, 19, 20].map(c => asText(g(r, c))).filter(Boolean).join(' — ');
    if (line) notes.push(line);
  }

  return { sheet: sheet.name, weekStart, dates, stats, staff, legend: [...legend].map(([code, range]) => ({ code, range })), notes, warnings };
}

/* Okunan çalışma kitabından tüm haftalar */
export const parseWorkbook = (sheets, opts) => sheets.map(s => parsePlan(s, opts));

/* ---------- Gösterim yardımcıları (vardiya tipi satırlarıyla) ---------- */
// shift_types satırı -> "08:00-16:00"; gece yarısı 24:00 yazılır (Excel'deki gibi)
export const fmtClock = (t, offset) => { const hm = String(t).slice(0, 5); return hm === '00:00' && offset > 0 ? '24:00' : hm; };
export const rangeText = (start, end) => `${fmtClock(start.start_time, start.start_offset)}-${fmtClock(end.end_time, end.end_offset)}`;

/* Bir plan satırının gerçek başlangıç/bitiş günü ve saati (Kıbrıs duvar saati): { startDate, startTime, endDate, endTime }
   "A + F" gibi birleşik vardiyada başlangıç ilk koddan, bitiş ikinci koddan gelir. */
export function slotOf(row, types) {
  const a = types[row.start_code], b = types[row.end_code || row.start_code];
  if (!a || !b) return null;
  return {
    startDate: addIso(row.plan_date, a.start_offset), startTime: String(a.start_time).slice(0, 5),
    endDate: addIso(row.plan_date, b.end_offset), endTime: String(b.end_time).slice(0, 5)
  };
}
