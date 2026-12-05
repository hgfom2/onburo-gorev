'use client';
/* Eğitim (onboarding): Eğitimim / Eğittiklerim / Takip (yönetici + süpervizör) / Programlar (Admin, Manager). */
import { useCallback, useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';
import { todayStr, addDays, fmtD, fmtDT } from '../lib/util';
import { Modal, Field, Segmented, Msg, Loading, LoadError, Empty, toast, ask, errText } from './ui';
import { Evaluation } from './trainingeval';
import { useBank, Bank, RulesCard } from './trainingbank';
import { Report, PrintButton, followupDue } from './trainingreport';

export const POSITIONS = {
  buggy: 'Buggy Driver', bellboy: 'Bellboy', rezidans: 'Rezidans Resepsiyonisti', santral: 'Santral (Call Center)',
  resepsiyon: 'Resepsiyonist', shift_leader: 'Shift Leader', fo_supervisor: 'Ön Büro Supervisor',
};
const STAGES = { 1: 'Ön hazırlık', 2: 'Otel oryantasyonu', 3: 'Departman oryantasyonu', 4: 'İşbaşı eğitimi', 5: 'Bağımsız çalışma değerlendirmesi' };
const STATUS = { draft: 'Taslak', published: 'Yayında', archived: 'Arşiv' };
const DETAILS = [['objective', 'Öğrenme hedefi'], ['activity', 'Uygulama'], ['outcome', 'Beklenen sonuç'], ['method', 'Değerlendirme yöntemi']];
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

const chunks = list => Array.from({ length: Math.ceil(list.length / 100) }, (_, i) => list.slice(i * 100, i * 100 + 100));
const ordered = items => [...items].sort((a, b) => a.stage - b.stage || a.day_no - b.day_no || a.sort - b.sort || a.topic.localeCompare(b.topic, 'tr'));

const dueSoon = (e, d) => { const due = followupDue(e, d.followups); return !!due && due <= addDays(todayStr(), 7); };

function useTraining(ver) {
  const [s, setS] = useState({ loading: true });
  const load = useCallback(async () => {
    try {
      const [programs, enrollments] = await Promise.all([
        all(() => supabase.from('training_programs').select('*').order('position').order('version', { ascending: false })),
        all(() => supabase.from('training_enrollments').select('*').in('status', ['active', 'completed']).order('start_date').order('id')),
      ]);
      const pids = [...new Set(enrollments.map(e => e.program_id).concat(programs.filter(p => p.status !== 'archived').map(p => p.id)))];
      const eids = enrollments.map(e => e.id);
      const [items, progress, followups] = await Promise.all([
        pids.length ? all(() => supabase.from('training_items').select('*').in('program_id', pids).order('id')) : [],
        Promise.all(chunks(eids).map(ids => all(() => supabase.from('training_progress').select('*').in('enrollment_id', ids).order('enrollment_id').order('item_id')))).then(r => r.flat()),
        all(() => supabase.from('training_followups').select('id,enrollment_id,outcome,created_at').order('id')),
      ]);
      setS({ loading: false, programs, enrollments, items, progress, followups });
    } catch (error) { setS({ loading: false, error }); }
  }, []);
  useEffect(() => { load(); }, [load, ver]);
  return [s, load];
}

/* Bir atamanın maddeleri, durumu ve sayıları */
function detail(d, e) {
  const program = d.programs.find(p => p.id === e.program_id);
  const today = todayStr();
  const rows = ordered(d.items.filter(i => i.program_id === e.program_id)).map(i => {
    const p = d.progress.find(x => x.enrollment_id === e.id && x.item_id === i.id);
    const date = i.day_no ? addDays(e.start_date, i.day_no - 1) : addDays(e.start_date, -1);
    return { ...i, p, date, done: !!p?.approved_at, waiting: !!p?.self_done_at && !p?.approved_at, late: e.status === 'active' && !p?.approved_at && date < today };
  });
  const done = rows.filter(r => r.done).length;
  return { program, rows, done, total: rows.length, pct: rows.length ? Math.round(done * 100 / rows.length) : 0, waiting: rows.filter(r => r.waiting).length, late: rows.filter(r => r.late).length };
}

async function run(fn, args, reload, ok) {
  const { error } = await supabase.rpc(fn, args);
  if (error) toast(errText(error), { error: true });
  else if (ok) toast(ok);
  await reload();
  return !error;
}

export function TrainingScreen({ c, Head }) {
  const [d, reload] = useTraining(c.ver);
  const [tab, setTab] = useState(null);
  const mine = d.enrollments?.filter(e => e.user_id === c.me.id) || [];
  // Tamamlananlardan yalnızca 30. gün değerlendirmesi yaklaşanlar eğitmen listesinde kalır
  const mentored = d.enrollments?.filter(e => e.mentor_id === c.me.id && (e.status === 'active' || dueSoon(e, d))) || [];
  const tabs = [
    ['mine', 'Eğitimim'],
    mentored.length && ['mentor', `Eğittiklerim (${mentored.length})`],
    c.isMgr && ['track', 'Takip'],
    c.isMgr && ['report', 'Rapor'],
    c.isAdmin && ['programs', 'Programlar'],
  ].filter(Boolean);
  const fallback = mine.length ? 'mine' : c.isMgr ? 'track' : mentored.length ? 'mentor' : 'mine';
  const view = tabs.some(t => t[0] === tab) ? tab : fallback;
  return (<>
    <Head page="training" sub="Oryantasyon, işbaşı eğitimi ve eğitmen onayı" />
    {d.loading ? <Loading rows={3} /> : d.error ? <LoadError error={d.error} onRetry={reload} /> : (<>
      {tabs.length > 1 && <p><Segmented label="Eğitim görünümü" value={view} options={tabs} onChange={setTab} /></p>}
      {view === 'mine' && (mine.length
        ? mine.map(e => <Enrollment key={e.id} c={c} d={d} e={e} reload={reload} self />)
        : <Empty title="Size atanmış bir eğitim yok">Eğitim ataması yönetici veya süpervizör tarafından yapılır.</Empty>)}
      {view === 'mentor' && mentored.map(e => <Enrollment key={e.id} c={c} d={d} e={e} reload={reload} collapsed />)}
      {view === 'track' && <Tracking c={c} d={d} reload={reload} />}
      {view === 'report' && <Report c={c} programs={d.programs} />}
      {view === 'programs' && <><RulesCard c={c} /><Programs c={c} d={d} reload={reload} /></>}
    </>)}
  </>);
}

function Enrollment({ c, d, e, reload, self, collapsed }) {
  const x = detail(d, e);
  const [open, setOpen] = useState(!collapsed);
  return (
    <div className="card">
      <h2>{self ? x.program?.title : c.names[e.user_id]} {!self && <span className="badge">{x.program?.title}</span>}</h2>
      <Summary c={c} e={e} x={x} />
      {collapsed && <div className="actions"><button type="button" className="btn ghost sm" aria-expanded={open} onClick={() => setOpen(!open)}>{open ? 'Maddeleri gizle' : 'Maddeleri göster'}</button></div>}
      {open && <Body c={c} d={d} e={e} x={x} reload={reload} self={self} />}
    </div>
  );
}

export const MARK = '[HOTEL MANAGEMENT TO CONFIRM]';

function Handbook({ text }) {
  if (!text) return null;
  return <details className="thandbook"><summary><b>Pozisyon rehberi</b></summary><div className="pre">{text}</div></details>;
}

function Body({ c, e, x, reload, self }) {
  const [part, setPart] = useState(e.status === 'completed' ? 'eval' : 'items');
  return (<>
    {x.program && <div className="actions"><PrintButton c={c} program={x.program} e={e} /></div>}
    <Handbook text={x.program?.handbook} />
    <p><Segmented label="Bölüm" value={part} options={[['items', 'Maddeler'], ['eval', 'Değerlendirme']]} onChange={setPart} /></p>
    {part === 'items' ? <Items c={c} e={e} x={x} reload={reload} self={self} /> : <Evaluation c={c} e={e} reload={reload} self={self} />}
  </>);
}

function Summary({ c, e, x }) {
  return (<>
    <p className="meta">Eğitmen: {c.names[e.mentor_id] || '—'} · Başlangıç: {fmtD(e.start_date)} · Süre: {x.program?.duration_days} gün</p>
    <progress className="tprogress" max={x.total || 1} value={x.done} aria-label="Onaylanan madde" />
    <p className="meta">
      {x.done} / {x.total} madde onaylı (%{x.pct}){' '}
      {x.waiting > 0 && <span className="badge is-info">{x.waiting} onay bekliyor</span>}{' '}
      {x.late > 0 && <span className="badge is-late">{x.late} geciken</span>}{' '}
      {e.status === 'completed' ? <span className="badge is-ok">Tamamlandı · bağımsız çalışabilir · {fmtDT(e.completed_at)}</span>
        : x.total > 0 && x.done === x.total && <span className="badge is-ok">Maddeler tamam</span>}
    </p>
  </>);
}

function Items({ c, e, x, reload, self }) {
  const [busy, setBusy] = useState(null);
  const canApprove = e.status === 'active' && !self && e.user_id !== c.me.id && (c.isMgr || e.mentor_id === c.me.id);
  const act = async (id, fn, args) => { setBusy(id); await run(fn, { eid: e.id, iid: id, ...args }, reload); setBusy(null); };
  return Object.keys(STAGES).map(Number).map(stage => {
    const rows = x.rows.filter(r => r.stage === stage);
    if (!rows.length) return null;
    return (
      <section key={stage}>
        <h3>{STAGES[stage]} <span className="badge">{rows.filter(r => r.done).length}/{rows.length}</span></h3>
        {rows.map(r => (
          <div key={r.id} className="titem">
            <div className="tbody">
              <b>{r.topic}</b>
              <div className="meta">{r.day_no ? `${r.day_no}. gün` : 'İşe başlamadan'} · {fmtD(r.date)}{r.trainer ? ` · ${r.trainer}` : ''}</div>
              <Details item={r} />
              <div>
                {r.done ? <span className="badge is-ok">Onaylandı · {c.names[r.p.approved_by] || '—'} · {fmtDT(r.p.approved_at)}</span>
                  : r.waiting ? <span className="badge is-info">Eğitmen onayı bekliyor</span>
                  : r.late ? <span className="badge is-late">Planlanan gün geçti</span> : null}
              </div>
              {r.p?.note && <div className="meta pre">Not: {r.p.note}</div>}
            </div>
            <div className="tact">
              {self && e.status === 'active' && r.stage > 1 && !r.done && <button type="button" className={`btn sm ${r.waiting ? 'ghost' : ''}`} disabled={busy === r.id} onClick={() => act(r.id, 'training_mark', { done: !r.waiting })}>{r.waiting ? 'Geri al' : 'Tamamladım'}</button>}
              {canApprove && (r.done
                ? <button type="button" className="btn ghost sm" disabled={busy === r.id} onClick={async () => { if (await ask({ title: 'Onay geri alınsın mı?', body: r.topic, confirm: 'Geri al', danger: true })) act(r.id, 'training_approve', { ok: false }); }}>Onayı geri al</button>
                : <button type="button" className="btn sm" disabled={busy === r.id} onClick={() => act(r.id, 'training_approve', { ok: true })}>Onayla</button>)}
            </div>
          </div>
        ))}
      </section>
    );
  });
}

function Details({ item }) {
  const rows = DETAILS.filter(([k]) => item[k]);
  if (!rows.length) return null;
  return <details><summary className="meta">Ayrıntı</summary>{rows.map(([k, l]) => <div key={k} className="meta pre"><b>{l}:</b> {item[k]}</div>)}</details>;
}

/* ---------- Takip ve atama ---------- */
function Tracking({ c, d, reload }) {
  const [openId, setOpenId] = useState(null);
  const [adding, setAdding] = useState(false);
  const [status, setStatus] = useState('active');
  const everyone = d.enrollments.map(e => ({ e, x: detail(d, e) }));
  const list = everyone.filter(l => l.e.status === status);
  const cur = everyone.find(l => l.e.id === openId);
  return (<>
    <p><Segmented label="Durum" value={status} options={[['active', 'Devam eden'], ['completed', 'Tamamlanan']]} onChange={setStatus} /></p>
    <div className="actions"><button type="button" className="btn" onClick={() => setAdding(true)}>Eğitim başlat</button></div>
    {list.length ? (
      <div className="tscroll"><table>
        <thead><tr><th>Personel</th><th>Pozisyon</th><th>Eğitmen</th><th>İlerleme</th><th>Durum</th><th><span className="sr">İşlem</span></th></tr></thead>
        <tbody>{list.map(({ e, x }) => (
          <tr key={e.id}>
            <td>{c.names[e.user_id]}</td><td>{x.program?.title}</td><td>{c.names[e.mentor_id] || <span className="badge is-late">Eğitmen yok</span>}</td>
            <td className="nowrap">%{x.pct} · {x.done}/{x.total}</td>
            <td>{dueSoon(e, d) && <span className="badge is-late">30. gün: {fmtD(followupDue(e, d.followups))}</span>} {x.waiting > 0 && <span className="badge is-info">{x.waiting} onay</span>} {x.late > 0 && <span className="badge is-late">{x.late} geciken</span>}</td>
            <td><button type="button" className="btn ghost sm" onClick={() => setOpenId(e.id)}>Aç</button></td>
          </tr>
        ))}</tbody>
      </table></div>
    ) : status === 'active' ? <Empty title="Devam eden eğitim yok">“Eğitim başlat” ile bir personele program atayın.</Empty> : <Empty title="Tamamlanan eğitim yok" />}
    {adding && <Modal title="Eğitim başlat" onClose={() => setAdding(false)}><EnrollForm c={c} d={d} reload={reload} onDone={() => setAdding(false)} /></Modal>}
    {cur && (
      <Modal title={c.names[cur.e.user_id]} subtitle={cur.x.program?.title} onClose={() => setOpenId(null)}>
        <Summary c={c} e={cur.e} x={cur.x} />
        {cur.e.status === 'active' && cur.e.user_id !== c.me.id && <Manage c={c} e={cur.e} reload={reload} onClosed={() => setOpenId(null)} />}
        <Body key={cur.e.id} c={c} e={cur.e} x={cur.x} reload={reload} />
      </Modal>
    )}
  </>);
}

const staff = c => c.people.filter(p => p.active);

function Manage({ c, e, reload, onClosed }) {
  const cancel = async () => {
    const reason = await ask({ title: 'Eğitim iptal edilsin mi?', label: 'İptal nedeni', input: '', confirm: 'Eğitimi iptal et', danger: true });
    if (reason && await run('training_update_enrollment', { eid: e.id, p_mentor: e.mentor_id, p_cancel_reason: reason }, reload, 'Eğitim iptal edildi.')) onClosed();
  };
  return (
    <div className="grid">
      <Field label="Eğitmen"><select value={e.mentor_id || ''} onChange={ev => ev.target.value && run('training_update_enrollment', { eid: e.id, p_mentor: ev.target.value }, reload, 'Eğitmen değiştirildi.')}>
        <option value="">Seçin</option>
        {staff(c).filter(p => p.id !== e.user_id).map(p => <option key={p.id} value={p.id}>{c.names[p.id]}</option>)}
      </select></Field>
      <div className="field"><button type="button" className="btn danger sm" onClick={cancel}>Eğitimi iptal et</button></div>
    </div>
  );
}

function EnrollForm({ c, d, reload, onDone }) {
  const published = d.programs.filter(p => p.status === 'published');
  const [v, setV] = useState({ user: '', program: '', mentor: '', start: todayStr() });
  const [busy, setBusy] = useState(false); const [err, setErr] = useState('');
  const set = k => e => setV(x => ({ ...x, [k]: e.target.value }));
  const submit = async e => {
    e.preventDefault(); setBusy(true); setErr('');
    const { error } = await supabase.rpc('training_enroll', { p_user: v.user, p_program: v.program, p_mentor: v.mentor, p_start: v.start });
    setBusy(false);
    if (error) { setErr(errText(error)); return; }
    toast('Eğitim başlatıldı.'); await reload(); onDone();
  };
  if (!published.length) return <Empty title="Yayında program yok">Admin veya Manager önce “Programlar” sekmesinden bir program yayınlamalı.</Empty>;
  const people = skip => staff(c).filter(p => p.id !== skip).map(p => <option key={p.id} value={p.id}>{c.names[p.id]}</option>);
  return (
    <form onSubmit={submit}>
      <Field label="Personel" required><select value={v.user} onChange={set('user')}><option value="">Seçin</option>{people(v.mentor)}</select></Field>
      <Field label="Program" required><select value={v.program} onChange={set('program')}><option value="">Seçin</option>{published.map(p => <option key={p.id} value={p.id}>{p.title} · v{p.version} · {p.duration_days} gün</option>)}</select></Field>
      <Field label="Eğitmen" required><select value={v.mentor} onChange={set('mentor')}><option value="">Seçin</option>{people(v.user)}</select></Field>
      <Field label="İşe / eğitime başlama" required><input type="date" value={v.start} onChange={set('start')} /></Field>
      <Msg>{err}</Msg>
      <div className="actions"><button type="submit" className="btn" disabled={busy}>Eğitimi başlat</button></div>
    </form>
  );
}

/* ---------- Program editörü ---------- */
function Programs({ c, d, reload }) {
  const [part, setPart] = useState('items');
  const [pos, setPos] = useState('resepsiyon');
  const versions = d.programs.filter(p => p.position === pos);
  const draft = versions.find(p => p.status === 'draft'); const live = versions.find(p => p.status === 'published');
  const [which, setWhich] = useState('draft');
  const cur = (which === 'draft' ? draft : live) || draft || live;
  const [edit, setEdit] = useState(null);
  const items = cur ? ordered(d.items.filter(i => i.program_id === cur.id)) : [];
  const [bank, reloadBank] = useBank(cur?.id, c.ver);
  const waits = i => i.needs_confirm || JSON.stringify(i).includes(MARK);
  const pending = items.concat(bank.scenarios || [], bank.questions || []).filter(waits).length + (cur?.handbook?.includes(MARK) ? 1 : 0);
  const [book, setBook] = useState(false);
  const isDraft = cur?.status === 'draft';

  const publish = async () => {
    if (await ask({ title: 'Program yayınlansın mı?', body: live ? 'Önceki sürüm arşivlenir. Devam eden eğitimler eski sürümle sürer.' : 'Yayınlanan sürüm değiştirilemez; değişiklik için yeni sürüm açılır.', confirm: 'Yayınla' }))
      if (await run('training_publish', { pid: cur.id }, reload, 'Program yayınlandı.')) setWhich('published');
  };
  const newVersion = async () => { if (await run('training_new_version', { pid: live.id }, reload, 'Yeni taslak oluşturuldu.')) setWhich('draft'); };
  const duration = async e => {
    const n = Number(e.target.value);
    if (!(n >= 1 && n <= 120) || n === cur.duration_days) return;
    const { error } = await supabase.from('training_programs').update({ duration_days: n }).eq('id', cur.id);
    if (error) toast(errText(error), { error: true });
    await reload();
  };
  const remove = async i => {
    if (!(await ask({ title: 'Madde silinsin mi?', body: i.topic, confirm: 'Sil', danger: true }))) return;
    const { error } = await supabase.from('training_items').delete().eq('id', i.id);
    if (error) toast('Silinemedi: ' + errText(error), { error: true });
    await reload();
  };

  return (<>
    <Field label="Pozisyon"><select value={pos} onChange={e => setPos(e.target.value)}>{Object.entries(POSITIONS).map(([k, l]) => <option key={k} value={k}>{l}</option>)}</select></Field>
    {draft && live && <p><Segmented label="Sürüm" value={cur.status} options={[['draft', `Taslak v${draft.version}`], ['published', `Yayında v${live.version}`]]} onChange={setWhich} /></p>}
    {!cur ? <Empty title="Program yok" /> : (
      <div className="card">
        <h2>{cur.title} <span className={`badge ${isDraft ? 'is-new' : 'is-ok'}`}>{STATUS[cur.status]} · v{cur.version}</span></h2>
        {isDraft
          ? <Field label="Süre (gün)"><input key={`${cur.id}-${cur.duration_days}`} type="number" min="1" max="120" className="auto" defaultValue={cur.duration_days} onBlur={duration} /></Field>
          : <p className="meta">Süre: {cur.duration_days} gün</p>}
        {isDraft && pending > 0 && <div className="notice is-warn">{pending} kayıt onay bekliyor. Her birinde [HOTEL MANAGEMENT TO CONFIRM] yazan kısmı otel kuralıyla değiştirip işareti kaldırın.</div>}
        <Handbook text={cur.handbook} />
        <div className="actions">
          {isDraft && <button type="button" className="btn ghost sm" onClick={() => setBook(true)}>Rehberi düzenle</button>}
          <PrintButton c={c} program={cur} label="Boş formları yazdır" />
          {isDraft && part === 'items' && <button type="button" className="btn" onClick={() => setEdit({ stage: 4, day_no: 4, sort: items.length + 1 })}>Madde ekle</button>}
          {isDraft && <button type="button" className="btn ghost" onClick={publish} disabled={pending > 0}>Yayınla</button>}
          {!isDraft && !draft && <button type="button" className="btn" onClick={newVersion}>Değiştirmek için yeni sürüm</button>}
        </div>
        <p><Segmented label="İçerik" value={part} options={[['items', `Maddeler (${items.length})`], ['scenarios', `Senaryolar (${bank.scenarios?.length ?? '…'})`], ['questions', `Test soruları (${bank.questions?.length ?? '…'})`]]} onChange={setPart} /></p>
        {part !== 'items' && <Bank kind={part} bank={bank} reload={reloadBank} programId={cur.id} isDraft={isDraft} />}
        {part === 'items' && Object.keys(STAGES).map(Number).map(stage => {
          const rows = items.filter(i => i.stage === stage);
          if (!rows.length) return null;
          return (
            <section key={stage}>
              <h3>{STAGES[stage]}</h3>
              {rows.map(i => (
                <div key={i.id} className="titem">
                  <div className="tbody">
                    <b>{i.topic}</b>
                    <div className="meta">{i.day_no ? `${i.day_no}. gün` : 'İşe başlamadan'}{i.trainer ? ` · ${i.trainer}` : ''}</div>
                    <Details item={i} />
                    {i.needs_confirm && <span className="badge is-late">[HOTEL MANAGEMENT TO CONFIRM]</span>}
                  </div>
                  {isDraft && <div className="tact"><button type="button" className="btn ghost sm" onClick={() => setEdit(i)}>Düzenle</button><button type="button" className="btn danger sm" onClick={() => remove(i)}>Sil</button></div>}
                </div>
              ))}
            </section>
          );
        })}
      </div>
    )}
    {book && <Modal title="Pozisyon rehberi" onClose={() => setBook(false)}><HandbookForm program={cur} reload={reload} onDone={() => setBook(false)} /></Modal>}
    {edit && <Modal title={edit.id ? 'Maddeyi düzenle' : 'Madde ekle'} onClose={() => setEdit(null)}><ItemForm item={edit} programId={cur.id} reload={reload} onDone={() => setEdit(null)} /></Modal>}
  </>);
}

function HandbookForm({ program, reload, onDone }) {
  const [v, setV] = useState(program.handbook || ''); const [err, setErr] = useState('');
  const submit = async e => {
    e.preventDefault();
    const { error } = await supabase.from('training_programs').update({ handbook: v.trim() || null }).eq('id', program.id);
    if (error) { setErr(errText(error)); return; }
    toast('Rehber kaydedildi.'); await reload(); onDone();
  };
  return (
    <form onSubmit={submit}>
      <Field label="Görev amacı, sorumluluklar, standartlar, koordinasyon"><textarea rows={18} value={v} onChange={e => setV(e.target.value)} /></Field>
      <Msg>{err}</Msg>
      <div className="actions"><button type="submit" className="btn">Kaydet</button></div>
    </form>
  );
}

function ItemForm({ item, programId, reload, onDone }) {
  const [v, setV] = useState({ topic: '', trainer: 'Eğitmen', objective: '', activity: '', outcome: '', method: '', needs_confirm: false, ...item });
  const [busy, setBusy] = useState(false); const [err, setErr] = useState('');
  const set = k => e => setV(x => ({ ...x, [k]: e.target.value }));
  const submit = async e => {
    e.preventDefault(); setErr('');
    if (!v.topic.trim()) { setErr('Eğitim konusunu yazın.'); return; }
    setBusy(true);
    const row = { program_id: programId, stage: Number(v.stage), day_no: Number(v.stage) === 1 ? 0 : Math.max(1, Number(v.day_no) || 1), sort: v.sort, topic: v.topic.trim(), needs_confirm: v.needs_confirm };
    for (const k of ['trainer', ...DETAILS.map(x => x[0])]) row[k] = v[k]?.trim() || null;
    const { error } = item.id ? await supabase.from('training_items').update(row).eq('id', item.id) : await supabase.from('training_items').insert(row);
    setBusy(false);
    if (error) { setErr(errText(error)); return; }
    toast('Madde kaydedildi.'); await reload(); onDone();
  };
  return (
    <form onSubmit={submit}>
      <Field label="Eğitim konusu" required><input value={v.topic} onChange={set('topic')} data-autofocus /></Field>
      <div className="grid">
        <Field label="Aşama"><select value={v.stage} onChange={set('stage')}>{Object.entries(STAGES).map(([k, l]) => <option key={k} value={k}>{l}</option>)}</select></Field>
        {Number(v.stage) !== 1 && <Field label="Gün"><input type="number" min="1" max="120" value={v.day_no || 1} onChange={set('day_no')} /></Field>}
        <Field label="Eğitmen"><input value={v.trainer || ''} onChange={set('trainer')} /></Field>
      </div>
      {DETAILS.map(([k, l]) => <Field key={k} label={l} optional><textarea rows={2} value={v[k] || ''} onChange={set(k)} /></Field>)}
      <p><label className="tcheck"><input type="checkbox" checked={v.needs_confirm} onChange={e => setV(x => ({ ...x, needs_confirm: e.target.checked }))} /> Otel yönetimi onayı bekliyor</label></p>
      <Msg>{err}</Msg>
      <div className="actions"><button type="submit" className="btn" disabled={busy}>Kaydet</button></div>
    </form>
  );
}
