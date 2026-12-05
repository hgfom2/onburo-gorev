'use client';
import { useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';
import { TZ, fmtDT } from '../lib/util';
import { Field, Msg, Loading, LoadError, Empty, toast, ask, errText } from './ui';

const SHIFT = { A: 'A Vardiyası', B: 'B Vardiyası', C: 'C Vardiyası' };
// Kıbrıs saatine göre şu anki vardiya: 08–16 A, 16–24 B, 00–08 C
export const nowShift = () => {
  const h = Number(new Date().toLocaleTimeString('en-GB', { timeZone: TZ, hour: '2-digit', hour12: false }).slice(0, 2));
  return h >= 16 ? 'B' : h >= 8 ? 'A' : 'C';
};

function useNotes(c, since, limit) {
  const [notes, setNotes] = useState(null); const [err, setErr] = useState(null); const [attempt, setAttempt] = useState(0);
  useEffect(() => {
    let live = true;
    let q = supabase.from('handover_notes').select('*').order('created_at', { ascending: false }).limit(limit);
    if (since) q = q.gte('created_at', since);
    q.then(({ data, error }) => { if (!live) return; setErr(error); if (!error) setNotes(data || []); });
    return () => { live = false; };
  }, [c.ver, since, limit, attempt]);
  return [notes, setNotes, err, () => { setErr(null); setAttempt(a => a + 1); }];
}

/* Görevlerim yanında: son 24 saatin devir notları */
export function HandoverBanner({ c, open: startOpen }) {
  const [since] = useState(() => new Date(Date.now() - 24 * 3600e3).toISOString());
  const [notes, , err] = useNotes(c, since, 3);
  const [open] = useState(startOpen);
  if (err && !notes) return <div className="notice is-warn" role="alert">Vardiya devir kayıtları yüklenemedi.</div>;
  if (!notes?.length) return null;
  return (
    <details className="aside-card" open={open}>
      <summary><b>Vardiya devir kayıtları ({notes.length})</b><span className="preview">{notes[0].body}</span></summary>
      {notes.map(n => (
        <div key={n.id} className="hn"><div className="meta">{SHIFT[n.from_shift]} · {c.names[n.created_by] || '—'} · {fmtDT(n.created_at)}</div><div className="pre">{n.body}</div></div>
      ))}
      <a className="more" href="#handover">Tümünü gör</a>
    </details>
  );
}

/* Devir notları sekmesi */
export function HandoverScreen({ c }) {
  const [notes, setNotes, loadErr, retry] = useNotes(c, null, 100);
  const [shift, setShift] = useState(nowShift()); const [body, setBody] = useState('');
  const [msg, setMsg] = useState(''); const [busy, setBusy] = useState(false);

  const add = async e => {
    e.preventDefault(); setMsg('');
    if (!body.trim()) { setMsg('Not yazın.'); return; }
    setBusy(true);
    const { data, error } = await supabase.from('handover_notes').insert({ from_shift: shift, body: body.trim() }).select().single();
    setBusy(false);
    if (error) { setMsg('Kaydedilemedi: ' + errText(error)); return; }
    setNotes([data, ...(notes || [])]); setBody(''); toast('Devir notu eklendi.');
  };
  const del = async n => {
    if (!(await ask({ title: 'Not silinsin mi?', body: n.body.length > 120 ? n.body.slice(0, 120) + '…' : n.body, confirm: 'Notu sil', danger: true }))) return;
    const { error } = await supabase.from('handover_notes').delete().eq('id', n.id);
    if (error) toast('Silinemedi: ' + errText(error), { error: true }); else { setNotes(notes.filter(x => x.id !== n.id)); toast('Not silindi.'); }
  };

  return (<>
    <form className="card" onSubmit={add}>
      <Field label="Devir notu" hint="Yarım kalan işler, misafir istekleri, arızalar…">
        <textarea value={body} onChange={e => setBody(e.target.value)} maxLength={2000} placeholder="Bir sonraki vardiyanın bilmesi gerekenler" />
      </Field>
      <Msg>{msg}</Msg>
      <div className="actions">
        <label className="inline meta">Devreden vardiya
          <select value={shift} onChange={e => setShift(e.target.value)}>{Object.entries(SHIFT).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select>
        </label>
        <button className="btn push" disabled={busy}>{busy ? 'Kaydediliyor…' : 'Not ekle'}</button>
      </div>
    </form>
    {!notes && !loadErr && <Loading rows={2} />}
    {loadErr && <LoadError error={loadErr} onRetry={retry} />}
    {notes && !notes.length && <Empty title="Henüz devir notu yok">İlk notu yukarıdan ekleyebilirsiniz.</Empty>}
    {(notes || []).map(n => (
      <article className="card" key={n.id}>
        <div className="inline between">
          <span className="meta"><b>{SHIFT[n.from_shift]}</b> · {c.names[n.created_by] || '—'} · {fmtDT(n.created_at)}</span>
          {(c.isMgr || n.created_by === c.me.id) && <button type="button" className="btn quiet sm" aria-label={`Notu sil: ${fmtDT(n.created_at)}`} onClick={() => del(n)}>Sil</button>}
        </div>
        <div className="pre">{n.body}</div>
      </article>
    ))}
  </>);
}
