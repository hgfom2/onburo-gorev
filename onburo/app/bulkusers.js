'use client';
import { useEffect, useMemo, useRef, useState } from 'react';
import { GROUPS } from '../lib/util';
import { parseUsers } from '../lib/bulkusers';
import { Field, Msg, ask, toast, useModalClean } from './ui';

export function BulkUsers({ people, call, onAdded, onClose }) {
  const [text, setText] = useState(''); const [group, setGroup] = useState('receptionist');
  const [rows, setRows] = useState(null); // önizleme: PIN'ler bir kez üretilir
  const [busy, setBusy] = useState(false); const [done, setDone] = useState(false);
  const [copied, setCopied] = useState(false); const [msg, setMsg] = useState('');
  const alive = useRef(true); const clean = useModalClean();
  useEffect(() => { alive.current = true; return () => { alive.current = false; }; }, []);

  const valid = useMemo(() => (rows || []).filter(r => !r.error), [rows]);
  const added = (rows || []).filter(r => r.ok);

  const preview = () => {
    const list = parseUsers(text, people, group);
    if (!list.length) return setMsg('Listede satır yok.');
    if (list.length > 100) return setMsg('Tek seferde en fazla 100 kişi ekleyin.');
    setMsg(''); setRows(list);
  };

  // Mevcut /api/users POST'u sırayla çağrılır; bir satırın hatası diğerlerini durdurmaz
  const run = async () => {
    setBusy(true);
    for (const r of valid) {
      if (!alive.current) return; // pencere kapatıldıysa durur
      const err = await call('POST', { full_name: r.full_name, username: r.username, pin: r.pin, group: r.user_group });
      setRows(list => list.map(x => (x.no === r.no ? { ...x, ok: !err, error: err || '' } : x)));
    }
    setBusy(false); setDone(true); onAdded();
  };

  const copy = async () => {
    try {
      await navigator.clipboard.writeText(['İsim\tKullanıcı adı\tPIN', ...added.map(r => `${r.full_name}\t${r.username}\t${r.pin}`)].join('\n'));
      setCopied(true); clean(); toast('Liste kopyalandı.');
    } catch { setMsg('Kopyalanamadı. Tablodaki PIN\'leri elle not alın.'); }
  };

  const close = async () => {
    if (added.length && !copied && !(await ask({ title: 'PIN listesi kopyalanmadı', body: 'Pencere kapanınca PIN\'ler bir daha görüntülenemez.', confirm: 'Yine de kapat', cancel: 'Geri dön', danger: true }))) return;
    onClose();
  };

  if (!rows) return (<>
    <div className="grid">
      <Field label="Kullanıcı listesi" required wide hint="Her satıra bir kişi: İsim, Kullanıcı adı, Grup, PIN. Yalnızca isim zorunlu. Excel'den kopyalayıp yapıştırabilirsiniz.">
        <textarea rows={8} value={text} onChange={e => setText(e.target.value)} placeholder={'Ayşe Kaya\nMehmet Demir; mehmet.d; Bellboy'} data-autofocus />
      </Field>
      <Field label="Grubu yazılmayanlar için"><select value={group} onChange={e => setGroup(e.target.value)}>{Object.entries(GROUPS).map(([k, g]) => <option key={k} value={k}>{g.label}</option>)}</select></Field>
    </div>
    <Msg>{msg}</Msg>
    <div className="actions"><button type="button" className="btn" onClick={preview} disabled={!text.trim()}>Önizle</button><button type="button" className="btn ghost" onClick={onClose}>Vazgeç</button></div>
  </>);

  return (<>
    <p className="meta" role="status">{done ? `${added.length} kişi eklendi, ${rows.length - added.length} kişi eklenemedi. PIN listesini şimdi kopyalayın.` : `${valid.length} kişi eklenecek, ${rows.length - valid.length} satır atlanacak.`}</p>
    <table className="rtable">
      <thead><tr><th>İsim</th><th>Kullanıcı adı</th><th>Grup</th><th>PIN</th><th>Durum</th></tr></thead>
      <tbody>{rows.map(r => (
        <tr key={r.no}>
          <td className="lead">{r.full_name || `${r.no}. satır`}</td>
          <td data-label="Kullanıcı adı">{r.username}</td>
          <td data-label="Grup">{GROUPS[r.user_group]?.label || '—'}</td>
          <td data-label="PIN">{r.error ? '—' : r.pin}</td>
          <td data-label="Durum">{r.error ? <span className="err">{r.error}</span> : <span className={`badge ${r.ok ? 'is-ok' : ''}`}>{r.ok ? 'Eklendi' : 'Hazır'}</span>}</td>
        </tr>))}</tbody>
    </table>
    <Msg>{msg}</Msg>
    <div className="actions">
      {done ? (<>
        {added.length > 0 && <button type="button" className="btn" onClick={copy}>PIN listesini kopyala</button>}
        <button type="button" className="btn ghost" onClick={close}>Kapat</button>
      </>) : (<>
        <button type="button" className="btn" onClick={run} disabled={busy || !valid.length}>{busy ? 'Ekleniyor…' : `${valid.length} kullanıcıyı ekle`}</button>
        <button type="button" className="btn ghost" onClick={() => setRows(null)} disabled={busy}>Listeyi düzelt</button>
      </>)}
    </div>
  </>);
}
