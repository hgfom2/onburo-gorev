// Toplu kullanıcı ekleme: Excel'den yapıştırılan listeyi satırlara çevirir (saf fonksiyonlar)
import { GROUPS } from './util';

const fold = s => String(s || '').trim().toLocaleLowerCase('tr-TR')
  .replace(/ı/g, 'i').normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/\s+/g, ' ');

const randomPin = () => String(crypto.getRandomValues(new Uint32Array(1))[0] % 1e6).padStart(6, '0');

const makeUsername = (name, taken) => {
  const parts = fold(name).replace(/[^a-z0-9 ]/g, '').split(' ').filter(Boolean);
  let base = (parts.length > 1 ? `${parts[0]}.${parts[parts.length - 1]}` : parts[0] || 'kullanici').slice(0, 27);
  if (base.length < 3) base = `${base}.otel`;
  let u = base;
  for (let i = 2; taken.has(u); i++) u = `${base}${i}`;
  return u;
};

const findGroup = text => Object.keys(GROUPS).find(k => fold(k) === fold(text) || fold(GROUPS[k].label) === fold(text));

// Sütunlar: İsim, Kullanıcı adı, Grup, PIN (yalnızca isim zorunlu)
export function parseUsers(text, people, defaultGroup) {
  const sep = text.includes('\t') ? '\t' : text.includes(';') ? ';' : ',';
  const lines = text.split(/\r?\n/).map((line, i) => ({ no: i + 1, cells: line.split(sep).map(x => x.trim()) }))
    .filter(l => l.cells.some(Boolean));
  if (lines.length && ['isim', 'ad soyad', 'ad'].includes(fold(lines[0].cells[0]))) lines.shift();

  const existing = new Set(people.map(p => fold(p.username)).filter(Boolean));
  const names = new Set(people.map(p => fold(p.full_name)));
  // Elle yazılan adlar önceden ayrılır; otomatik üretilenler bunlarla çakışmaz
  const taken = new Set([...existing, ...lines.map(l => (l.cells[1] || '').toLowerCase())]);
  const used = new Set();

  return lines.map(({ no, cells }) => {
    const [full_name = '', rawUser = '', rawGroup = '', rawPin = ''] = cells;
    const username = rawUser ? rawUser.toLowerCase() : makeUsername(full_name, taken);
    taken.add(username);
    const group = rawGroup ? findGroup(rawGroup) : defaultGroup;
    const pin = rawPin || randomPin();
    let error = '';
    if (!full_name) error = 'İsim boş.';
    else if (!/^[a-z0-9._-]{3,30}$/.test(username)) error = 'Kullanıcı adı geçersiz.';
    else if (existing.has(username)) error = 'Kullanıcı adı zaten kayıtlı.';
    else if (used.has(username)) error = 'Kullanıcı adı listede iki kez var.';
    else if (!rawUser && names.has(fold(full_name))) error = 'Bu isim zaten var. Ayrı bir kişiyse kullanıcı adı yazın.';
    else if (!group) error = `Grup tanınmadı: ${rawGroup}`;
    else if (!/^\d{4,6}$/.test(pin)) error = 'PIN 4 ila 6 rakam olmalı.';
    used.add(username); names.add(fold(full_name));
    return { no, full_name, username, user_group: group, pin, error };
  });
}
