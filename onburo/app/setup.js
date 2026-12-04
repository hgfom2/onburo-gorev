'use client';
/* Weekly Setup (Admin / Manager): rezervasyon listesi, nöbetçi müdür listesi, etkinlikler. */
import { useCallback, useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';
import { todayStr, addDays, monday, fmtD, fmtDT } from '../lib/util';
import { readWorkbook } from '../lib/shiftplan';
import { parseReservations, parseDuty } from '../lib/hotelimport';
import { Field, Msg, Loading, LoadError, Empty, toast, ask, errText } from './ui';

const VENUES = ['Fogo', 'Boulvard', 'Skyline'];
const KINDS = ['Konser', 'Party', 'Diğer'];
const XLSX = '.xlsx,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

function useSetup(ws, ver) {
  const [s, setS] = useState({ loading: true, error: null });
  const load = useCallback(async () => {
    const [im, du, ev] = await Promise.all([
      supabase.from('hotel_imports').select('*').eq('week_start', ws).maybeSingle(),
      supabase.from('duty_managers').select('*').gte('duty_date', todayStr()).order('duty_date').limit(7),
      supabase.from('hotel_events').select('*').gte('event_date', ws).lte('event_date', addDays(ws, 6)).order('event_date').order('start_time')
    ]);
    const error = im.error || du.error || ev.error;
    setS(error ? { loading: false, error } : { loading: false, error: null, imp: im.data, duty: du.data, events: ev.data });
  }, [ws]);
  useEffect(() => { load(); }, [load, ver]);
  return [s, load];
}

export function SetupScreen({ c, Head }) {
  const [ws, setWs] = useState(monday(todayStr()));
  const [d, reload] = useSetup(ws, c.ver);
  return (<>
    <Head page="setup" sub="Haftalık listeler ve etkinlikler · yalnızca Admin ve Manager" />
    <Field label="Hafta" hint={`${fmtD(ws)} – ${fmtD(addDays(ws, 6))}`}>
      <input type="date" className="auto" value={ws} onChange={e => e.target.value && setWs(monday(e.target.value))} />
    </Field>
    {d.loading ? <Loading rows={3} /> : d.error ? <LoadError error={d.error} onRetry={reload} /> : (<>
      <ReservationCard imp={d.imp} onDone={w => { setWs(w); reload(); }} />
      <DutyCard duty={d.duty} onDone={reload} />
      <EventsCard ws={ws} events={d.events} onDone={reload} />
    </>)}
  </>);
}

/* Dosya seçimi: önce okunur ve özetlenir, onaylanınca kaydedilir */
function useFile(parse) {
  const [s, setS] = useState({ data: null, name: '', err: '', busy: false });
  const [key, setKey] = useState(0);
  const pick = async e => {
    const f = e.target.files?.[0]; if (!f) return;
    setS({ data: null, name: f.name, err: '', busy: true });
    try { setS({ data: parse(await readWorkbook(await f.arrayBuffer())), name: f.name, err: '', busy: false }); }
    catch (x) { setS({ data: null, name: f.name, err: errText(x), busy: false }); }
  };
  const save = async (run, ok) => {
    setS(x => ({ ...x, busy: true, err: '' }));
    const { error } = await run();
    if (error) { setS(x => ({ ...x, busy: false, err: errText(error) })); return; }
    setS({ data: null, name: '', err: '', busy: false }); setKey(k => k + 1); ok();
  };
  return { ...s, key, pick, save };
}

function ReservationCard({ imp, onDone }) {
  const f = useFile(parseReservations);
  const p = f.data;
  const submit = () => f.save(
    () => supabase.rpc('import_reservations', { p: { week_start: p.weekStart, file_name: f.name, rows: p.rows } }),
    () => { toast('Rezervasyon listesi yüklendi.'); onDone(p.weekStart); });
  return (
    <div className="card">
      <h2>Rezervasyon listesi (haftalık)</h2>
      <p className="meta">{imp ? `Yüklü: ${imp.file_name} · ${imp.row_count} satır · ${fmtDT(imp.imported_at)}` : 'Bu hafta için liste yüklenmedi.'}</p>
      <Field label="Excel dosyası (.xlsx)" hint="Aynı haftanın eski listesi yenisiyle değiştirilir.">
        <input key={f.key} type="file" accept={XLSX} onChange={f.pick} disabled={f.busy} />
      </Field>
      <Msg>{f.err}</Msg>
      {p && (<>
        <div className="notice">Hafta: <b>{fmtD(p.weekStart)} – {fmtD(addDays(p.weekStart, 6))}</b> · {p.rows.length} satır · toplam {p.rooms} oda{p.skipped ? ` · tarihi okunamayan ${p.skipped} satır atlandı` : ''}</div>
        <div className="actions"><button type="button" className="btn" onClick={submit} disabled={f.busy}>Listeyi kaydet</button></div>
      </>)}
    </div>
  );
}

function DutyCard({ duty, onDone }) {
  const f = useFile(parseDuty);
  const p = f.data;
  const submit = () => f.save(
    () => supabase.from('duty_managers').upsert(p, { onConflict: 'duty_date' }),
    () => { toast('Nöbetçi müdür listesi yüklendi.'); onDone(); });
  return (
    <div className="card">
      <h2>Nöbetçi müdür listesi (aylık)</h2>
      {duty.length
        ? <table><thead><tr><th>Tarih</th><th>Ad Soyad</th><th>Görevi</th></tr></thead><tbody>{duty.map(x => <tr key={x.duty_date}><td>{fmtD(x.duty_date)}</td><td>{x.full_name}</td><td>{x.title}</td></tr>)}</tbody></table>
        : <p className="meta">Bugünden sonrası için nöbet kaydı yok.</p>}
      <Field label="Excel dosyası (.xlsx)" hint="Aynı tarihlerdeki kayıtlar güncellenir.">
        <input key={f.key} type="file" accept={XLSX} onChange={f.pick} disabled={f.busy} />
      </Field>
      <Msg>{f.err}</Msg>
      {p && (<>
        <div className="notice">{p.length} gün okundu: <b>{fmtD(p[0].duty_date)} – {fmtD(p[p.length - 1].duty_date)}</b></div>
        <div className="actions"><button type="button" className="btn" onClick={submit} disabled={f.busy}>Listeyi kaydet</button></div>
      </>)}
    </div>
  );
}

const blank = date => ({ id: null, venue: VENUES[0], kind: KINDS[0], event_date: date, start_time: '', title: '' });

function EventsCard({ ws, events, onDone }) {
  const today = todayStr();
  const first = today >= ws && today <= addDays(ws, 6) ? today : ws;
  const [v, setV] = useState(blank(first));
  const [busy, setBusy] = useState(false); const [err, setErr] = useState('');
  useEffect(() => { setV(blank(first)); }, [ws]); // eslint-disable-line react-hooks/exhaustive-deps
  const set = k => e => setV(x => ({ ...x, [k]: e.target.value }));

  const submit = async e => {
    e.preventDefault(); setErr('');
    if (!v.title.trim()) { setErr('Sanatçı / etkinlik adını yazın.'); return; }
    setBusy(true);
    const row = { venue: v.venue, kind: v.kind, event_date: v.event_date, start_time: v.start_time || null, title: v.title.trim() };
    const { error } = v.id ? await supabase.from('hotel_events').update(row).eq('id', v.id) : await supabase.from('hotel_events').insert(row);
    setBusy(false);
    if (error) { setErr(errText(error)); return; }
    toast(v.id ? 'Etkinlik güncellendi.' : 'Etkinlik eklendi.'); setV(blank(v.event_date)); onDone();
  };
  const remove = async x => {
    if (!(await ask({ title: 'Etkinlik silinsin mi?', body: `${x.venue} · ${x.title}`, confirm: 'Sil', danger: true }))) return;
    const { error } = await supabase.from('hotel_events').delete().eq('id', x.id);
    if (error) { toast('Silinemedi: ' + errText(error), { error: true }); return; }
    if (v.id === x.id) setV(blank(first));
    onDone();
  };

  return (
    <div className="card">
      <h2>Etkinlikler</h2>
      <form onSubmit={submit}>
        <Field label="Lokasyon"><select value={v.venue} onChange={set('venue')}>{VENUES.map(x => <option key={x}>{x}</option>)}</select></Field>
        <Field label="Tür"><select value={v.kind} onChange={set('kind')}>{KINDS.map(x => <option key={x}>{x}</option>)}</select></Field>
        <Field label="Tarih"><input type="date" required value={v.event_date} onChange={set('event_date')} /></Field>
        <Field label="Saat" optional><input type="time" value={v.start_time} onChange={set('start_time')} /></Field>
        <Field label="Sanatçı / etkinlik adı"><input value={v.title} onChange={set('title')} /></Field>
        <Msg>{err}</Msg>
        <div className="actions">
          <button type="submit" className="btn" disabled={busy}>{v.id ? 'Değişikliği kaydet' : 'Etkinlik ekle'}</button>
          {v.id && <button type="button" className="btn ghost" onClick={() => setV(blank(first))}>Vazgeç</button>}
        </div>
      </form>
      {events.length ? (
        <table>
          <thead><tr><th>Tarih</th><th>Lokasyon</th><th>Saat</th><th>Etkinlik</th><th><span className="meta">İşlem</span></th></tr></thead>
          <tbody>{events.map(x => (
            <tr key={x.id}>
              <td>{fmtD(x.event_date)}</td><td>{x.venue}</td><td>{x.start_time?.slice(0, 5) || '—'}</td><td>{x.title}</td>
              <td>
                <button type="button" className="btn ghost sm" onClick={() => setV({ ...x, start_time: x.start_time?.slice(0, 5) || '' })}>Düzenle</button>{' '}
                <button type="button" className="btn danger sm" onClick={() => remove(x)}>Sil</button>
              </td>
            </tr>
          ))}</tbody>
        </table>
      ) : <Empty title="Bu hafta etkinlik yok">Yukarıdaki formdan ekleyin.</Empty>}
    </div>
  );
}
