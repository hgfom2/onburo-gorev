'use client';
/* Eğitim raporu (Excel'e aktarılabilir) ve yazdır / PDF. */
import { useCallback, useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';
import { todayStr, addDays, fmtD, dateOf } from '../lib/util';
import { DOCS, docHtml, toCsv } from '../lib/trainingdocs';
import { Modal, Field, Msg, Loading, LoadError, Empty, errText } from './ui';

const STATUS = { active: 'Devam ediyor', completed: 'Tamamlandı', cancelled: 'İptal' };
const PAGE = 1000;
async function all(query) {
  const rows = [];
  for (let from = 0; ; from += PAGE) {
    const { data, error } = await query().range(from, from + PAGE - 1);
    if (error) throw error;
    rows.push(...data);
    if (data.length < PAGE) return rows;
  }
}

/* Sıradaki 30. gün değerlendirmesi (veritabanındaki training_followup_due ile aynı kural) */
export function followupDue(e, followups) {
  if (e.status !== 'completed') return null;
  const last = followups.filter(f => f.enrollment_id === e.id).sort((a, b) => b.id - a.id)[0];
  return last?.outcome === 'ok' ? null : addDays(dateOf(last?.created_at || e.completed_at), 30);
}

export function Report({ c, programs }) {
  const [s, setS] = useState({ loading: true });
  const [status, setStatus] = useState(''); const [pos, setPos] = useState('');
  const load = useCallback(async () => {
    try {
      const get = t => all(() => supabase.from(t).select('*').order('id'));
      const [enrollments, tests, assessments, followups] = await Promise.all(['training_enrollments', 'training_test_attempts', 'training_assessments', 'training_followups'].map(get));
      setS({ loading: false, enrollments, tests, assessments, followups });
    } catch (error) { setS({ loading: false, error }); }
  }, []);
  useEffect(() => { load(); }, [load, c.ver]);
  if (s.loading) return <Loading rows={3} />;
  if (s.error) return <LoadError error={s.error} onRetry={load} />;

  const last = (list, id) => list.filter(x => x.enrollment_id === id).sort((a, b) => b.id - a.id)[0];
  const rows = s.enrollments.map(e => {
    const p = programs.find(x => x.id === e.program_id); const t = last(s.tests, e.id); const a = last(s.assessments, e.id); const f = last(s.followups, e.id); const due = followupDue(e, s.followups);
    return {
      e, pos: p?.position, name: c.names[e.user_id] || '—',
      cells: [c.names[e.user_id] || '—', p?.title || '', c.names[e.mentor_id] || '', STATUS[e.status], fmtD(e.start_date),
        t ? `%${t.pct}` : '', a ? a.total : '', e.completed_at ? fmtD(dateOf(e.completed_at)) : '', f ? `${f.total} · ${f.outcome === 'ok' ? 'Karşılıyor' : 'Destek'}` : '', due ? fmtD(due) : ''],
      late: due && due <= todayStr(),
    };
  }).filter(r => (!status || r.e.status === status) && (!pos || r.pos === pos)).sort((a, b) => a.name.localeCompare(b.name, 'tr'));
  const head = ['Personel', 'Pozisyon', 'Eğitmen', 'Durum', 'Başlangıç', 'Test', 'Final puanı', 'Onay tarihi', '30. gün', 'Sıradaki değerlendirme'];
  const download = () => {
    const url = URL.createObjectURL(new Blob([toCsv([head, ...rows.map(r => r.cells)])], { type: 'text/csv;charset=utf-8' }));
    const a = Object.assign(document.createElement('a'), { href: url, download: `egitim-raporu-${todayStr()}.csv` });
    a.click(); setTimeout(() => URL.revokeObjectURL(url), 1000);
  };
  const positions = [...new Map(programs.map(p => [p.position, p.title]))];

  return (<>
    <div className="grid">
      <Field label="Durum"><select value={status} onChange={e => setStatus(e.target.value)}><option value="">Tümü</option>{Object.entries(STATUS).map(([k, l]) => <option key={k} value={k}>{l}</option>)}</select></Field>
      <Field label="Pozisyon"><select value={pos} onChange={e => setPos(e.target.value)}><option value="">Tümü</option>{positions.map(([k, l]) => <option key={k} value={k}>{l}</option>)}</select></Field>
    </div>
    {rows.length ? (<>
      <div className="actions"><button type="button" className="btn" onClick={download}>Excel'e aktar (CSV)</button></div>
      <div className="tscroll"><table>
        <thead><tr>{head.map(h => <th key={h}>{h}</th>)}</tr></thead>
        <tbody>{rows.map(r => <tr key={r.e.id}>{r.cells.map((v, i) => <td key={i}>{i === 9 && r.late ? <span className="badge is-late">{v}</span> : v}</td>)}</tr>)}</tbody>
      </table></div>
    </>) : <Empty title="Kayıt yok" />}
  </>);
}

/* Belge verisi basım anında okunur; yetkisi olmayan tablolar boş döner */
async function docData(c, program, e) {
  const own = t => (e ? all(() => supabase.from(t).select('*').eq('enrollment_id', e.id).order('id', { ascending: false })) : []);
  const bank = t => all(() => supabase.from(t).select('*').eq('program_id', program.id).order('created_at').order('id'));
  const [items, progress, scenarios, questions, tests, selfs, results, assessments, followups, set] = await Promise.all([
    all(() => supabase.from('training_items').select('*').eq('program_id', program.id).order('stage').order('day_no').order('sort').order('id')),
    e ? all(() => supabase.from('training_progress').select('*').eq('enrollment_id', e.id).order('item_id')) : [],
    bank('training_scenarios'), c.isMgr ? bank('training_questions') : [],
    own('training_test_attempts'), own('training_self_assessments'), own('training_scenario_results'), own('training_assessments'), own('training_followups'),
    supabase.from('training_settings').select('*').single(),
  ]);
  if (set.error) throw set.error;
  return { program, e, names: c.names, items, progress, scenarios, questions, tests, selfs, results, assessments, followups, settings: set.data };
}

function printHtml(html) {
  const frame = document.createElement('iframe');
  frame.setAttribute('aria-hidden', 'true'); frame.className = 'printframe';
  frame.onload = () => { frame.contentWindow.focus(); frame.contentWindow.print(); };
  frame.srcdoc = html;
  document.querySelectorAll('iframe.printframe').forEach(x => x.remove());
  document.body.appendChild(frame);
}

export function PrintButton({ c, program, e, label = 'Yazdır / PDF' }) {
  const [open, setOpen] = useState(false); const [busy, setBusy] = useState(null); const [err, setErr] = useState('');
  const mentor = e && e.mentor_id === c.me.id;
  // Soru kâğıdı yalnızca yöneticiye; senaryo cevapları yalnızca yönetici ve eğitmene
  const kinds = Object.keys(DOCS).filter(k => (k !== 'test' || c.isMgr) && (k !== 'scenario' || c.isMgr || mentor));
  const print = async k => {
    setBusy(k); setErr('');
    try { printHtml(docHtml(k, await docData(c, program, e))); } catch (x) { setErr(errText(x)); }
    setBusy(null);
  };
  return (<>
    <button type="button" className="btn ghost sm" onClick={() => setOpen(true)}>{label}</button>
    {open && (
      <Modal title="Yazdır / PDF" subtitle={e ? `${c.names[e.user_id]} · ${program.title}` : `${program.title} · boş form`} onClose={() => setOpen(false)}>
        <p className="meta">Yazdırma penceresinde hedef olarak “PDF olarak kaydet” seçilebilir.</p>
        <Msg>{err}</Msg>
        {kinds.map(k => <p key={k}><button type="button" className="btn ghost block" disabled={!!busy} onClick={() => print(k)}>{DOCS[k]}{busy === k ? ' …' : ''}</button></p>)}
      </Modal>
    )}
  </>);
}
