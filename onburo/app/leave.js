'use client';
/* Off / izin talepleri: herkes kendi talebini açar; yönetici (admin / manager) onaylar veya reddeder.
   Onay, Excel'den yüklenen planı değiştirmez. */
import { useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';
import { todayStr, addDays, fmtD } from '../lib/util';
import { Field, Segmented, Msg, Loading, LoadError, Empty, toast, ask, errText } from './ui';

const STATUS = { pending: ['Bekliyor', 'is-new'], approved: ['Onaylandı', 'is-ok'], rejected: ['Reddedildi', 'is-late'], cancelled: ['Geri çekildi', ''] };
export const covers = (r, date) => r.date_from <= date && r.date_to >= date;
const range = r => (r.date_from === r.date_to ? fmtD(r.date_from) : `${fmtD(r.date_from)} – ${fmtD(r.date_to)}`);
const dayCount = r => Math.round((Date.parse(r.date_to) - Date.parse(r.date_from)) / 864e5) + 1;

/* Son 60 günden bugüne uzanan talepler. Yönetici olmayana veritabanı yalnızca kendi taleplerini verir. */
export function useLeaves(meId, ver) {
  const [s, setS] = useState({ list: null, error: null });
  const [local, setLocal] = useState(0);
  useEffect(() => {
    let live = true;
    supabase.from('leave_requests').select('*').gte('date_to', addDays(todayStr(), -60)).order('date_from').limit(1000)
      .then(({ data, error }) => { if (live) setS(x => (error ? { list: x.list, error } : { list: data, error: null })); });
    return () => { live = false; };
  }, [meId, ver, local]);
  return { ...s, reload: () => setLocal(v => v + 1) };
}

export function LeaveTab({ c, leaves, absences }) {
  const { list, error, reload } = leaves;
  if (!list) return error ? <LoadError error={error} onRetry={reload} /> : <Loading rows={3} />;
  return (<>
    {c.isAdmin && <AdminLeaves c={c} list={list} absences={absences} reload={reload} />}
    <NewLeave absences={absences} reload={reload} />
    <MyLeaves list={list.filter(r => r.user_id === c.me.id)} absences={absences} reload={reload} />
  </>);
}

async function update(id, patch, done, reload) {
  const { data, error } = await supabase.from('leave_requests').update(patch).eq('id', id).select('id');
  if (error || !data?.length) toast('Kaydedilemedi: ' + (error ? errText(error) : 'talep değişmiş veya yetkiniz yok.'), { error: true });
  else toast(done);
  reload();
}

function NewLeave({ absences, reload }) {
  const empty = { code: 'OFF', date_from: '', date_to: '', note: '' };
  const [f, setF] = useState(empty); const [msg, setMsg] = useState(''); const [busy, setBusy] = useState(false);
  const submit = async e => {
    e.preventDefault(); setMsg(''); setBusy(true);
    const { error } = await supabase.from('leave_requests').insert({ ...f, date_to: f.date_to || f.date_from, note: f.note.trim() || null });
    setBusy(false);
    if (error) { setMsg(errText(error)); return; }
    setF(empty); toast('Talebiniz gönderildi.'); reload();
  };
  return (
    <form className="card" onSubmit={submit}>
      <h2>Yeni off / izin talebi</h2>
      <div className="grid">
        <Field label="Tür"><select value={f.code} onChange={e => setF({ ...f, code: e.target.value })}>{Object.values(absences).filter(a => a.code !== 'CITY').map(a => <option key={a.code} value={a.code}>{a.label}</option>)}</select></Field>
        <Field label="Başlangıç" required><input type="date" min={todayStr()} value={f.date_from} onChange={e => setF({ ...f, date_from: e.target.value, date_to: f.date_to < e.target.value ? '' : f.date_to })} /></Field>
        <Field label="Bitiş" optional hint="Tek gün için boş bırakın."><input type="date" min={f.date_from || todayStr()} value={f.date_to} onChange={e => setF({ ...f, date_to: e.target.value })} /></Field>
        <Field label="Açıklama" optional wide><input value={f.note} maxLength={300} onChange={e => setF({ ...f, note: e.target.value })} /></Field>
      </div>
      <Msg>{msg}</Msg>
      <div className="actions"><button className="btn" disabled={busy}>{busy ? 'Gönderiliyor…' : 'Talep gönder'}</button></div>
    </form>
  );
}

function Row({ r, name, absences, children }) {
  const [label, cls] = STATUS[r.status];
  return (
    <li>
      {name && <b>{name}</b>}
      <span className={`pchip is-abs ${r.code === 'OFF' ? 'is-off' : ''}`} title={absences[r.code]?.label}>{r.code}</span>
      <span>{range(r)} <span className="meta">({dayCount(r)} gün)</span></span>
      <span className={`badge ${cls}`}>{label}</span>
      {r.note && <span className="meta">{r.note}</span>}
      {r.decision_note && <span className="meta">Yönetici notu: {r.decision_note}</span>}
      {children}
    </li>
  );
}

function MyLeaves({ list, absences, reload }) {
  return (
    <div className="card">
      <h2>Taleplerim</h2>
      {!list.length ? <p className="meta">Henüz talebiniz yok.</p> : (
        <ul className="planlist">
          {[...list].reverse().map(r => (
            <Row key={r.id} r={r} absences={absences}>
              {r.status === 'pending' && <button type="button" className="btn ghost sm" onClick={async () => {
                if (await ask({ title: 'Talep geri çekilsin mi?', body: range(r), confirm: 'Geri çek', danger: true })) update(r.id, { status: 'cancelled' }, 'Talep geri çekildi.', reload);
              }}>Geri çek</button>}
            </Row>
          ))}
        </ul>
      )}
    </div>
  );
}

function AdminLeaves({ c, list, absences, reload }) {
  const [view, setView] = useState('pending');
  const shown = list.filter(r => r.status === view);
  const name = id => c.names[id] || 'Bilinmiyor';
  // Aynı günlere denk gelen diğer bekleyen / onaylı talepler
  const clash = r => list.filter(x => x.id !== r.id && x.user_id !== r.user_id && ['pending', 'approved'].includes(x.status) && x.date_from <= r.date_to && x.date_to >= r.date_from);
  const reject = async r => {
    const why = await ask({ title: `${name(r.user_id)}: talep reddedilsin mi?`, label: 'Red sebebi', input: '', confirm: 'Reddet', danger: true });
    if (why) update(r.id, { status: 'rejected', decision_note: why }, 'Talep reddedildi.', reload);
  };
  return (
    <div className="card">
      <h2>Gelen talepler</h2>
      <Segmented label="Durum" value={view} onChange={setView} options={['pending', 'approved', 'rejected'].map(k => [k, `${STATUS[k][0]} (${list.filter(r => r.status === k).length})`])} />
      {!shown.length ? <Empty title="Bu durumda talep yok" /> : (
        <ul className="planlist">
          {shown.map(r => { const other = clash(r); return (
            <Row key={r.id} r={r} name={name(r.user_id)} absences={absences}>
              {!!other.length && <span className="badge" title={other.map(x => `${name(x.user_id)}: ${range(x)}`).join('\n')}>Aynı günlerde {new Set(other.map(x => x.user_id)).size} kişi daha</span>}
              {r.status !== 'approved' && <button type="button" className="btn sm" onClick={() => update(r.id, { status: 'approved', decision_note: null }, 'Talep onaylandı.', reload)}>Onayla</button>}
              {r.status !== 'rejected' && <button type="button" className="btn ghost sm" onClick={() => reject(r)}>Reddet</button>}
            </Row>); })}
        </ul>
      )}
      <p className="hint">Onay, yüklenen vardiya planını değiştirmez; Excel planına ayrıca işleyin.</p>
    </div>
  );
}
