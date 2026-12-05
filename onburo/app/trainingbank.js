'use client';
/* Program editörü: senaryolar, test soruları ve değerlendirme kuralları (Admin, Manager). */
import { useCallback, useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';
import { fmtDT } from '../lib/util';
import { Modal, Field, Msg, Loading, LoadError, Empty, toast, ask, errText } from './ui';

const TEXTS = [['situation', 'Durum'], ['expected', 'Beklenen davranış'], ['procedure', 'Doğru prosedür'], ['mistakes', 'Kaçınılacak hatalar']];

export function useBank(programId, ver) {
  const [s, setS] = useState({ loading: true });
  const load = useCallback(async () => {
    if (!programId) return;
    const get = t => supabase.from(t).select('*').eq('program_id', programId).order('created_at').order('id');
    const [sc, q] = await Promise.all([get('training_scenarios'), get('training_questions')]);
    const error = sc.error || q.error;
    setS(error ? { loading: false, error } : { loading: false, programId, scenarios: sc.data, questions: q.data });
  }, [programId]);
  useEffect(() => { load(); }, [load, ver]);
  return [s.programId && s.programId !== programId ? { loading: true } : s, load];
}

export function Bank({ kind, bank, reload, programId, isDraft }) {
  const [edit, setEdit] = useState(null);
  const isQ = kind === 'questions';
  const table = isQ ? 'training_questions' : 'training_scenarios';
  if (bank.loading) return <Loading rows={2} />;
  if (bank.error) return <LoadError error={bank.error} onRetry={reload} />;
  const rows = bank[kind];
  const remove = async x => {
    if (!(await ask({ title: isQ ? 'Soru silinsin mi?' : 'Senaryo silinsin mi?', body: isQ ? x.question : x.title, confirm: 'Sil', danger: true }))) return;
    const { error } = await supabase.from(table).delete().eq('id', x.id);
    if (error) toast('Silinemedi: ' + errText(error), { error: true });
    await reload();
  };
  const Form = isQ ? QuestionForm : ScenarioForm;
  return (<>
    {!isQ && rows.length < 10 && <p className="meta">{rows.length} senaryo var. Program hedefi en az 10.</p>}
    {isDraft && <div className="actions"><button type="button" className="btn" onClick={() => setEdit({})}>{isQ ? 'Soru ekle' : 'Senaryo ekle'}</button></div>}
    {rows.length ? rows.map((x, n) => (
      <div key={x.id} className="titem">
        <div className="tbody">
          <b>{n + 1}. {isQ ? x.question : x.title}</b>
          {isQ ? x.options.map((o, i) => <div key={i} className="meta">{i + 1 === x.correct ? '✓ ' : '– '}{o}</div>)
            : TEXTS.map(([k, l]) => x[k] ? <div key={k} className="meta pre"><b>{l}:</b> {x[k]}</div> : null)}
          {x.needs_confirm && <span className="badge is-late">[HOTEL MANAGEMENT TO CONFIRM]</span>}
        </div>
        {isDraft && <div className="tact"><button type="button" className="btn ghost sm" onClick={() => setEdit(x)}>Düzenle</button><button type="button" className="btn danger sm" onClick={() => remove(x)}>Sil</button></div>}
      </div>
    )) : <Empty title={isQ ? 'Soru yok' : 'Senaryo yok'}>{isDraft ? 'Yukarıdan ekleyin.' : 'Eklemek için yeni sürüm açın.'}</Empty>}
    {edit && <Modal title={isQ ? 'Soru' : 'Senaryo'} onClose={() => setEdit(null)}><Form item={edit} onSave={async row => {
      const { error } = edit.id ? await supabase.from(table).update(row).eq('id', edit.id) : await supabase.from(table).insert({ ...row, program_id: programId });
      if (error) return errText(error);
      toast('Kaydedildi.'); await reload(); setEdit(null); return '';
    }} /></Modal>}
  </>);
}

const Confirm = ({ v, setV }) => <p><label className="tcheck"><input type="checkbox" checked={!!v.needs_confirm} onChange={e => setV(x => ({ ...x, needs_confirm: e.target.checked }))} /> Otel yönetimi onayı bekliyor</label></p>;

function ScenarioForm({ item, onSave }) {
  const [v, setV] = useState({ title: '', ...item }); const [err, setErr] = useState('');
  const set = k => e => setV(x => ({ ...x, [k]: e.target.value }));
  const submit = async e => {
    e.preventDefault();
    if (!v.title.trim()) { setErr('Senaryo başlığını yazın.'); return; }
    const row = { title: v.title.trim(), needs_confirm: !!v.needs_confirm };
    for (const [k] of TEXTS) row[k] = v[k]?.trim() || null;
    setErr(await onSave(row));
  };
  return (
    <form onSubmit={submit}>
      <Field label="Başlık" required><input value={v.title} onChange={set('title')} data-autofocus /></Field>
      {TEXTS.map(([k, l]) => <Field key={k} label={l}><textarea rows={3} value={v[k] || ''} onChange={set(k)} /></Field>)}
      <Confirm v={v} setV={setV} />
      <Msg>{err}</Msg>
      <div className="actions"><button type="submit" className="btn">Kaydet</button></div>
    </form>
  );
}

function QuestionForm({ item, onSave }) {
  const [v, setV] = useState({ question: '', ...item, text: (item.options || []).join('\n'), correct: item.correct || 1 }); const [err, setErr] = useState('');
  const options = v.text.split('\n').map(x => x.trim()).filter(Boolean);
  const submit = async e => {
    e.preventDefault();
    if (!v.question.trim()) { setErr('Soruyu yazın.'); return; }
    if (options.length < 2 || options.length > 6) { setErr('2 ile 6 arasında seçenek yazın.'); return; }
    if (v.correct > options.length) { setErr('Doğru cevabı seçin.'); return; }
    setErr(await onSave({ question: v.question.trim(), options, correct: Number(v.correct), needs_confirm: !!v.needs_confirm }));
  };
  return (
    <form onSubmit={submit}>
      <Field label="Soru" required><textarea rows={2} value={v.question} onChange={e => setV(x => ({ ...x, question: e.target.value }))} data-autofocus /></Field>
      <Field label="Seçenekler" hint="Her satıra bir seçenek."><textarea rows={4} value={v.text} onChange={e => setV(x => ({ ...x, text: e.target.value }))} /></Field>
      <Field label="Doğru cevap"><select value={v.correct} onChange={e => setV(x => ({ ...x, correct: Number(e.target.value) }))}>{options.map((o, i) => <option key={i} value={i + 1}>{o}</option>)}</select></Field>
      <Confirm v={v} setV={setV} />
      <Msg>{err}</Msg>
      <div className="actions"><button type="submit" className="btn">Kaydet</button></div>
    </form>
  );
}

export function RulesCard({ c }) {
  const [s, setS] = useState(null); const [err, setErr] = useState('');
  const load = useCallback(async () => {
    const { data, error } = await supabase.from('training_settings').select('*').single();
    if (error) { setErr(errText(error)); return; }
    setErr(''); setS({ ...data, text: data.critical_failures.join('\n') });
  }, []);
  useEffect(() => { load(); }, [load]);
  if (!s) return <Msg>{err}</Msg>;
  const set = k => e => setS(x => ({ ...x, [k]: e.target.value }));
  const save = async e => {
    e.preventDefault();
    const { error } = await supabase.from('training_settings').update({
      pass_score: Number(s.pass_score), section_min_pct: Number(s.section_min_pct), critical_failures: s.text.split('\n').map(x => x.trim()).filter(Boolean),
      confirmed: true, confirmed_by: c.me.id, confirmed_at: new Date().toISOString(),
    }).eq('id', true);
    if (error) { setErr(errText(error)); return; }
    toast('Değerlendirme kuralları onaylandı.'); await load();
  };
  return (
    <details className="card" open={!s.confirmed}>
      <summary><b>Değerlendirme kuralları</b> {s.confirmed ? <span className="badge is-ok">Onaylı · {fmtDT(s.confirmed_at)}</span> : <span className="badge is-late">Yönetim onayı bekliyor</span>}</summary>
      <form onSubmit={save}>
        <div className="grid">
          <Field label="Geçme puanı (100 üzerinden)"><input type="number" min="1" max="100" required value={s.pass_score} onChange={set('pass_score')} /></Field>
          <Field label="Bölüm alt sınırı (%)"><input type="number" min="0" max="100" required value={s.section_min_pct} onChange={set('section_min_pct')} /></Field>
        </div>
        <Field label="Kritik hatalar" hint="Her satıra bir madde. Görülürse puandan bağımsız tekrar eğitim."><textarea rows={4} value={s.text} onChange={set('text')} /></Field>
        <Msg>{err}</Msg>
        <div className="actions"><button type="submit" className="btn">Onayla ve kaydet</button></div>
      </form>
    </details>
  );
}
