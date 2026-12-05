'use client';
/* Eğitim değerlendirmesi: yazılı test, öz değerlendirme, senaryolar, 100 puanlık final ve müdür onayı. */
import { useCallback, useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';
import { todayStr, addDays, fmtD, fmtDT } from '../lib/util';
import { Modal, Field, Msg, Loading, LoadError, toast, ask, errText } from './ui';
import { followupDue } from './trainingreport';

export const SECTIONS = [
  ['knowledge', 'Ürün ve operasyon bilgisi', 20], ['technical', 'Teknik beceri', 25], ['guest', 'Misafir hizmeti ve iletişim', 20],
  ['sop', 'SOP uyumu', 20], ['team', 'Ekip çalışması ve profesyonel davranış', 15],
];

function useEval(c, e) {
  const [s, setS] = useState({ loading: true });
  const load = useCallback(async () => {
    const by = t => supabase.from(t).select('*').eq('enrollment_id', e.id).order('id', { ascending: false });
    const [te, se, sr, as, sc, st, mi, qn, fu] = await Promise.all([
      by('training_test_attempts'), by('training_self_assessments'), by('training_scenario_results'), by('training_assessments'),
      supabase.from('training_scenarios').select('*').eq('program_id', e.program_id).order('created_at').order('id'),
      supabase.from('training_settings').select('*').single(),
      e.status === 'active' ? supabase.rpc('training_missing', { eid: e.id }) : Promise.resolve({ data: [] }),
      supabase.from('training_questions').select('id', { count: 'exact', head: true }).eq('program_id', e.program_id),
      by('training_followups'),
    ]);
    const error = [te, se, sr, as, sc, st, mi, qn, fu].find(r => r.error)?.error;
    setS(error ? { loading: false, error } : { loading: false, tests: te.data, selfs: se.data, results: sr.data, list: as.data, scenarios: sc.data, settings: st.data, missing: mi.data || [], questions: qn.count, followups: fu.data });
  }, [e.id, e.program_id, e.status]);
  useEffect(() => { load(); }, [load, c.ver, e.test_open]);
  return [s, load];
}

export function Evaluation({ c, e, reload: reloadAll, self }) {
  const [d, load] = useEval(c, e);
  const [form, setForm] = useState(null); // 'test' | 'self' | 'final' | 'followup'
  if (d.loading) return <Loading rows={2} />;
  if (d.error) return <LoadError error={d.error} onRetry={load} />;
  const active = e.status === 'active';
  const canEval = active && !self && e.user_id !== c.me.id && (c.isMgr || e.mentor_id === c.me.id);
  const isSelf = active && e.user_id === c.me.id;
  const refresh = async () => { await Promise.all([load(), reloadAll()]); };
  const call = async (fn, args, ok) => {
    const { error } = await supabase.rpc(fn, args);
    if (error) toast(errText(error), { error: true }); else if (ok) toast(ok);
    await refresh();
  };
  const test = d.tests[0]; const mine = d.selfs[0];
  const pending = d.list.find(a => a.passed && !a.decision);
  const decide = async (a, ok) => {
    if (ok) { if (await ask({ title: 'Final onay verilsin mi?', body: `${c.names[e.user_id]} bağımsız çalışabilir olarak kaydedilir.`, confirm: 'Onayla' })) await call('training_decide', { aid: a.id, p_approve: true }, 'Final onay verildi.'); return; }
    const note = await ask({ title: 'Değerlendirme geri gönderilsin mi?', label: 'Neden', input: '', confirm: 'Geri gönder' });
    if (note) await call('training_decide', { aid: a.id, p_approve: false, p_note: note });
  };

  const due = followupDue(e, d.followups);
  const canFollow = due && !self && e.user_id !== c.me.id && (c.isMgr || e.mentor_id === c.me.id);
  const early = due && todayStr() < addDays(due, -7);
  const ack = async f => {
    const note = await ask({ title: 'Değerlendirmeyi okudum', label: 'Görüşünüz (yoksa "Yok" yazın)', input: 'Yok', confirm: 'Onayla' });
    if (note) await call('training_followup_ack', { fid: f.id, p_comment: note }, 'Onayınız kaydedildi.');
  };

  return (
    <section>
      {e.status === 'completed' && (<>
        <h3>30. gün değerlendirmesi</h3>
        {d.followups.map(f => (
          <div key={f.id} className="titem">
            <div className="tbody">
              <b>{f.total} / 100</b> <span className={`badge ${f.outcome === 'ok' ? 'is-ok' : 'is-late'}`}>{f.outcome === 'ok' ? 'Beklentiyi karşılıyor' : 'Ek destek gerekli'}</span>
              <div className="meta">{SECTIONS.map(([k, l, max]) => `${l}: ${f[k]}/${max}`).join(' · ')}</div>
              {[['strengths', 'Güçlü yönler'], ['improve', 'Gelişim alanları'], ['action', 'Eylem planı']].map(([k, l]) => f[k] ? <div key={k} className="meta pre"><b>{l}:</b> {f[k]}</div> : null)}
              <div className="meta">{c.names[f.evaluator_id] || '—'} · {fmtDT(f.created_at)}{f.ack_at ? ` · Personel okudu: ${fmtDT(f.ack_at)} · ${f.ack_comment || ''}` : ' · Personel onayı bekliyor'}</div>
            </div>
            {e.user_id === c.me.id && !f.ack_at && <div className="tact"><button type="button" className="btn sm" onClick={() => ack(f)}>Okudum</button></div>}
          </div>
        ))}
        {due && <p className="meta">Sıradaki değerlendirme: <b>{fmtD(due)}</b>{early ? ` (${fmtD(addDays(due, -7))} tarihinden itibaren yapılabilir)` : ''}</p>}
        {canFollow && !early && <div className="actions"><button type="button" className="btn" onClick={() => setForm('followup')}>30. gün değerlendirmesi yap</button></div>}
      </>)}
      <h3>Yazılı test</h3>
      <div className="titem">
        <div className="tbody">
          {test ? <><b>%{test.pct}</b> <span className="meta">{test.correct}/{test.total} doğru · {fmtDT(test.created_at)} · {d.tests.length}. deneme</span></> : <span className="meta">{c.isMgr && d.questions === 0 ? 'Bu programda soru yok.' : 'Test henüz yapılmadı.'}</span>}
          {e.test_open && <div><span className="badge is-info">Test açık</span></div>}
        </div>
        <div className="tact">
          {isSelf && e.test_open && <button type="button" className="btn sm" onClick={() => setForm('test')}>Teste başla</button>}
          {canEval && <button type="button" className="btn ghost sm" onClick={() => call('training_set_test', { eid: e.id, p_open: !e.test_open })}>{e.test_open ? 'Testi kapat' : test ? 'Yeniden test aç' : 'Testi aç'}</button>}
        </div>
      </div>

      <h3>Öz değerlendirme</h3>
      <div className="titem">
        <div className="tbody">
          {mine ? <><div className="meta">{SECTIONS.map(([k, l]) => `${l}: ${mine[k]}/5`).join(' · ')}</div>{mine.comment && <div className="meta pre">{mine.comment}</div>}<div className="meta">{fmtDT(mine.created_at)}</div></> : <span className="meta">Henüz doldurulmadı.</span>}
        </div>
        {isSelf && <div className="tact"><button type="button" className="btn ghost sm" onClick={() => setForm('self')}>{mine ? 'Yeniden doldur' : 'Doldur'}</button></div>}
      </div>

      <h3>Senaryolar</h3>
      {canEval || (!self && d.scenarios.length > 0)
        ? (d.scenarios.length ? d.scenarios.map(s => <Scenario key={s.id} c={c} s={s} last={d.results.find(r => r.scenario_id === s.id)} canEval={canEval} onResult={(passed, note) => call('training_scenario_result', { eid: e.id, sid: s.id, p_passed: passed, p_note: note })} />) : <p className="meta">Bu programda senaryo yok.</p>)
        : d.results.length ? d.results.map(r => <div key={r.id} className="titem"><div className="tbody"><b>{r.title}</b>{r.note && <div className="meta pre">{r.note}</div>}</div><Result passed={r.passed} /></div>) : <p className="meta">Senaryo değerlendirmesi yok.</p>}

      <h3>Final değerlendirme</h3>
      {d.list.map(a => (
        <div key={a.id} className="titem">
          <div className="tbody">
            <b>{a.total} / 100</b> <Result passed={a.passed} />
            {a.decision === 'approved' && <> <span className="badge is-ok">Müdür onaylı · bağımsız çalışabilir</span></>}
            {a.decision === 'returned' && <> <span className="badge is-late">Geri gönderildi</span></>}
            <div className="meta">{SECTIONS.map(([k, l, max]) => `${l}: ${a[k]}/${max}`).join(' · ')}</div>
            {a.critical && <div className="err">Kritik hata: {a.critical}</div>}
            {a.note && <div className="meta pre">{a.note}</div>}
            <div className="meta">Eğitmen: {c.names[a.evaluator_id] || '—'} · {fmtDT(a.created_at)}{a.decided_at ? ` · Müdür: ${c.names[a.decided_by] || '—'} · ${fmtDT(a.decided_at)}` : ''}</div>
            {a.decision_note && <div className="meta pre">Müdür notu: {a.decision_note}</div>}
          </div>
          {a === pending && active && !self && c.isAdmin && e.user_id !== c.me.id && (a.evaluator_id === c.me.id
            ? <span className="meta">Onayı başka bir Admin / Manager vermeli.</span>
            : <div className="tact"><button type="button" className="btn sm" onClick={() => decide(a, true)}>Final onay</button><button type="button" className="btn ghost sm" onClick={() => decide(a, false)}>Geri gönder</button></div>)}
        </div>
      ))}
      {active && pending && <p><span className="badge is-info">Müdür onayı bekliyor</span></p>}
      {active && !pending && d.missing.length > 0 && <div className="notice is-warn"><span>Final değerlendirme için eksikler: {d.missing.join(' · ')}</span></div>}
      {canEval && !pending && d.missing.length === 0 && <div className="actions"><button type="button" className="btn" onClick={() => setForm('final')}>{d.list.length ? 'Yeniden değerlendir' : 'Final değerlendirme yap'}</button></div>}

      {form === 'test' && <Modal title="Yazılı test" onClose={() => setForm(null)}><TestForm eid={e.id} onDone={async () => { setForm(null); await refresh(); }} /></Modal>}
      {form === 'self' && <Modal title="Öz değerlendirme" onClose={() => setForm(null)}><SelfForm eid={e.id} onDone={async () => { setForm(null); await refresh(); }} /></Modal>}
      {form === 'followup' && <Modal title="30. gün değerlendirmesi" subtitle={c.names[e.user_id]} onClose={() => setForm(null)}><FollowupForm eid={e.id} onDone={async () => { setForm(null); await refresh(); }} /></Modal>}
      {form === 'final' && <Modal title="Final değerlendirme" subtitle={c.names[e.user_id]} onClose={() => setForm(null)}><FinalForm eid={e.id} settings={d.settings} test={test} onDone={async () => { setForm(null); await refresh(); }} /></Modal>}
    </section>
  );
}

const Result = ({ passed }) => <span className={`badge ${passed ? 'is-ok' : 'is-urgent'}`}>{passed ? 'Başarılı' : 'Tekrar eğitim'}</span>;

function Scenario({ c, s, last, canEval, onResult }) {
  const [note, setNote] = useState('');
  const send = async passed => { await onResult(passed, note); setNote(''); };
  return (
    <div className="titem">
      <div className="tbody">
        <b>{s.title}</b>
        <details><summary className="meta">Senaryo ve beklenen cevap</summary>
          {[['situation', 'Durum'], ['expected', 'Beklenen davranış'], ['procedure', 'Doğru prosedür'], ['mistakes', 'Kaçınılacak hatalar']].map(([k, l]) => s[k] ? <div key={k} className="meta pre"><b>{l}:</b> {s[k]}</div> : null)}
        </details>
        {last && <div><Result passed={last.passed} /> <span className="meta">{c.names[last.evaluator_id] || '—'} · {fmtDT(last.created_at)}{last.note ? ` · ${last.note}` : ''}</span></div>}
        {canEval && <input className="tnote" value={note} onChange={e => setNote(e.target.value)} placeholder="Not (isteğe bağlı)" aria-label={`${s.title}: not`} />}
      </div>
      {canEval && <div className="tact"><button type="button" className="btn sm" onClick={() => send(true)}>Başarılı</button><button type="button" className="btn ghost sm" onClick={() => send(false)}>Tekrar</button></div>}
    </div>
  );
}

function useSubmit(onDone) {
  const [busy, setBusy] = useState(false); const [err, setErr] = useState('');
  const submit = async (fn, args, ok) => {
    setBusy(true); setErr('');
    const { data, error } = await supabase.rpc(fn, args);
    setBusy(false);
    if (error) { setErr(errText(error)); return; }
    toast(ok(data)); await onDone();
  };
  return { busy, err, setErr, submit };
}

function TestForm({ eid, onDone }) {
  const [q, setQ] = useState(null); const [a, setA] = useState({});
  const s = useSubmit(onDone);
  useEffect(() => { supabase.rpc('training_test_questions', { eid }).then(({ data, error }) => (error ? s.setErr(errText(error)) : setQ(data))); }, [eid]); // eslint-disable-line react-hooks/exhaustive-deps
  const submit = e => {
    e.preventDefault();
    if (Object.keys(a).length < q.length) { s.setErr('Tüm soruları cevaplayın.'); return; }
    s.submit('training_test_submit', { eid, p_answers: a }, pct => `Test gönderildi. Sonuç: %${pct}`);
  };
  if (!q) return s.err ? <Msg>{s.err}</Msg> : <Loading rows={3} />;
  return (
    <form onSubmit={submit}>
      {q.map((x, n) => (
        <fieldset key={x.id}>
          <legend>{n + 1}. {x.question}</legend>
          {x.options.map((o, i) => <p key={i}><label className="tcheck"><input type="radio" name={x.id} checked={a[x.id] === i + 1} onChange={() => setA(v => ({ ...v, [x.id]: i + 1 }))} /> {o}</label></p>)}
        </fieldset>
      ))}
      <Msg>{s.err}</Msg>
      <div className="actions"><button type="submit" className="btn" disabled={s.busy}>Testi gönder</button></div>
    </form>
  );
}

function SelfForm({ eid, onDone }) {
  const [v, setV] = useState({ comment: '' }); const s = useSubmit(onDone);
  const set = k => e => setV(x => ({ ...x, [k]: e.target.value }));
  return (
    <form onSubmit={e => { e.preventDefault(); s.submit('training_self_assess', { eid, p: v }, () => 'Öz değerlendirme kaydedildi.'); }}>
      {SECTIONS.map(([k, l]) => <Field key={k} label={l} required><select value={v[k] || ''} onChange={set(k)}><option value="">Seçin</option>{[[1, 'Yetersiz'], [2, 'Gelişmeli'], [3, 'Yeterli'], [4, 'İyi'], [5, 'Çok iyi']].map(([n, t]) => <option key={n} value={n}>{n} · {t}</option>)}</select></Field>)}
      <Field label="Desteğe ihtiyaç duyduğum konular" optional><textarea rows={3} value={v.comment} onChange={set('comment')} /></Field>
      <Msg>{s.err}</Msg>
      <div className="actions"><button type="submit" className="btn" disabled={s.busy}>Kaydet</button></div>
    </form>
  );
}

function FollowupForm({ eid, onDone }) {
  const [v, setV] = useState({ outcome: '', strengths: '', improve: '', action: '' });
  const s = useSubmit(onDone);
  const set = k => e => setV(x => ({ ...x, [k]: e.target.value }));
  return (
    <form onSubmit={e => { e.preventDefault(); s.submit('training_followup', { eid, p: v }, () => '30. gün değerlendirmesi kaydedildi.'); }}>
      {SECTIONS.map(([k, l, max]) => <Field key={k} label={`${l} (0–${max})`} required><input type="number" min="0" max={max} step="1" value={v[k] ?? ''} onChange={set(k)} /></Field>)}
      <Field label="Güçlü yönler" optional><textarea rows={2} value={v.strengths} onChange={set('strengths')} /></Field>
      <Field label="Gelişim alanları" optional><textarea rows={2} value={v.improve} onChange={set('improve')} /></Field>
      <Field label="Sonuç" required><select value={v.outcome} onChange={set('outcome')}><option value="">Seçin</option><option value="ok">Beklentiyi karşılıyor</option><option value="support">Ek destek gerekli (30 gün sonra tekrar)</option></select></Field>
      <Field label="Eylem planı" required={v.outcome === 'support'} optional={v.outcome !== 'support'}><textarea rows={3} value={v.action} onChange={set('action')} /></Field>
      <Msg>{s.err}</Msg>
      <div className="actions"><button type="submit" className="btn" disabled={s.busy}>Kaydet</button></div>
    </form>
  );
}

function FinalForm({ eid, settings, test, onDone }) {
  const [v, setV] = useState({ knowledge: test ? Math.round(test.pct / 5) : '', critical: '', note: '' });
  const s = useSubmit(onDone);
  const set = k => e => setV(x => ({ ...x, [k]: e.target.value }));
  const total = SECTIONS.reduce((n, [k]) => n + (Number(v[k]) || 0), 0);
  return (
    <form onSubmit={e => { e.preventDefault(); s.submit('training_assess', { eid, p: v }, passed => (passed ? 'Başarılı. Müdür onayına gönderildi.' : 'Kaydedildi: tekrar eğitim gerekli.')); }}>
      <p className="meta">Geçme puanı {settings.pass_score} · her bölümde en az %{settings.section_min_pct} · kritik hata puandan bağımsız tekrar eğitim gerektirir.</p>
      {SECTIONS.map(([k, l, max]) => <Field key={k} label={`${l} (0–${max})`} required hint={k === 'knowledge' && test ? `Yazılı test %${test.pct}; öneri olarak dolduruldu.` : undefined}><input type="number" min="0" max={max} step="1" value={v[k] ?? ''} onChange={set(k)} /></Field>)}
      <Field label="Kritik hata"><select value={v.critical} onChange={set('critical')}><option value="">Yok</option>{settings.critical_failures.map(x => <option key={x}>{x}</option>)}</select></Field>
      <Field label="Eğitmen notu" optional><textarea rows={3} value={v.note} onChange={set('note')} /></Field>
      <p><b>Toplam: {total} / 100</b></p>
      <Msg>{s.err}</Msg>
      <div className="actions"><button type="submit" className="btn" disabled={s.busy}>Değerlendirmeyi kaydet</button></div>
    </form>
  );
}
