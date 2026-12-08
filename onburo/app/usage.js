'use client';
/* Kullanım takibi: vardiyada kim sistemde, kim hiç açmadı. */
import { useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';
import { todayStr, opDayStr, addDays, timeOf, fmtDT } from '../lib/util';
import { roster, shiftWindow, coverage, ONLINE_MS } from '../lib/presence';
import { nowShift } from './handover';
import { Loading, LoadError, Empty, Field, Segmented, DateInput } from './ui';

/* Uygulama ekranda görünürken 2 dakikada bir ve ekrana her dönüşte kayıt bırakır.
   Hata sessiz geçilir: takip, uygulamanın kullanımını engellemez. */
export function usePresence(userId) {
  useEffect(() => {
    if (!userId) return;
    const beat = () => { if (document.visibilityState === 'visible') supabase.rpc('touch_presence').then(() => {}, () => {}); };
    beat();
    const timer = setInterval(beat, 2 * 60e3);
    document.addEventListener('visibilitychange', beat);
    return () => { clearInterval(timer); document.removeEventListener('visibilitychange', beat); };
  }, [userId]);
}

const LABELS = { online: ['Sistemde', 'is-ok'], seen: ['Açtı, şu an yok', 'is-info'], none: ['Henüz açmadı', 'is-late'], noaccount: ['Hesabı yok', ''] };
const PAST = { seen: 'Kullandı', none: 'Açmadı' };
const ORDER = ['none', 'seen', 'online', 'noaccount'];

async function load(mode, date, shift) {
  const now = Date.now();
  const day = mode === 'now' ? todayStr() : date;
  const [ty, st, pl, old] = await Promise.all([
    supabase.from('shift_types').select('*'),
    supabase.from('staff').select('id,full_name,department,profile_id,sort_order').order('sort_order'),
    supabase.from('staff_plan').select('*').gte('plan_date', addDays(day, -1)).lte('plan_date', day),
    supabase.from('app_presence').select('first_seen').order('first_seen').limit(1)
  ]);
  const error = [ty, st, pl, old].find(x => x.error)?.error;
  if (error) throw error;
  const types = Object.fromEntries(ty.data.map(t => [t.code, t]));
  const win = mode === 'now' ? { from: now, to: now + 1 } : shiftWindow(shift, date, types);
  if (!win) return { missing: true };
  const since = old.data[0] ? Date.parse(old.data[0].first_seen) : null;

  // Vardiyalar en çok iki güne yayılır: aralığın iki yanından birer gün pay yeter. Şu anki görünümde bugüne kadar okunur.
  const lo = new Date(win.from - 24 * 3600e3).toISOString(), hi = new Date(win.to + 24 * 3600e3).toISOString();
  const presence = [];
  for (let i = 0; ; i += 1000) {
    const { data, error: e } = await supabase.from('app_presence').select('user_id,first_seen,last_seen')
      .gte('slot', lo).lt('slot', hi).order('slot').order('user_id').range(i, i + 999);
    if (e) throw e;
    presence.push(...data);
    if (data.length < 1000) break;
  }
  // Plan yüklü mü: izin satırları da sayılır
  const planned = pl.data.some(r => r.plan_date === day);
  return { win, since, now, planned, types, staff: st.data, rows: pl.data, presence };
}

export function UsageScreen({ c }) {
  const [mode, setMode] = useState('now');
  const [date, setDate] = useState(opDayStr); const [shift, setShift] = useState(nowShift);
  const [s, setS] = useState({}); const [attempt, setAttempt] = useState(0); const [tick, setTick] = useState(0);
  const key = mode === 'now' ? 'now' : `${date} ${shift}`;

  useEffect(() => { const t = setInterval(() => setTick(x => x + 1), 60e3); return () => clearInterval(t); }, []);
  useEffect(() => {
    let live = true;
    load(mode, date, shift).then(data => live && setS({ key, data }), error => live && setS({ key, error }));
    return () => { live = false; };
  }, [key, attempt, tick, c.ver]); // eslint-disable-line react-hooks/exhaustive-deps

  const d = s.key === key ? s.data : null;
  const error = s.key === key ? s.error : null;
  const state = d && !d.missing && (mode === 'now' ? 'ok' : coverage({ ...d.win, since: d.since, now: d.now }));
  const r = d && !d.missing && roster({ ...d.win, staff: d.staff, rows: d.rows, types: d.types, presence: d.presence, people: c.people, now: d.now });
  const over = mode === 'past' && d?.win && d.win.to <= d.now;
  const label = status => (over && PAST[status]) || LABELS[status][0];
  const at = ms => (ms == null ? '—' : mode === 'now' && d.now - ms < 12 * 3600e3 ? timeOf(new Date(ms).toISOString()) : fmtDT(new Date(ms).toISOString()));
  const list = r ? [...r.list].sort((a, b) => ORDER.indexOf(a.status) - ORDER.indexOf(b.status)) : [];
  const count = status => list.filter(x => x.status === status).length;

  return (<>
    <div className="tabs"><Segmented label="Görünüm" value={mode} onChange={setMode} options={[['now', 'Şu an'], ['past', 'Geçmiş']]} /></div>
    {mode === 'past' && (
      <div className="toolbar">
        <Field label="Tarih"><DateInput value={date} min={addDays(todayStr(), -30)} max={todayStr()} onChange={e => e.target.value && setDate(e.target.value)} /></Field>
        <Segmented label="Vardiya" value={shift} onChange={setShift} options={[['A', 'A'], ['B', 'B'], ['C', 'C']]} />
      </div>
    )}
    {error && <LoadError error={error} onRetry={() => setAttempt(attempt + 1)} />}
    {!d && !error && <Loading rows={4} />}
    {d?.missing && <Empty title="Vardiya saatleri tanımlı değil" />}
    {state === 'future' && <Empty title="Bu vardiya henüz başlamadı" />}
    {state === 'norecord' && <Empty title="Bu vardiya için kullanım kaydı yok">Kayıtlar takip açıldıktan sonra tutulur ve 30 gün saklanır.</Empty>}
    {(state === 'ok' || state === 'partial') && (<>
      {state === 'partial' && <div className="notice is-warn">Kayıt tutulmaya bu vardiya sırasında başlandı; liste eksik olabilir.</div>}
      {!d.planned && <div className="notice is-warn">Bu tarih için shift planı yüklü değil.</div>}
      {!list.length && <Empty title={mode === 'now' ? 'Şu an vardiyada görünen personel yok' : 'Bu vardiyada planlı personel yok'} />}
      {!!list.length && (<>
        <p className="meta">{list.length} kişi · {ORDER.filter(count).map(k => `${label(k)}: ${count(k)}`).join(' · ')}</p>
        <table className="rtable">
          <thead><tr><th>Personel</th><th>Durum</th><th>İlk açılış</th><th>Son görülme</th></tr></thead>
          <tbody>{list.map(x => (
            <tr key={x.staff.id}>
              <td className="lead">{x.staff.full_name}{x.uncertain && ' (?)'}{x.staff.department && <span className="meta"> · {x.staff.department}</span>}</td>
              <td data-label="Durum"><span className={`badge ${LABELS[x.status][1]}`}>{label(x.status)}</span></td>
              <td className="nowrap" data-label="İlk açılış">{at(x.first)}</td>
              <td className="nowrap" data-label="Son görülme">{at(x.last)}</td>
            </tr>))}
          </tbody>
        </table>
      </>)}
      {mode === 'now' && !!r.extras.length && (
        <section className="shiftblock" style={{ marginTop: 'var(--s5)' }}>
          <h2>Vardiya listesi dışında, şu an sistemde <span className="count-quiet">{r.extras.length}</span></h2>
          <ul>{r.extras.map(x => <li key={x.userId}>{c.names[x.userId] || 'Bilinmiyor'}</li>)}</ul>
        </section>
      )}
      <p className="meta">"Sistemde": uygulama son {ONLINE_MS / 60e3} dakika içinde ekranda açıktı.</p>
    </>)}
  </>);
}
