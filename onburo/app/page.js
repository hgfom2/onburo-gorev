'use client';
import { useEffect, useState, useCallback, useRef } from 'react';
import { supabase, setReadOnly } from '../lib/supabase';
import { RolesScreen, previewProfile } from './roles';
import { usePermissions, canFor } from './perms';
import { todayStr, opDayStr, addDays, monday, SHIFT_END, NIGHT_END, dateOf, shiftDateOf, timeOf, fmtD, fmtDT, toLocalInput, occursOn, dueFor, zonedIso, GROUPS, LEVELS, powerOf, canTake } from '../lib/util';
import { GroupsScreen } from './groups';
import { HandoverScreen, HandoverBanner, nowShift } from './handover';
import { AuditScreen } from './audit';
import { UsageScreen, usePresence } from './usage';
import { PlanScreen } from './plan';
import { SetupScreen } from './setup';
import { OpsScreen } from './ops';
import { useAnnouncements, AnnouncementsScreen, UrgentPopup } from './announce';
import { NotifyPrompt, notifyAssigned } from './notify';
import { SettingsScreen } from './settings';
import { useAccountPrefs, useAutoLogout } from '../lib/prefs';
import { TASK_SELECT, itemsOf, cashOf, ItemsList, ItemsEditor, CashInfo, CashForm } from './checklist';
import { BulkUsers } from './bulkusers';
import { Shell, PAGES, allowed, useHashPage } from './shell';
import { Icon, Modal, Menu, Field, Segmented, SearchBox, Msg, Loading, LoadError, Empty, Toasts, AskHost, toast, ask, errText, useModalClean, DateInput, TimeInput } from './ui';

const SHIFTS = { A: 'A Vardiyası (08:00-16:00)', B: 'B Vardiyası (16:00-00:00)', C: 'C Vardiyası (gece: ertesi gün 00:01-08:00)' };
const SHIFT_NAME = k => SHIFTS[k].split(' (')[0];
const SHIFT_SHORT = { A: 'A · 08–16', B: 'B · 16–24', C: 'C · 00–08' };
const NIGHT_HINT = 'C vardiyası gecedir: ertesi gün 00:01–08:00.';
// Yeni görevin varsayılan son tarihi: seçili vardiyanın bitişi (C: sıradaki 08:00)
const autoDue = (shift, tomorrow) => {
  const day = tomorrow ? addDays(todayStr(), 1) : shift === 'C' ? addDays(opDayStr(), 1) : todayStr();
  return `${day}T${SHIFT_END[shift]}`;
};
const nameOf = p => p.full_name || p.username;
const lower = s => String(s || '').toLocaleLowerCase('tr');
const initials = n => String(n || '').trim().split(/\s+/).filter(Boolean).map((w, i, a) => (i === 0 || i === a.length - 1 ? w[0] : '')).join('').toLocaleUpperCase('tr').slice(0, 2);
const goto = k => { window.location.hash = k; };
const groupName = p => GROUPS[p.user_group]?.label || GROUPS[p.role]?.label || p.role;
const DAYS = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
const REPEATS = { none: 'Tek seferlik', daily: 'Her gün', weekly: 'Haftanın belirli günleri', monthly_first: 'Her ayın ilk günü', monthly_last: 'Her ayın son günü' };
const CAT_COLORS = { 'Operasyon': '#1f5bc4', 'İdari': '#c62828', 'Misafir&Takip': '#e0a800', 'Checklist': '#2e7d32', 'Yönetim': '#6a1b9a', 'Grup': '#00838f' };
const KINDS = { normal: 'Normal görev', cash_handover: 'Kasa devri' };
const isChecklist = (c, t) => c.catList.find(k => k.id === t.category_id)?.name === 'Checklist';
const catColor = (catList, id) => CAT_COLORS[catList.find(c => c.id === id)?.name] || '#6b7280';
const repeatText = t => t.recurrence === 'weekly' ? (t.weekdays || []).map(d => DAYS[d - 1]).join(', ') : REPEATS[t.recurrence];
const byDue = (a, b) => (a.status !== 'open') - (b.status !== 'open') || new Date(a.due_at || 0) - new Date(b.due_at || 0);

/* Supabase tek istekte en fazla 1000 satır döndürür; sayfa sayfa hepsini al.
   Hata olursa fırlatılır: boş liste "görev yok" gibi görünmesin. */
const PAGE = 1000;
async function fetchAll(make) {
  let all = [];
  for (let from = 0; ; from += PAGE) {
    const { data, error } = await make().order('id').range(from, from + PAGE - 1);
    if (error) throw error;
    if (!data) break;
    all = all.concat(data);
    if (data.length < PAGE) break;
  }
  return all;
}

/* Yükleme / hata / veri durumu. deps değişince eski veri gösterilmez; yenilemede hata olursa eski veri ekranda kalır */
function useLoad(load, ver, deps, empty = []) {
  const key = JSON.stringify(deps);
  const [state, setState] = useState({ data: empty, key: null, ok: false, error: null });
  const [attempt, setAttempt] = useState(0);
  useEffect(() => {
    let live = true;
    load().then(data => { if (live) setState({ data, key, ok: true, error: null }); })
      .catch(error => { if (live) setState(s => ({ data: s.key === key && s.ok ? s.data : empty, key, ok: s.key === key && s.ok, error })); });
    return () => { live = false; };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [ver, attempt, key]);
  const loading = state.key !== key;
  const retry = () => { setState(s => ({ ...s, key: null, error: null })); setAttempt(a => a + 1); };
  const setData = f => setState(s => ({ ...s, data: f(s.data) }));
  return { data: loading ? empty : state.data, loading, ok: !loading && state.ok, error: loading ? null : state.error, retry, setData };
}

function Loaded({ s, children, rows }) {
  if (s.loading) return <Loading rows={rows} />;
  if (s.error && !s.ok) return <LoadError error={s.error} onRetry={s.retry} />;
  return (<>
    {s.error && <div className="notice is-warn" role="alert">Güncelleme alınamadı; aşağıdaki liste eski olabilir. <button type="button" className="btn ghost sm" onClick={s.retry}>Tekrar dene</button></div>}
    {children}
  </>);
}

/* Her ekran kendi görev listesini ve not sayılarını tutar (ortak state yok, eski cevaplar yok sayılır) */
function useTaskScreen(base, load, deps) {
  const s = useLoad(load, base.ver, deps);
  // Veritabanı yöneticiye her şeyi verir; önizlemede yönetim kategorisi ayrıca gizlenir
  const tasks = base.preview && !base.isMgr ? s.data.filter(t => !base.catList.find(k => k.id === t.category_id)?.mgr_only) : s.data;
  const [noteCounts, setNoteCounts] = useState({});
  const ids = tasks.map(t => t.id).join(',');
  useEffect(() => {
    if (!ids) { setNoteCounts({}); return; }
    let live = true;
    const list = ids.split(','); const chunks = [];
    for (let i = 0; i < list.length; i += 100) chunks.push(list.slice(i, i + 100));
    Promise.all(chunks.map(ch => supabase.from('task_notes').select('task_id').in('task_id', ch))).then(rs => {
      if (!live) return;
      const m = {}; rs.forEach(r => (r.data || []).forEach(x => { m[x.task_id] = (m[x.task_id] || 0) + 1; })); setNoteCounts(m);
    });
    return () => { live = false; };
  }, [ids, base.ver]);
  const patch = (id, f) => s.setData(ts => ts.map(x => x.id === id ? { ...x, ...f } : x));
  return [tasks, { ...base, noteCounts, patch }, s];
}

function PageHead({ page, title, sub, children }) {
  return (
    <div className="pagehead">
      <div>
        <h1>{title || PAGES[page].label}</h1>
        {sub && <p className="meta">{sub}</p>}
      </div>
      {children && <div className="pageactions">{children}</div>}
    </div>
  );
}

/* ---------- Giriş ---------- */
function Login() {
  const [mode, setMode] = useState('pin');
  const [u, setU] = useState(''); const [pin, setPin] = useState('');
  const [email, setEmail] = useState(''); const [pw, setPw] = useState('');
  const [err, setErr] = useState(''); const [busy, setBusy] = useState(false);
  const go = async e => {
    e.preventDefault(); setErr(''); setBusy(true);
    try {
      if (mode === 'pin') {
        const r = await fetch('/api/login', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ username: u, pin }) });
        const j = await r.json().catch(() => ({}));
        if (!r.ok) setErr(j.error || 'Giriş başarısız.');
        else await supabase.auth.setSession({ access_token: j.access_token, refresh_token: j.refresh_token });
      } else {
        const { error } = await supabase.auth.signInWithPassword({ email, password: pw });
        if (error) setErr(/fetch|network/i.test(error.message) ? errText(error) : 'E-posta veya şifre hatalı.');
      }
    } catch (x) { setErr(errText(x)); }
    setBusy(false);
  };
  return (
    <main className="centered">
      <form className="login" onSubmit={go}>
        <span className="logo lg" aria-hidden="true">GS</span>
        <h1>Önbüro Görevler</h1>
        <p className="meta">Grand Sapphire</p>
        {mode === 'pin' ? (<>
          <Field label="Kullanıcı adı"><input value={u} onChange={e => setU(e.target.value)} autoComplete="username" autoCapitalize="none" spellCheck={false} autoFocus required /></Field>
          <Field label="PIN"><input type="password" inputMode="numeric" maxLength={6} value={pin} onChange={e => setPin(e.target.value.replace(/\D/g, ''))} autoComplete="current-password" required /></Field>
        </>) : (<>
          <Field label="E-posta"><input type="email" value={email} onChange={e => setEmail(e.target.value)} autoComplete="email" required /></Field>
          <Field label="Şifre"><input type="password" value={pw} onChange={e => setPw(e.target.value)} autoComplete="current-password" required /></Field>
        </>)}
        <Msg>{err}</Msg>
        <button className="btn block" disabled={busy}>{busy ? 'Giriş yapılıyor…' : 'Giriş yap'}</button>
        <button type="button" className="linkbtn" onClick={() => { setErr(''); setMode(mode === 'pin' ? 'mail' : 'pin'); }}>{mode === 'pin' ? 'E-posta ile giriş (ilk yönetici)' : 'Kullanıcı adı ve PIN ile giriş'}</button>
      </form>
    </main>
  );
}

/* ---------- Görev kartı ve gruplar ---------- */
function Task({ t, c, who, showCat, inShift, fold }) {
  const cancelled = t.status === 'cancelled';
  const late = t.status === 'open' && t.due_at && new Date(t.due_at) < new Date();
  const mine = t.assignee === c.me.id; const n = c.noteCounts[t.id] || 0;
  const items = itemsOf(t);
  const cash = t.kind === 'cash_handover'; const hasItems = items.length > 0;
  const fresh = !t.template_id && !t.group_id && t.status === 'open';
  const follow = c.catList.find(k => k.id === t.category_id)?.name === 'Misafir&Takip'; // takip: vardiyadan bağımsız, başlangıç–bitiş günleri arası
  const left = items.filter(i => !i.done).length;
  const pending = hasItems && t.status !== 'done' && left > 0; // alt maddeler bitmeden ana görev tamamlanamaz
  // Veritabanı kurallarıyla aynı: yetkisi olmayan kişide kutu kapalı görünür (kayıt zaten reddedilir)
  const h = cashOf(t);
  const canAct = c.isMgr || mine || t.created_by === c.me.id || items.some(i => i.assignee === c.me.id) || (h && (h.giver === c.me.id || h.receiver === c.me.id));
  const lvl = t.level || 1; const tooHard = !c.isAdmin && powerOf(c.myProfile) < lvl; // rol gücü derece için yetersiz
  // Kasa devri dışındaki görevi herkes tamamlayabilir; tamamlananı yalnızca ilgilisi veya tamamlayan geri alır
  const canTick = canAct || (!cash && (t.status !== 'done' || t.completed_by === c.me.id));
  const locked = cancelled || pending || tooHard || (!canTick && !cash);
  const why = cancelled ? 'İptal edilmiş görev' : tooHard ? `Bu görev derece ${lvl}; rol gücünüz ${powerOf(c.myProfile)}` : pending ? 'Önce tüm alt maddeleri tamamlayın' : !canTick && !cash ? 'Tamamlanan görevi yalnızca tamamlayan, sorumlusu veya yönetim geri alabilir' : undefined;
  const onCheck = () => (cash && t.status !== 'done' ? c.edit({ kind: 'cash', data: t }) : c.toggle(t, c.patch));
  const cat = c.catList.find(k => k.id === t.category_id);
  const mgrOnly = !!cat?.mgr_only;
  // Yönetim görevleri resepsiyoniste atanamaz (atanırsa kişi görevi göremez)
  const choices = c.people.filter(p => p.id === t.assignee || (p.active && canTake(p, lvl) && !(mgrOnly && p.role === 'receptionist')));
  const due = !t.due_at ? fmtD(t.due_date) : dateOf(t.due_at) === todayStr() ? timeOf(t.due_at) : fmtDT(t.due_at);
  return (
    <article className={`task ${t.status === 'done' ? 'done' : ''} ${cancelled ? 'cancelled' : ''} ${late ? 'late' : ''}`}>
      <label className="check" title={why}>
        <input type="checkbox" checked={t.status === 'done'} disabled={locked} onChange={onCheck} aria-label={`Tamamlandı: ${t.title}`} />
      </label>
      <div className="task-body">
        <div className="t">{t.title}</div>
        {t.description && <div className="desc">{t.description}</div>}
        <div className="chips">
          {late && <span className="badge is-late">Gecikti</span>}
          {cancelled && <span className="badge">İptal edildi</span>}
          {fresh && <span className="badge is-new">Yeni</span>}
          {lvl > 1 && <span className="badge" title={`Görev derecesi ${lvl} (1 basit, 5 en zor)`}>Derece {lvl}</span>}
          {cash && <span className="badge is-info">Kasa devri</span>}
          {t.auto_assigned && t.assignee && !cancelled && <span className="badge" title="Shift planına göre otomatik atandı. Elle değiştirirseniz işaret kalkar ve plan bu göreve bir daha dokunmaz.">Plana göre</span>}
          <span className="meta">
            {follow ? `Takip · ${fmtD(t.due_date)} – ${fmtD(t.due_at ? dateOf(t.due_at) : t.due_date)}` : `${inShift ? '' : `${SHIFT_NAME(t.shift)} · `}Son: ${due}`}
          </span>
          {showCat && cat && <span className="meta"><span className="dot" style={{ background: catColor(c.catList, cat.id) }} />{cat.name}</span>}
          {hasItems && !fold && <span className="meta progress-text">{items.length - left}/{items.length} madde</span>}
          {c.isMgr && !cancelled ? (
            <span className="assign-chip">
              {t.assignee && c.names[t.assignee] && <span className="avatar" aria-hidden="true">{initials(c.names[t.assignee])}</span>}
              <select className={`assign ${!t.assignee && !hasItems ? 'is-empty' : ''} ${t.assignee ? 'has-avatar' : ''}`} value={t.assignee || ''} onChange={e => c.assign(t, e.target.value, c.patch)} aria-label={`Sorumlu: ${t.title}`}>
                <option value="" disabled>{hasItems ? 'Ana sorumlu yok' : 'Kişi ata…'}</option>
                {choices.map(p => <option key={p.id} value={p.id}>{nameOf(p)}</option>)}
              </select>
            </span>
          ) : who && (t.assignee || !hasItems) && <span className="meta">{c.names[t.assignee] || 'Atanmamış'}</span>}
        </div>
        {t.status === 'done' && t.completed_at && (
          <div className="desc">✓ {c.names[t.completed_by] || 'Bilinmiyor'} · {dateOf(t.completed_at) === t.due_date ? timeOf(t.completed_at) : fmtDT(t.completed_at)}</div>
        )}
        {cancelled && <div className="desc">İptal sebebi: {t.cancel_reason}{t.cancelled_by ? ` (${c.names[t.cancelled_by] || ''})` : ''}</div>}
        {pending && !cancelled && t.kind === 'normal' && <div className="hint">Tüm maddeler işaretlenince görev kendiliğinden tamamlanır.</div>}
        <ItemsList t={t} c={c} fold={fold} />
        {cash && <CashInfo t={t} c={c} />}
      </div>
      <div className="acts">
        {n > 0 && <button type="button" className="btn quiet notes-btn" aria-label={`Notlar (${n})`} title="Notlar" onClick={() => c.edit({ kind: 'notes', data: t })}>
          <Icon name="note" /><span>{n}</span>
        </button>}
        {c.isMgr && cancelled && <button type="button" className="btn ghost sm" onClick={() => c.reopen(t)}>Yeniden aç</button>}
        <Menu label={`İşlemler: ${t.title}`} items={[
          !n && { label: c.isMgr || mine ? 'Not ekle' : 'Notlar', onClick: () => c.edit({ kind: 'notes', data: t }) },
          c.isMgr && { label: 'Düzenle', onClick: () => c.edit({ kind: 'task', data: t }) },
          (c.isMgr || mine || t.created_by === c.me.id) && t.status === 'open' && { label: 'Görevi iptal et', danger: true, onClick: () => c.edit({ kind: 'cancel', data: t }) },
        ]} />
      </div>
    </article>
  );
}

function ByCategory({ list, c, who, inShift, fold }) {
  const known = c.catList.map(k => [k, list.filter(t => t.category_id === k.id)]);
  const none = list.filter(t => !c.catList.some(k => k.id === t.category_id));
  const groups = [...known, [{ id: null, name: 'Kategorisiz' }, none]].filter(([, l]) => l.length);
  return groups.map(([k, l]) => {
    const title = <><span className="dot" style={{ background: catColor(c.catList, k.id) }} />{k.name}</>;
    const cards = () => [...l].sort(byDue).map(t => <Task key={t.id} t={t} c={c} who={who} inShift={inShift} fold={fold} />);
    return fold ? <FoldGroup key={`${fold.key}-${k.id ?? 'none'}`} title={k.name} color={catColor(c.catList, k.id)} list={l} force={fold.force || fold.closed}>{cards}</FoldGroup> : (
      <div key={k.id ?? 'none'} className="grp">
        <h3 className="grph">{title} <span className="count-quiet">{l.length}</span></h3>
        {cards()}
      </div>
    );
  });
}

/* Açılır/kapanır kategori: açık görevi olan açık, hepsi biten kapalı başlar */
function FoldGroup({ title, color, list, force, children }) {
  const [own, setOpen] = useState(() => list.some(t => t.status === 'open'));
  const open = force || own;
  const active = list.filter(t => t.status !== 'cancelled');
  const done = active.filter(t => t.status === 'done').length;
  const late = list.filter(t => t.status === 'open' && t.due_at && new Date(t.due_at) < new Date()).length;
  return (
    <div className="grp">
      <h3 className="grph">
        <button type="button" className="foldbtn" style={{ '--cat': color }} aria-expanded={open} onClick={() => setOpen(!open)}>
          <Icon name={open ? 'down' : 'right'} size={16} />{title}
          <span className="count-quiet">{done}/{active.length}</span>
          {late > 0 && <span className="badge is-late">{late} gecikti</span>}
        </button>
      </h3>
      {open && children()}
    </div>
  );
}

/* Bir grubun görevleri (Gruplar sekmesi) */
function GroupTasks({ g, base }) {
  const [tasks, c, s] = useTaskScreen(base, () => fetchAll(() => supabase.from('tasks').select(TASK_SELECT).eq('group_id', g.id).order('due_at')), [g.id]);
  return (
    <Loaded s={s} rows={2}>
      {!tasks.length ? <p className="meta">Bu grup için görev yok.</p> : <div className="list">{[...tasks].sort(byDue).map(t => <Task key={t.id} t={t} c={c} who />)}</div>}
    </Loaded>
  );
}

/* Sıra: şablondan üretilmeyen (yeni) görevler en üstte, Checklist kategorisi en altta */
function Sections({ list, c, who, inShift, fold }) {
  const fresh = list.filter(t => !t.template_id && !t.group_id);
  const rest = list.filter(t => t.template_id || t.group_id);
  const other = rest.filter(t => !isChecklist(c, t));
  const chk = rest.filter(t => isChecklist(c, t));
  return (<>
    {fresh.length > 0 && (
      <div className="grp">
        <h3 className="grph is-new">Yeni görevler <span className="count-quiet">{fresh.length}</span></h3>
        {[...fresh].sort(byDue).map(t => <Task key={t.id} t={t} c={c} who={who} inShift={inShift} fold={fold} />)}
      </div>
    )}
    <ByCategory list={other} c={c} who={who} inShift={inShift} fold={fold} />
    <ByCategory list={chk} c={c} who={who} inShift={inShift} fold={fold} />
  </>);
}

function ShiftGroups({ list, c, who, now, fold }) {
  return Object.keys(SHIFTS).map(s => {
    const l = list.filter(t => t.shift === s);
    return l.length > 0 && (
      <section key={s} className="shiftblock">
        <h2>{SHIFT_NAME(s)} <span className="meta">{s === 'C' ? 'gece: ertesi gün 00:01–08:00' : SHIFTS[s].split('(')[1].slice(0, -1)}</span>{now === s && <span className="badge is-info">Şu an</span>}</h2>
        <Sections list={l} c={c} who={who} inShift fold={fold} />
      </section>
    );
  });
}

/* ---------- Ana uygulama ---------- */
function Main() {
  const [session, setSession] = useState(undefined);
  const [me, setMe] = useState(null);
  const [meLoaded, setMeLoaded] = useState(false);
  const hashPage = useHashPage();
  const [people, setPeople] = useState([]);
  const [catList, setCatList] = useState([]);
  const [loadErr, setLoadErr] = useState('');
  const [ver, setVer] = useState(0);
  const [editing, setEditing] = useState(null);
  const [unCount, setUnCount] = useState(0);
  const [preview, setPreview] = useState(null); // { group, userId }

  useEffect(() => {
    supabase.auth.getSession().then(({ data }) => setSession(data.session));
    const { data: sub } = supabase.auth.onAuthStateChange((_e, s) => setSession(s));
    return () => sub.subscription.unsubscribe();
  }, []);

  const loadPeople = useCallback(async () => {
    if (!session) return;
    const [p, k] = await Promise.all([supabase.from('profiles').select('id,full_name,username,role,active,user_group,power').order('full_name'), supabase.from('categories').select('*').order('id')]);
    if (p.error) { setLoadErr(p.error.message); setMeLoaded(true); return; }
    setLoadErr(''); setPeople(p.data || []); setCatList(k.data || []);
    setMe((p.data || []).find(x => x.id === session.user.id) || null);
    setMeLoaded(true);
  }, [session]);
  useEffect(() => { if (!session) { setMe(null); setMeLoaded(false); setEditing(null); setReadOnly(false); setPreview(null); return; } loadPeople(); }, [session, loadPeople]);
  useEffect(() => { setEditing(null); }, [hashPage]);

  const realAdmin = !!me && me.active && me.role === 'admin';
  const pv = preview && realAdmin ? preview : null;
  const view = pv ? previewProfile(pv, people) : me;
  const isMgr = !!view && view.active && (view.role === 'admin' || view.role === 'supervisor');
  const isAdmin = !!view && view.active && view.role === 'admin';
  const [permRows, reloadPerms] = usePermissions(me?.active ? me.id : null, ver);
  const can = canFor(permRows, view);
  usePresence(session && me?.active && !pv ? me.id : null); // kullanım takibi: önizlemede kayıt bırakılmaz
  const startPreview = p => { setReadOnly(true); setEditing(null); setPreview(p); goto('mine'); };
  const stopPreview = () => { setReadOnly(false); setEditing(null); setPreview(null); goto('roles'); };

  useEffect(() => {
    if (!isMgr) return;
    // Alt maddeleri olan checklist görevlerinin ana görevi atamasızdır; onlar "atanmamış" sayılmaz
    const mt = catList.find(k => k.name === 'Misafir&Takip')?.id;
    supabase.from('tasks').select('id, category_id, task_items(id)').is('assignee', null).eq('status', 'open')
      .then(({ data }) => setUnCount((data || []).filter(t => !(t.task_items || []).length && t.category_id !== mt).length));
  }, [isMgr, ver, catList]);

  // Canlı yenileme: başkasının değişikliği (görev/not) gelince ekranlar yeniden yüklenir
  useEffect(() => {
    if (!session) return;
    let timer;
    const kick = () => { clearTimeout(timer); timer = setTimeout(() => setVer(v => v + 1), 800); };
    const ch = supabase.channel('live-tasks')
      .on('postgres_changes', { event: '*', schema: 'public', table: 'tasks' }, p => { notifyAssigned(p, session.user.id); kick(); })
      .on('postgres_changes', { event: '*', schema: 'public', table: 'task_notes' }, kick)
      .on('postgres_changes', { event: '*', schema: 'public', table: 'task_items' }, kick)
      .on('postgres_changes', { event: '*', schema: 'public', table: 'cash_handovers' }, kick)
      .on('postgres_changes', { event: '*', schema: 'public', table: 'beo_groups' }, kick)
      .on('postgres_changes', { event: '*', schema: 'public', table: 'handover_notes' }, kick)
      .on('postgres_changes', { event: '*', schema: 'public', table: 'leave_requests' }, kick)
      .on('postgres_changes', { event: '*', schema: 'public', table: 'hotel_imports' }, kick)
      .on('postgres_changes', { event: '*', schema: 'public', table: 'duty_managers' }, kick)
      .on('postgres_changes', { event: '*', schema: 'public', table: 'hotel_events' }, kick)
      .on('postgres_changes', { event: '*', schema: 'public', table: 'hotel_vip_rules' }, kick)
      .subscribe();
    const onVis = () => { if (document.visibilityState === 'visible') kick(); };
    document.addEventListener('visibilitychange', onVis);
    const poll = setInterval(kick, 5 * 60e3); // bağlantı koparsa yedek
    return () => { clearTimeout(timer); clearInterval(poll); document.removeEventListener('visibilitychange', onVis); supabase.removeChannel(ch); };
  }, [session]);

  const ann = useAnnouncements(me?.active ? me.id : null, ver);
  const account = useAccountPrefs(session === undefined ? undefined : session?.user.id || null);
  useAutoLogout(!!session, () => { signOut('local'); toast('İşlem yapılmadığı için oturum kapatıldı.'); });

  const names = Object.fromEntries(people.map(p => [p.id, p.full_name || p.username || p.email]));
  const bump = () => setVer(v => v + 1);
  // RLS yetkisiz güncellemeyi hata vermeden 0 satırla geçer; bu yüzden dönen satır kontrol edilir
  const writeTask = async (id, f) => {
    const { data, error } = await supabase.from('tasks').update(f).eq('id', id).select('id');
    if (error) { toast('Kaydedilemedi: ' + errText(error), { error: true }); return false; }
    if (!data?.length) { toast('Kaydedilemedi: bu görevi değiştirme yetkiniz yok.', { error: true }); return false; }
    return true;
  };
  const reopen = async t => {
    if (await writeTask(t.id, { status: 'open', cancel_reason: null, cancelled_at: null, cancelled_by: null, completed_at: null })) { toast('Görev yeniden açıldı.'); bump(); }
  };
  const toggle = async (t, patch) => {
    const done = t.status !== 'done';
    const f = { status: done ? 'done' : 'open', completed_at: done ? new Date().toISOString() : null };
    if (!(await writeTask(t.id, f))) return;
    patch(t.id, { ...f, completed_by: done ? session.user.id : null });
    if (done) toast('Görev tamamlandı.', { action: async () => { if (await writeTask(t.id, { status: 'open', completed_at: null })) bump(); } });
  };
  const assign = async (t, uid, patch) => {
    if (!uid || uid === t.assignee) return;
    const prev = t.assignee;
    if (!(await writeTask(t.id, { assignee: uid }))) return;
    patch(t.id, { assignee: uid, auto_assigned: false }); bump(); // elle atama "plana göre" işaretini veritabanında da siler
    toast(`Sorumlu: ${names[uid]}`, prev ? { action: () => assign({ ...t, assignee: uid }, prev, patch) } : {});
  };

  const c = { me: view, myProfile: view, preview: !!pv, isAdmin, names, catList, people, isMgr, toggle, assign, ver, bump, reopen, edit: setEditing, reloadPeople: loadPeople, can, permRows, reloadPerms, pendingAnn: pv || !can('bilgilendirmeler', 'view') ? 0 : ann.pending.length };

  function signOut(scope) { window.history.replaceState(null, '', window.location.pathname + window.location.search); window.dispatchEvent(new HashChangeEvent('hashchange')); supabase.auth.signOut(scope === 'local' ? { scope } : undefined); }

  if (session === undefined || (session && !meLoaded)) return <main className="centered"><div className="narrow"><Loading rows={3} /></div></main>;
  if (!session) return <Login />;
  if (!me || !me.active) return (
    <main className="centered"><div className="narrow">
      {loadErr
        ? <LoadError error={{ message: loadErr }} onRetry={loadPeople} />
        : <Empty title="Hesap etkin değil">Hesabınız henüz etkinleştirilmemiş. Lütfen yöneticiyle iletişime geçin.</Empty>}
      <button type="button" className="btn ghost block" onClick={() => signOut()}>Çıkış</button>
    </div></main>
  );

  const ok = allowed(hashPage, isMgr, isAdmin, can);
  const page = ok ? hashPage : 'mine';
  const close = () => setEditing(null);
  const saved = () => { setEditing(null); bump(); };
  const e = editing;
  const dialogTitle = e && { cancel: 'Görevi iptal et', notes: 'Notlar', cash: 'Kasa devri', preset: e.data.id ? 'Şablonu düzenle' : 'Yeni hızlı şablon', tpl: 'Tekrarlayan görevi düzenle', task: 'Görevi düzenle' }[e.kind];

  return (
    <>
      <Shell page={page} isMgr={isMgr} isAdmin={isAdmin} can={can} userName={view.full_name || view.username} roleName={groupName(view)} unCount={unCount} annCount={c.pendingAnn} onSignOut={() => signOut()}>
        {!ok && PAGES[hashPage] && <div className="notice is-warn" role="alert">"{PAGES[hashPage].label}" sayfasını görme yetkiniz yok.</div>}
        {pv && <div className="notice is-warn previewbar" role="status"><b>Önizleme: {groupName(view)}</b><span>{view.full_name || view.username} · salt okunur</span><button type="button" className="btn sm push" onClick={stopPreview}>Önizlemeden çık</button></div>}
        {!pv && <NotifyPrompt />}
        {page === 'mine' && <Mine key={view.id} c={c} />}
        {page === 'ops' && <OpsScreen c={c} Head={PageHead} />}
        {page === 'bilgi' && <AnnouncementsScreen c={c} ann={ann} Head={PageHead} />}
        {page === 'shift' && <ShiftView c={c} />}
        {page === 'plan' && <PlanScreen c={c} Head={PageHead} />}
        {page === 'handover' && <><PageHead page="handover" sub="Bir sonraki vardiyaya bırakılan notlar" /><HandoverScreen c={c} /></>}
        {page === 'request' && <Requests c={c} />}
        {page === 'groups' && <GroupsScreen c={c} Tasks={GroupTasks} Head={PageHead} />}
        {page === 'un' && <Unassigned c={c} />}
        {page === 'report' && <Report c={c} />}
        {page === 'manage' && <Manage c={c} />}
        {page === 'setup' && <SetupScreen c={c} Head={PageHead} />}
        {page === 'users' && <Users c={c} />}
        {page === 'settings' && (pv ? <><PageHead page="settings" /><Empty title="Ayarlar kişiseldir">Bu sayfa önizlemede gösterilmez.</Empty></> : <SettingsScreen account={account} Head={PageHead} />)}
        {page === 'roles' && <RolesScreen c={c} Head={PageHead} onStart={startPreview} />}
        {page === 'audit' && <><PageHead page="audit" title="Denetim" /><AuditScreen c={c} /></>}
        {page === 'usage' && <><PageHead page="usage" sub="Vardiyada kim uygulamayı kullanıyor" /><UsageScreen c={c} /></>}
      </Shell>
      {!pv && can('bilgilendirmeler', 'view') && <UrgentPopup key={me.id} c={c} ann={ann} />}
      {e && (
        <Modal key={`${e.kind}-${e.data.id || 'new'}`} title={dialogTitle} subtitle={['cancel', 'notes', 'cash'].includes(e.kind) ? e.data.title : undefined} onClose={close}>
          {e.kind === 'cancel' && <CancelForm t={e.data} c={c} onCancel={close} onDone={() => { toast('Görev iptal edildi.'); saved(); }} />}
          {e.kind === 'notes' && <NotesPanel t={e.data} c={c} />}
          {e.kind === 'cash' && <CashForm t={e.data} c={c} onCancel={close} onDone={() => { toast('Kasa devri kaydedildi.'); saved(); }} />}
          {e.kind === 'preset' && <PresetForm initial={e.data} c={c} onCancel={close} onSaved={() => { toast('Şablon kaydedildi.'); saved(); }} />}
          {(e.kind === 'task' || e.kind === 'tpl') && <TaskForm mode={e.kind === 'tpl' ? 'tpl-edit' : 'task-edit'} initial={e.data} c={c} onCancel={close} onSaved={saved} />}
        </Modal>
      )}
    </>
  );
}

export default function App() {
  return (<><Main /><AskHost /><Toasts /></>);
}

/* ---------- Ekranlar ---------- */
/* Geniş ekranda yan sütun açık, dar ekranda kapalı başlar */
const isWide = () => typeof window !== 'undefined' && window.matchMedia('(min-width:1200px)').matches;

/* Görevlerim yanında: açık takip görevleri (tüm vardiyalar için) */
function FollowBanner({ c }) {
  const mt = c.catList.find(k => k.name === 'Misafir&Takip')?.id;
  const [list, setList] = useState([]); const [err, setErr] = useState(false);
  const [open] = useState(isWide);
  useEffect(() => {
    if (!mt) return;
    supabase.from('tasks').select('id,title,due_date,due_at').eq('category_id', mt).eq('status', 'open').order('due_at').limit(20)
      .then(({ data, error }) => { setErr(!!error); if (!error) setList(data || []); });
  }, [mt, c.ver]);
  if (err) return <div className="notice is-warn" role="alert">Açık takipler yüklenemedi.</div>;
  if (!list.length) return null;
  return (
    <details className="aside-card" open={open}>
      <summary><b>Açık takipler ({list.length})</b><span className="preview">{list[0].title}</span></summary>
      {list.slice(0, 5).map(t => <div key={t.id} className="hn">{t.title}<div className="meta">{fmtD(t.due_date)} – {fmtD(t.due_at ? dateOf(t.due_at) : t.due_date)}</div></div>)}
      {list.length > 5 && <div className="meta">… ve {list.length - 5} takip daha</div>}
      <a className="more" href="#request">Tümünü gör</a>
    </details>
  );
}

function Mine({ c: base }) {
  const { me } = base; const today = todayStr();
  const [tasks, c, s] = useTaskScreen(base, async () => {
    const win = q => q.eq('status', 'open').lte('due_date', addDays(today, 7)); // yalnızca açık görevler: tamamlanan ve iptal edilenler listeden çıkar
    const own = await fetchAll(() => win(supabase.from('tasks').select(TASK_SELECT).eq('assignee', me.id)));
    // Ana görev bana atanmamış olsa bile, bana atanmış alt maddesi olan görevler de gelir
    const { data: its, error } = await supabase.from('task_items').select('task_id, tasks!inner(due_date,status)').eq('assignee', me.id).eq('tasks.status', 'open')
      .gte('tasks.due_date', addDays(today, -60)).lte('tasks.due_date', addDays(today, 7));
    if (error) throw error;
    const have = new Set(own.map(t => t.id));
    const extra = [...new Set((its || []).map(r => r.task_id))].filter(id => !have.has(id));
    let more = [];
    for (let i = 0; i < extra.length; i += 100) {
      const ids = extra.slice(i, i + 100);
      more = more.concat(await fetchAll(() => win(supabase.from('tasks').select(TASK_SELECT).in('id', ids))));
    }
    return [...own, ...more];
  }, [me.id, today]);
  const now = new Date(); const open = tasks.filter(t => t.status === 'open' && t.due_at);
  const late = open.filter(t => new Date(t.due_at) < now).length;
  const soon = open.filter(t => new Date(t.due_at) >= now && new Date(t.due_at) < new Date(now.getTime() + 2 * 3600e3)).length;
  const openCount = tasks.filter(t => t.status === 'open').length;
  return (<>
    <PageHead page="mine" sub={s.ok ? (openCount ? `${openCount} açık göreviniz var` : 'Açık göreviniz yok') : undefined}>
      {c.isMgr && <a className="btn" href="#manage"><Icon name="manage" size={16} />Görev ekle</a>}
    </PageHead>
    {base.pendingAnn > 0 && (
      <div className="notice is-warn" role="alert">
        <Icon name="alert" size={18} /><b>Duyuruları kontrol ediniz</b><span>{base.pendingAnn} duyuru onayınızı bekliyor.</span>
        <a className="btn sm push" href="#bilgi">Duyuru Merkezi'ne git</a>
      </div>
    )}
    <div className="split">
      <div className="split-main">
        {(late > 0 || soon > 0) && <div className="notice is-warn">{late > 0 && <b>{late} görev gecikti</b>}{late > 0 && soon > 0 && ' · '}{soon > 0 && <span>{soon} görev 2 saat içinde bitiyor</span>}</div>}
        <Loaded s={s}>
          {!tasks.length && <Empty title="Size atanmış görev yok" action={<a className="btn ghost" href="#shift">Vardiyanın tüm görevlerine bak</a>} />}
          <Sections list={tasks} c={c} />
        </Loaded>
      </div>
      <aside className="split-side" aria-label="Devir ve takip özeti">
        <HandoverBanner c={base} open={isWide()} />
        <FollowBanner c={base} />
      </aside>
    </div>
  </>);
}

function ShiftView({ c: base }) {
  const today = opDayStr(); // 08:00'e kadar hâlâ dünün gece (C) vardiyası sürer
  const mt = base.catList.find(k => k.name === 'Misafir&Takip')?.id;
  const [date, setDate] = useState(today); const [shift, setShift] = useState('');
  const [find, setFind] = useState(''); const [status, setStatus] = useState(''); // '' hepsi, 'open' açık, 'closed' tamamlanan + iptal
  const [tasks, c, s] = useTaskScreen(base, async () => {
    const q1 = fetchAll(() => { let q = supabase.from('tasks').select(TASK_SELECT).eq('due_date', date); if (shift) q = q.eq('shift', shift); return q; });
    const q2 = date === today ? fetchAll(() => { let q = supabase.from('tasks').select(TASK_SELECT).eq('status', 'open').lt('due_date', today); if (shift) q = q.eq('shift', shift); return q; }) : Promise.resolve([]);
    // Takip görevleri vardiyadan bağımsızdır: başladığı günden itibaren açık oldukça her gün ve her vardiyada görünür
    const q3 = mt ? fetchAll(() => supabase.from('tasks').select(TASK_SELECT).eq('category_id', mt).eq('status', 'open').lte('due_date', date)) : Promise.resolve([]);
    const [a, b, f] = await Promise.all([q1, q2, q3]);
    return [...new Map([...a, ...b, ...f].map(t => [t.id, t])).values()];
  }, [date, shift, today, mt]);
  const isFollowOpen = t => t.category_id === mt && t.status === 'open';
  const q = lower(find.trim());
  const match = t => (!status || (t.status === 'open') === (status === 'open')) && (!q || [t.title, t.description, c.names[t.assignee], ...itemsOf(t).flatMap(i => [i.label, c.names[i.assignee]])].some(x => lower(x).includes(q)));
  const follow = tasks.filter(t => isFollowOpen(t) && match(t)).sort(byDue);
  const dayAll = tasks.filter(t => t.due_date === date && !isFollowOpen(t));
  const day = dayAll.filter(match);
  const late = tasks.filter(t => t.due_date < date && t.status === 'open' && !isFollowOpen(t) && match(t)).sort(byDue);
  const total = dayAll.filter(t => t.status !== 'cancelled').length;
  const done = dayAll.filter(t => t.status === 'done').length;
  const cancelledN = dayAll.filter(t => t.status === 'cancelled').length;
  const nothing = !day.length && !follow.length && !late.length;
  const filtering = !!q || !!status;
  const fold = { key: date, force: !!q, closed: status === 'closed' }; // arama ve "Kapalı" filtresinde eşleşmeler gizli kalmasın
  return (<>
    <PageHead page="shift" title="Vardiya Operasyonları">
      {c.isMgr && <a className="btn" href="#manage"><Icon name="manage" size={16} />Görev ekle</a>}
    </PageHead>
    {date === today && todayStr() !== today && <div className="notice">Gece vardiyası sürüyor: {fmtD(today)} tarihli C vardiyası görevleri bu günün altında listelenir.</div>}
    <div className="toolbar">
      <div className="datenav">
        <button type="button" className="btn ghost icon" aria-label="Önceki gün" onClick={() => setDate(addDays(date, -1))}><Icon name="left" /></button>
        <DateInput value={date} onChange={e => e.target.value && setDate(e.target.value)} aria-label="Tarih" />
        <button type="button" className="btn ghost icon" aria-label="Sonraki gün" onClick={() => setDate(addDays(date, 1))}><Icon name="right" /></button>
        {date !== today && <button type="button" className="btn ghost" onClick={() => setDate(today)}>Bugün</button>}
      </div>
      <Segmented label="Vardiya" value={shift} onChange={setShift} options={[['', 'Tümü'], ...Object.keys(SHIFTS).map(k => [k, k])]} />
      <SearchBox value={find} onChange={setFind} label="Görev veya kişi ara" />
      <Segmented label="Durum" value={status} onChange={setStatus} options={[['', 'Hepsi'], ['open', 'Açık'], ['closed', 'Kapalı']]} />
    </div>
    <Loaded s={s}>
      {total + cancelledN > 0 && (
        <div className="summary">
          <progress value={done} max={total || 1} aria-label="Tamamlanma oranı" />
          <span>{done} / {total} tamamlandı{cancelledN > 0 && ` · ${cancelledN} iptal`}</span>
        </div>
      )}
      {late.length > 0 && <section className="shiftblock is-late"><h2>Geciken açık görevler <span className="count-quiet">{late.length}</span></h2><div className="list">{late.map(t => <Task key={t.id} t={t} c={c} who showCat fold={fold} />)}</div></section>}
      {follow.length > 0 && <section className="shiftblock"><h2>Açık takipler <span className="count-quiet">{follow.length}</span></h2><div className="list">{follow.map(t => <Task key={t.id} t={t} c={c} who fold={fold} />)}</div></section>}
      {nothing && (filtering
        ? <Empty title="Aramanızla eşleşen görev yok" action={<button type="button" className="btn ghost" onClick={() => { setFind(''); setStatus(''); }}>Filtreleri temizle</button>} />
        : <Empty title="Bu gün için görev yok">Başka bir tarih veya vardiya seçebilirsiniz.</Empty>)}
      <ShiftGroups list={day} c={c} who now={date === today ? nowShift() : null} fold={fold} />
    </Loaded>
  </>);
}

/* Resepsiyonist: yönetime talep / misafir takibi görevi girer. Yalnızca "Misafir&Takip" kategorisi; vardiya ve gün otomatik */
function Requests({ c: base }) {
  const cat = base.catList.find(k => k.name === 'Misafir&Takip');
  const [title, setTitle] = useState(''); const [desc, setDesc] = useState(''); const [until, setUntil] = useState('');
  const [msg, setMsg] = useState(''); const [busy, setBusy] = useState(false);
  const [tasks, c, s] = useTaskScreen(base, async () => {
    const since = new Date(Date.now() - 7 * 24 * 3600e3).toISOString();
    const q = () => supabase.from('tasks').select(TASK_SELECT).eq('category_id', cat?.id ?? -1);
    const [open, recent] = await Promise.all([fetchAll(() => q().eq('status', 'open')), fetchAll(() => q().neq('status', 'open').gte('created_at', since))]);
    return [...open, ...recent].sort(byDue);
  }, [cat?.id]);
  const send = async e => {
    e.preventDefault(); setMsg('');
    if (!title.trim()) { setMsg('Başlık yazın.'); return; }
    if (!cat) { setMsg('Kategori bulunamadı. Sayfayı yenileyin.'); return; }
    setBusy(true);
    const shift = nowShift(); const day = opDayStr(); // başlangıç: bugün; bitiş: seçilen gün (boşsa bugün) 23:59. Vardiyadan bağımsız görünür
    const end = until || day;
    if (end < day) { setBusy(false); setMsg('Bitiş tarihi bugünden önce olamaz.'); return; }
    const { error } = await supabase.from('tasks').insert({ title: title.trim(), description: desc.trim() || null, category_id: cat.id, shift, due_date: day, due_at: zonedIso(end, '23:59') });
    setBusy(false);
    if (error) { setMsg('Gönderilemedi: ' + errText(error)); return; }
    setTitle(''); setDesc(''); setUntil(''); toast('Talep gönderildi.'); base.bump();
  };
  return (<>
    <PageHead page="request" sub="Misafir talebini veya yönetimden isteğinizi iletin. Herkes görür." />
    <form className="card" onSubmit={send}>
      <Field label="Başlık" required><input value={title} onChange={e => setTitle(e.target.value)} maxLength={200} placeholder="örn. 412 numaralı odaya bebek yatağı" /></Field>
      <Field label="Açıklama" optional><textarea value={desc} onChange={e => setDesc(e.target.value)} /></Field>
      <Field label="Takip bitiş tarihi" optional hint="Bu güne kadar (boşsa yalnızca bugün) her vardiyada görünür; tamamlanınca kapanır."><DateInput className="auto" min={opDayStr()} value={until} onChange={e => setUntil(e.target.value)} /></Field>
      <Msg>{msg}</Msg>
      <div className="actions"><button className="btn" disabled={busy}>{busy ? 'Gönderiliyor…' : 'Talebi gönder'}</button></div>
    </form>
    <section className="shiftblock">
      <h2>Açık talepler ve son 7 günün kapananları</h2>
      <Loaded s={s}>
        {!tasks.length && <Empty title="Talep yok">Yukarıdaki formdan ilk talebi ekleyebilirsiniz.</Empty>}
        <div className="list">{tasks.map(t => <Task key={t.id} t={t} c={c} who />)}</div>
      </Loaded>
    </section>
  </>);
}

function Unassigned({ c: base }) {
  const mt = base.catList.find(k => k.name === 'Misafir&Takip')?.id; // talep/takip görevleri atanmaz, "atanmamış" sayılmaz
  const [tasks, c, s] = useTaskScreen(base, async () => (await fetchAll(() => supabase.from('tasks').select(TASK_SELECT).is('assignee', null).eq('status', 'open')))
    .filter(t => !itemsOf(t).length && t.category_id !== mt).sort(byDue), [mt]);
  return (<>
    <PageHead page="un" title="Atanmamış görevler" sub={'"Kişi ata…" listesinden birini seçtiğinizde görev hemen o kişiye atanır.'} />
    <Loaded s={s}>
      {!tasks.length && <Empty title="Atanmamış açık görev yok">Tüm açık görevlerin bir sorumlusu var.</Empty>}
      <ShiftGroups list={tasks} c={c} who />
    </Loaded>
  </>);
}

/* Başlığa tıklayarak sıralanan tablo; telefonda her satır bir karta dönüşür */
function useSort(initial) {
  const [sort, setSort] = useState({ key: initial, dir: 1 });
  const apply = (rows, get) => [...rows].sort((a, b) => {
    const x = get(a, sort.key); const y = get(b, sort.key);
    return (typeof x === 'number' ? x - y : String(x).localeCompare(String(y), 'tr')) * sort.dir;
  });
  const th = (key, label, num) => (
    <th className={num ? 'n' : undefined} aria-sort={sort.key === key ? (sort.dir > 0 ? 'ascending' : 'descending') : 'none'}>
      <button type="button" onClick={() => setSort(s => ({ key, dir: s.key === key ? -s.dir : num ? -1 : 1 }))}>{label}<span aria-hidden="true">{sort.key === key ? (sort.dir > 0 ? ' ↑' : ' ↓') : ''}</span></button>
    </th>
  );
  return { apply, th, sort, setSort };
}

const COLS = [['n', 'Toplam'], ['done', 'Tamamlanan'], ['open', 'Açık'], ['can', 'İptal'], ['late', 'Geciken']];
function ReportTable({ rows, title }) {
  const { apply, th, sort, setSort } = useSort('name');
  return (
    <section className="shiftblock">
      <h2>{title}</h2>
      <div className="sortpick">
        <Field label="Sırala"><select value={sort.key} onChange={e => setSort({ key: e.target.value, dir: e.target.value === 'name' ? 1 : -1 })}><option value="name">Personel adı</option>{COLS.map(([k, l]) => <option key={k} value={k}>{l} (çoktan aza)</option>)}</select></Field>
      </div>
      <table className="rtable stats">
        <thead><tr>{th('name', 'Personel')}{COLS.map(([k, l]) => <Cell key={k}>{th(k, l, true)}</Cell>)}</tr></thead>
        <tbody>{apply(rows, (r, k) => r[k]).map(r => (
          <tr key={r.id}><td className="lead">{r.name}</td>{COLS.map(([k, l]) => <td key={k} data-label={l} className={`n ${k === 'late' && r.late ? 'is-late' : ''}`}>{r[k]}</td>)}</tr>))}
        </tbody>
      </table>
    </section>
  );
}
const Cell = ({ children }) => children;

function Report({ c }) {
  const today = todayStr(); const thisMon = monday(today); const lastMon = addDays(thisMon, -7);
  const s = useLoad(() => fetchAll(() => supabase.from('tasks').select('assignee,status,due_date,due_at').gte('due_date', lastMon).lte('due_date', addDays(thisMon, 6))), c.ver, [lastMon, thisMon]);
  const rows = s.data;
  const stat = (id, from) => {
    const l = rows.filter(t => t.assignee === id && t.due_date >= from && t.due_date <= addDays(from, 6));
    const n = l.length; const can = l.filter(t => t.status === 'cancelled').length; const done = l.filter(t => t.status === 'done').length;
    return { n, can, done, open: n - done - can, late: l.filter(t => t.status === 'open' && (t.due_at ? new Date(t.due_at) < new Date() : t.due_date < today)).length };
  };
  const table = (from, title) => <ReportTable title={`${title} (${fmtD(from)} – ${fmtD(addDays(from, 6))})`} rows={c.people.filter(p => p.active).map(p => ({ id: p.id, name: nameOf(p), ...stat(p.id, from) }))} />;
  return (<>
    <PageHead page="report" title="Personel bazlı rapor" sub="Görevin ana sorumlusuna göre sayılır; alt maddeler dahil değildir." />
    <Loaded s={s}>{table(thisMon, 'Bu hafta')}{table(lastMon, 'Geçen hafta')}</Loaded>
  </>);
}

function Manage({ c }) {
  const [view, setView] = useState('new');
  const [use, setUse] = useState(null); const [key, setKey] = useState(0);
  const query = async q => { const { data, error } = await q; if (error) throw error; return data || []; };
  const [bumpT, setBumpT] = useState(0); const [bumpP, setBumpP] = useState(0);
  const tplS = useLoad(() => query(supabase.from('templates').select('*').eq('active', true).order('title')), `${c.ver}.${bumpT}`, []);
  const offS = useLoad(() => query(supabase.from('templates').select('*').eq('active', false).order('title')), `${c.ver}.${bumpT}`, []);
  const [showOff, setShowOff] = useState(false); const [resuming, setResuming] = useState(null);
  const preS = useLoad(() => query(supabase.from('task_presets').select('*').order('name')), `${c.ver}.${bumpP}`, []);
  const tpls = tplS.data; const presets = preS.data;
  const loadP = () => setBumpP(x => x + 1);
  const stop = async t => {
    if (!(await ask({ title: 'Tekrarlayan görev durdurulsun mu?', body: `"${t.title}" için artık yeni görev üretilmez. Daha önce oluşturulan görevler kalır.`, confirm: 'Durdur', danger: true }))) return;
    const { error } = await supabase.from('templates').update({ active: false }).eq('id', t.id);
    if (error) { toast('Durdurulamadı: ' + errText(error), { error: true }); return; }
    toast('Tekrarlayan görev durduruldu.'); setBumpT(x => x + 1);
  };
  const resume = async t => {
    setResuming(t.id);
    // Sorumlu artık uygun değilse (pasif, rol gücü yetersiz, yönetim kategorisi) görev atamasız devam eder
    const p = c.people.find(x => x.id === t.assignee);
    const mgrOnly = !!c.catList.find(k => k.id === t.category_id)?.mgr_only;
    const ok = !!p && p.active && canTake(p, t.level || 1) && !(mgrOnly && p.role === 'receptionist');
    const dropped = !!t.assignee && !ok;
    const { data, error } = await supabase.from('templates').update({ active: true, ...(dropped ? { assignee: null } : {}) }).eq('id', t.id).select('*').single();
    if (error) { setResuming(null); toast('Devam ettirilemedi: ' + errText(error), { error: true }); return; }
    const today = todayStr(); let e2 = null;
    if (occursOn(data, today)) {
      ({ error: e2 } = await supabase.from('tasks').upsert({ title: data.title, description: data.description, category_id: data.category_id, shift: data.shift, assignee: data.assignee,
        level: data.level || 1, kind: data.kind || 'normal', due_date: today, due_at: dueFor(data, today), template_id: data.id }, { onConflict: 'template_id,due_date', ignoreDuplicates: true }));
      if (!e2) await supabase.rpc('apply_plan_assignments', { p_from: today, p_to: today });
    }
    setResuming(null); setBumpT(x => x + 1); c.bump();
    if (e2) toast('Devam ettirildi, ancak bugünkü görev oluşturulamadı: ' + errText(e2), { error: true });
    else toast(`Tekrarlayan görev devam ediyor.${dropped ? ' Eski sorumlu uygun olmadığı için atama kaldırıldı.' : ''}`);
  };
  const delPreset = async p => {
    if (!(await ask({ title: 'Şablon silinsin mi?', body: `"${p.name}" şablonu silinecek.`, confirm: 'Şablonu sil', danger: true }))) return;
    const { error } = await supabase.from('task_presets').delete().eq('id', p.id);
    if (error) { toast('Silinemedi: ' + errText(error), { error: true }); return; }
    if (use && use.id === p.id) setUse(null); toast('Şablon silindi.'); loadP();
  };
  const initial = use ? { title: use.title, description: use.description, category_id: use.category_id, shift: use.shift || 'A', assignee: use.assignee, level: use.level,
    dmode: use.due_n ? 'rel' : 'exact', rel_n: use.due_n || 2, rel_unit: use.due_unit || 'saat' } : undefined;
  return (<>
    <PageHead page="manage" />
    <div className="tabs">
      <Segmented label="Görev ekle bölümleri" value={view} onChange={setView} options={[['new', 'Yeni görev'], ['presets', `Hızlı şablonlar${preS.ok ? ` (${presets.length})` : ''}`], ['rec', `Tekrarlayan${tplS.ok ? ` (${tpls.length})` : ''}`]]} />
    </div>
    <div hidden={view !== 'new'}>
      {presets.length > 0 && (
        <Field label="Hızlı şablondan başla" optional>
          <select className="auto" value={use ? use.id : ''} onChange={e => setUse(presets.find(p => p.id === e.target.value) || null)}>
            <option value="">Boş görev</option>{presets.map(p => <option key={p.id} value={p.id}>{p.name}</option>)}
          </select>
        </Field>
      )}
      <TaskForm key={`${key}-${use ? use.id : 'x'}`} mode="new" initial={initial} c={c} onPreset={loadP} onSaved={() => { setKey(k => k + 1); setUse(null); c.bump(); }} />
    </div>
    <div hidden={view !== 'presets'}>
      <div className="sectionbar">
        <p className="meta">Sık verdiğiniz görevleri kaydedin; "Kullan" formu doldurur, siz sorumlu ve son tarihi ayarlarsınız.</p>
        <button type="button" className="btn ghost" onClick={() => c.edit({ kind: 'preset', data: {} })}>Yeni şablon</button>
      </div>
      <Loaded s={preS}>
        {!presets.length && <Empty title="Henüz şablon yok" />}
        <div className="list">{presets.map(p => (
          <div className="row" key={p.id}>
            <span className="dot" style={{ background: catColor(c.catList, p.category_id) }} />
            <div className="row-body"><div className="t">{p.name}</div>
              <div className="meta">{p.title}{p.shift ? ` · ${SHIFT_NAME(p.shift)}` : ''}{p.due_n ? ` · Süre: ${p.due_n} ${p.due_unit}` : ''}{p.assignee ? ` · ${c.names[p.assignee] || ''}` : ''}</div></div>
            <div className="acts">
              <button type="button" className="btn ghost sm" onClick={() => { setUse(p); setView('new'); window.scrollTo({ top: 0 }); }}>Kullan</button>
              <Menu label={`${p.name} işlemleri`} items={[{ label: 'Düzenle', onClick: () => c.edit({ kind: 'preset', data: p }) }, { label: 'Sil', danger: true, onClick: () => delPreset(p) }]} />
            </div>
          </div>))}
        </div>
      </Loaded>
    </div>
    <div hidden={view !== 'rec'}>
      <p className="meta">Yeni bir tekrarlayan görev eklemek için "Yeni görev" formunda "Tekrar" seçin.</p>
      <Loaded s={tplS}>
        {!tpls.length && <Empty title="Tekrarlayan görev yok" />}
        <div className="list">{tpls.map(t => (
          <div className="row" key={t.id}>
            <span className="dot" style={{ background: catColor(c.catList, t.category_id) }} />
            <div className="row-body"><div className="t">{t.title}{t.kind === 'cash_handover' && <span className="badge is-info">Kasa devri</span>}</div>
              <div className="meta">{SHIFT_NAME(t.shift)} · {repeatText(t)} · Son saat: {(t.due_time || SHIFT_END[t.shift]).slice(0, 5)}{t.shift === 'C' ? ' (ertesi gün)' : ''} · {c.names[t.assignee] || 'Atanmamış'}</div></div>
            <div className="acts">
              <button type="button" className="btn ghost sm" onClick={() => c.edit({ kind: 'tpl', data: t })}>Düzenle</button>
              <Menu label={`${t.title} işlemleri`} items={[{ label: 'Durdur', danger: true, onClick: () => stop(t) }]} />
            </div>
          </div>))}
        </div>
      </Loaded>
      <Loaded s={offS}>
        {offS.data.length > 0 && (<>
          <button type="button" className="btn ghost" aria-expanded={showOff} onClick={() => setShowOff(!showOff)}><Icon name={showOff ? 'down' : 'right'} size={16} /> Durdurulanlar ({offS.data.length})</button>
          {showOff && <div className="list">{offS.data.map(t => (
            <div className="row" key={t.id}>
              <span className="dot" style={{ background: catColor(c.catList, t.category_id) }} />
              <div className="row-body"><div className="t">{t.title}{t.kind === 'cash_handover' && <span className="badge is-info">Kasa devri</span>}</div>
                <div className="meta">{SHIFT_NAME(t.shift)} · {repeatText(t)} · {c.names[t.assignee] || 'Atanmamış'}</div></div>
              <div className="acts">
                <button type="button" className="btn ghost sm" disabled={resuming !== null} onClick={() => resume(t)}>{resuming === t.id ? 'Başlatılıyor…' : 'Devam ettir'}</button>
              </div>
            </div>))}
          </div>}
        </>)}
      </Loaded>
    </div>
  </>);
}

/* ---------- Görev formu (yeni / düzenle / şablon düzenle) ---------- */
function TaskForm({ mode, initial, c, onSaved, onCancel, onPreset }) {
  const isTpl = mode === 'tpl-edit'; const isNew = mode === 'new'; const i = initial || {};
  const startShift = i.shift || (isNew ? nowShift() : 'A');
  const [f, setF] = useState({
    title: i.title || '', description: i.description || '', category_id: i.category_id ?? (c.catList[0]?.id || ''),
    shift: startShift, assignee: i.assignee || '',
    dmode: i.dmode || 'exact', due_local: i.due_at ? toLocalInput(i.due_at) : autoDue(startShift), due_pick: isNew ? 'auto' : 'manual', rel_n: i.rel_n || 2, rel_unit: i.rel_unit || 'saat',
    repeat: isTpl ? i.recurrence : 'none', weekdays: i.weekdays || [1, 2, 3, 4, 5, 6, 7], due_time: (i.due_time || '').slice(0, 5),
    kind: i.kind || 'normal', level: i.level || 1,
    shifts: [startShift], by: {} // yeni tekrarlayan görev: seçili vardiyalar ve her vardiyanın sorumlusu
  });
  const [msg, setMsg] = useState('');
  const [busy, setBusy] = useState(false); const saving = useRef(false); // çift tıklamada iki görev oluşmasın
  const [items, setItems] = useState([]); // şablonun alt maddeleri: { label, by: { vardiya: kişiId } }
  const set = (k, v) => setF(x => ({ ...x, [k]: v }));
  const recurring = isTpl || (isNew && f.repeat !== 'none');
  const multi = isNew && recurring; // birden çok vardiya seçilebilir; her vardiya için ayrı şablon oluşur
  const shiftList = multi ? f.shifts : [f.shift];
  const mgrOnly = !!c.catList.find(k => String(k.id) === String(f.category_id))?.mgr_only;
  const isRec = id => c.people.find(p => p.id === id)?.role === 'receptionist';
  useEffect(() => {
    if (!isTpl) return;
    supabase.from('template_items').select('label,assignee,sort').eq('template_id', i.id).order('sort')
      .then(({ data }) => setItems((data || []).map(x => ({ label: x.label, by: { [i.shift]: x.assignee || '' } }))));
  }, [isTpl, i.id, i.shift]);
  const toggleShift = s => setF(x => {
    const on = x.shifts.includes(s);
    return { ...x, shifts: Object.keys(SHIFTS).filter(k => (k === s ? !on : x.shifts.includes(k))) };
  });
  const changeShift = s => { // tekil vardiya seçimi (şablon düzenleme / tek seferlik): kişiler yeni vardiyaya taşınır
    setItems(its => its.map(it => ({ ...it, by: { ...it.by, [s]: it.by?.[f.shift] || '' } })));
    setF(x => ({ ...x, shift: s, due_local: x.due_pick === 'manual' ? x.due_local : autoDue(s, x.due_pick === 'tomorrow') }));
  };
  const setDue = (d, t) => setF(x => ({ ...x, due_local: `${d}T${t}`, due_pick: 'manual' }));
  const pickTomorrow = () => setF(x => ({ ...x, due_pick: 'tomorrow', due_local: `${addDays(todayStr(), 1)}T${x.due_local.slice(11, 16) || SHIFT_END[x.shift]}` }));

  const save = async e => {
    e.preventDefault(); setMsg('');
    if (saving.current) return;
    saving.current = true; setBusy(true);
    try { await persist(); } catch (x) { setMsg('Kaydedilemedi: ' + errText(x)); }
    saving.current = false; setBusy(false);
  };
  const persist = async () => {
    if (!f.title.trim()) { setMsg('Görev başlığını yazın.'); return; }
    const mk = (s, who) => ({ title: f.title.trim(), description: f.description || null, category_id: f.category_id || null, shift: s, assignee: who || null, kind: f.kind, level: Number(f.level) });
    const base = mk(f.shift, f.assignee);
    const wd = f.repeat === 'weekly' ? f.weekdays : [1, 2, 3, 4, 5, 6, 7];
    if (f.repeat === 'weekly' && !wd.length) { setMsg('En az bir gün seçin.'); return; }
    if (multi && !f.shifts.length) { setMsg('En az bir vardiya seçin.'); return; }
    const NIGHT_MSG = 'C vardiyası ertesi gün 00:01-08:00 arasındadır; son saat 08:00\'i geçemez.';
    if (recurring && f.due_time && shiftList.includes('C') && f.due_time > NIGHT_END) { setMsg(NIGHT_MSG); return; }
    const cleanFor = s => (recurring && f.kind === 'normal' ? items.filter(x => x.label.trim()).map((x, n) => ({ label: x.label.trim(), assignee: x.by?.[s] || null, sort: n })) : []);
    const whoFor = s => (multi ? f.by[s] : f.assignee) || null;
    if (mgrOnly && shiftList.some(s => isRec(whoFor(s)) || cleanFor(s).some(x => isRec(x.assignee)))) { setMsg('Yönetim kategorisindeki görevler resepsiyonistlere atanamaz.'); return; }
    const weak = id => id && !canTake(c.people.find(p => p.id === id), f.level);
    if (shiftList.some(s => weak(whoFor(s)) || cleanFor(s).some(x => weak(x.assignee)))) { setMsg(`Derece ${f.level} görev, rol gücü yetersiz bir kullanıcıya atanamaz. Dereceyi düşürün veya başka kişi seçin.`); return; }
    const syncItems = async (tid, clean) => {
      const d = await supabase.from('template_items').delete().eq('template_id', tid);
      if (d.error || !clean.length) return d.error;
      return (await supabase.from('template_items').insert(clean.map(x => ({ ...x, template_id: tid })))).error;
    };
    let error;
    if (isTpl) {
      ({ error } = await supabase.from('templates').update({ ...base, recurrence: f.repeat, weekdays: wd, due_time: f.due_time || null }).eq('id', i.id));
      if (!error) error = await syncItems(i.id, cleanFor(f.shift));
    } else if (recurring) {
      const done = []; const today = todayStr();
      for (const s of f.shifts) { // her vardiya için ayrı tekrarlayan görev
        const row = mk(s, whoFor(s));
        const { data, error: e1 } = await supabase.from('templates').insert({ ...row, recurrence: f.repeat, weekdays: wd, due_time: f.due_time || null }).select().single();
        error = e1;
        if (!error) error = await syncItems(data.id, cleanFor(s)); // önce maddeler: bugünün görevi eklenince tetikleyici bunları kopyalar
        if (!error && occursOn(data, today)) error = (await supabase.from('tasks').insert({ ...row, due_date: today, due_at: dueFor(data, today), template_id: data.id })).error;
        if (error) {
          if (done.length) { setMsg(`${done.join(', ')} vardiyası eklendi, ${s} eklenemedi: ${error.message}. Aynı vardiyayı tekrar eklememek için "Tekrarlayan" listesini kontrol edin.`); c.bump(); return; }
          break;
        }
        done.push(s);
      }
      // Otomatik atama açıksa bugünkü yeni görev de plana göre dağıtılır (kapalıysa ya da yetki yoksa sessizce atlanır)
      if (!error && done.length) await supabase.rpc('apply_plan_assignments', { p_from: today, p_to: today });
    } else {
      let due_at;
      if (f.dmode === 'exact') { if (f.due_local.length < 16) { setMsg('Tarih ve saat girin.'); return; } due_at = zonedIso(f.due_local.slice(0, 10), f.due_local.slice(11, 16)); }
      else { const n = Number(f.rel_n); if (!(n > 0)) { setMsg('Süre 0\'dan büyük olmalı.'); return; } due_at = new Date(Date.now() + n * (f.rel_unit === 'saat' ? 3600e3 : 86400e3)).toISOString(); }
      if (f.shift === 'C' && timeOf(due_at) > NIGHT_END) { setMsg(NIGHT_MSG); return; }
      const row = { ...base, due_at, due_date: shiftDateOf(f.shift, due_at) };
      ({ error } = isNew ? await supabase.from('tasks').insert(row) : await supabase.from('tasks').update(row).eq('id', i.id));
    }
    if (error) setMsg('Kaydedilemedi: ' + errText(error));
    else { toast(isTpl || recurring ? 'Tekrarlayan görev kaydedildi.' : 'Görev kaydedildi.'); onSaved(); }
  };
  const savePreset = async () => {
    if (!f.title.trim()) { setMsg('Önce görev başlığını yazın.'); return; }
    const name = await ask({ title: 'Hızlı şablon olarak kaydet', label: 'Şablon adı', input: f.title.trim(), confirm: 'Kaydet' }); if (!name) return;
    const rel = f.dmode === 'rel' && Number(f.rel_n) > 0;
    const { error } = await supabase.from('task_presets').insert({ name: name.trim(), title: f.title.trim(), description: f.description || null,
      category_id: f.category_id || null, shift: f.shift, assignee: f.assignee || null, level: Number(f.level), due_n: rel ? Number(f.rel_n) : null, due_unit: rel ? f.rel_unit : null });
    if (error) setMsg('Şablon kaydedilemedi: ' + errText(error)); else { setMsg(''); toast('Şablon kaydedildi.'); if (onPreset) onPreset(); }
  };
  const del = async () => {
    if (!(await ask({ title: 'Görev kalıcı olarak silinsin mi?', body: 'Silinen görev raporlardan da çıkar. Yalnızca yapılmayacaksa "Görevi iptal et" kullanın.', confirm: 'Kalıcı olarak sil', danger: true }))) return;
    const { error } = await supabase.from('tasks').delete().eq('id', i.id);
    if (error) setMsg('Silinemedi: ' + errText(error)); else { toast('Görev silindi.'); onSaved(); }
  };

  const staffOptions = () => c.people.filter(p => p.active && canTake(p, f.level) && !(mgrOnly && p.role === 'receptionist')).map(p => <option key={p.id} value={p.id}>{nameOf(p)}</option>);
  const modal = !isNew;
  return (
    <form className={modal ? 'form' : 'form card'} onSubmit={save}>
      <fieldset>
        <legend>Görev</legend>
        <Field label="Görev başlığı" required><input value={f.title} onChange={e => set('title', e.target.value)} data-autofocus={modal || undefined} /></Field>
        <Field label="Açıklama" optional><textarea value={f.description} onChange={e => set('description', e.target.value)} /></Field>
        <div className="grid">
          <Field label="Kategori"><select value={f.category_id} onChange={e => set('category_id', e.target.value)}>{c.catList.map(k => <option key={k.id} value={k.id}>{k.name}{k.mgr_only ? ' (yalnızca yönetim)' : ''}</option>)}</select></Field>
          <Field label="Görev derecesi" hint="1 basit, 5 en zor. Rol gücü bu dereceden düşük olan kişi görevi yapamaz."><select value={f.level} onChange={e => set('level', Number(e.target.value))}>{Object.entries(LEVELS).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select></Field>
          {(isNew || isTpl) && <Field label="Tür"><select value={f.kind} onChange={e => set('kind', e.target.value)}>{Object.entries(KINDS).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select></Field>}
          {(isNew || isTpl) && <Field label="Tekrar"><select value={f.repeat} onChange={e => set('repeat', e.target.value)}>{Object.entries(REPEATS).filter(([k]) => !(isTpl && k === 'none')).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select></Field>}
        </div>
        {f.repeat === 'weekly' && <div className="field"><span className="label">Günler</span><div className="pills" role="group" aria-label="Günler">{DAYS.map((d, n) => <label key={d} className="pill"><input type="checkbox" checked={f.weekdays.includes(n + 1)} onChange={e => set('weekdays', e.target.checked ? [...f.weekdays, n + 1] : f.weekdays.filter(x => x !== n + 1))} />{d}</label>)}</div></div>}
        {f.kind === 'cash_handover' && <div className="notice">Kasa devri tamamlanırken kasayı devreden, kasayı alan ve kasa raporu fotoğrafı zorunludur.</div>}
      </fieldset>

      <fieldset>
        <legend>Vardiya ve sorumlu</legend>
        <div className="field">
          <span className="label">{multi ? 'Vardiya (birden çok seçebilirsiniz)' : 'Vardiya'}</span>
          <div className="pills" role="group" aria-label="Vardiya">
            {Object.keys(SHIFTS).map(k => (
              <label key={k} className="pill" title={SHIFTS[k]}>
                {multi
                  ? <input type="checkbox" checked={f.shifts.includes(k)} onChange={() => toggleShift(k)} />
                  : <input type="radio" name={`shift-${mode}`} checked={f.shift === k} onChange={() => changeShift(k)} />}
                {SHIFT_SHORT[k]}
              </label>
            ))}
          </div>
          {shiftList.includes('C') && <div className="hint">{NIGHT_HINT}</div>}
        </div>
        <div className="grid">
          {multi
            ? f.shifts.map(s => <Field key={s} label={f.shifts.length > 1 ? `Sorumlu (${SHIFT_NAME(s)})` : 'Sorumlu'}><select value={f.by[s] || ''} onChange={e => set('by', { ...f.by, [s]: e.target.value })}><option value="">Atanmamış</option>{staffOptions()}</select></Field>)
            : <Field label="Sorumlu"><select value={f.assignee} onChange={e => set('assignee', e.target.value)}><option value="">Atanmamış</option>{staffOptions()}</select></Field>}
        </div>
        {recurring && f.kind === 'normal' && <ItemsEditor items={items} setItems={setItems} people={c.people} mgrOnly={mgrOnly} shifts={shiftList} level={f.level} />}
      </fieldset>

      <fieldset>
        <legend>Son tarih</legend>
        {recurring ? (
          <Field label="Son saat" optional hint={`Boş bırakılırsa vardiya sonu${shiftList.length === 1 ? `: ${SHIFT_END[shiftList[0]]}` : '; her vardiya kendi bitişinde'}.`}><TimeInput value={f.due_time} onChange={e => set('due_time', e.target.value)} /></Field>
        ) : (<>
          <div className="pills" role="group" aria-label="Son tarih türü">
            <label className="pill"><input type="radio" name={`dmode-${mode}`} checked={f.dmode === 'exact'} onChange={() => set('dmode', 'exact')} />Tarih ve saat</label>
            <label className="pill"><input type="radio" name={`dmode-${mode}`} checked={f.dmode === 'rel'} onChange={() => set('dmode', 'rel')} />Şimdiden itibaren süre</label>
          </div>
          {f.dmode === 'exact'
            ? <div className="inline wrap">
                <DateInput value={f.due_local.slice(0, 10)} onChange={e => setDue(e.target.value, f.due_local.slice(11, 16))} required aria-label="Son tarih" />
                <TimeInput value={f.due_local.slice(11, 16)} onChange={e => setDue(f.due_local.slice(0, 10), e.target.value)} required aria-label="Son saat" />
                <button type="button" className="btn ghost" onClick={pickTomorrow}>Yarın</button>
              </div>
            : <div className="inline"><input className="num" type="number" min="1" value={f.rel_n} onChange={e => set('rel_n', e.target.value)} aria-label="Süre" />
                <select className="auto" value={f.rel_unit} onChange={e => set('rel_unit', e.target.value)} aria-label="Süre birimi"><option value="saat">saat</option><option value="gün">gün</option></select><span className="meta">sonra</span></div>}
        </>)}
      </fieldset>

      <Msg>{msg}</Msg>
      <div className="actions">
        <button className="btn" disabled={busy}>{busy ? 'Kaydediliyor…' : isNew ? 'Görevi oluştur' : 'Kaydet'}</button>
        {onCancel && <button type="button" className="btn ghost" onClick={onCancel}>Vazgeç</button>}
        {isNew && !recurring && <button type="button" className="btn ghost" onClick={savePreset}>Şablon olarak kaydet</button>}
        {mode === 'task-edit' && <button type="button" className="btn danger push" onClick={del}>Görevi sil</button>}
      </div>
    </form>
  );
}

/* ---------- İptal ve notlar ---------- */
function CancelForm({ t, c, onCancel, onDone }) {
  const [reason, setReason] = useState(''); const [msg, setMsg] = useState('');
  const save = async e => {
    e.preventDefault();
    if (reason.trim().length < 3) { setMsg('İptal sebebini yazın (en az 3 karakter).'); return; }
    const { error } = await supabase.from('tasks').update({ status: 'cancelled', cancel_reason: reason.trim(), cancelled_at: new Date().toISOString(), cancelled_by: c.me.id }).eq('id', t.id);
    if (error) setMsg('İptal edilemedi: ' + errText(error)); else onDone();
  };
  return (
    <form onSubmit={save}>
      <Field label="İptal sebebi" required hint="En az 3 karakter. Sebep görevde herkese görünür."><textarea value={reason} onChange={e => setReason(e.target.value)} data-autofocus /></Field>
      <Msg>{msg}</Msg>
      <div className="actions">
        <button className="btn danger-solid">Görevi iptal et</button>
        <button type="button" className="btn ghost" onClick={onCancel}>Vazgeç</button>
      </div>
    </form>
  );
}

function NotesPanel({ t, c }) {
  const [body, setBody] = useState(''); const [msg, setMsg] = useState(''); const [busy, setBusy] = useState(false);
  const [bumpN, setBumpN] = useState(0); const clean = useModalClean();
  const canAdd = c.isMgr || t.assignee === c.me.id;
  const s = useLoad(async () => {
    const { data, error } = await supabase.from('task_notes').select('*').eq('task_id', t.id).order('created_at');
    if (error) throw error; return data || [];
  }, bumpN, [t.id]);
  const notes = s.data;
  const add = async e => {
    e.preventDefault(); if (!body.trim()) { setMsg('Not yazın.'); return; }
    setBusy(true);
    const { error } = await supabase.from('task_notes').insert({ task_id: t.id, author: c.me.id, body: body.trim() });
    setBusy(false);
    if (error) setMsg('Not eklenemedi: ' + errText(error)); else { setBody(''); setMsg(''); clean(); setBumpN(x => x + 1); c.bump(); }
  };
  return (<>
    <Loaded s={s} rows={1}>
      {!notes.length && <p className="meta">Henüz not yok.</p>}
      {notes.map(n => (
        <div className="note" key={n.id}>
          <div className="meta"><b>{c.names[n.author] || 'Kullanıcı'}</b> · {fmtDT(n.created_at)}</div>
          <div className="pre">{n.body}</div>
        </div>))}
    </Loaded>
    {canAdd ? (
      <form onSubmit={add}>
        <Field label="Yeni not"><textarea value={body} onChange={e => setBody(e.target.value)} /></Field>
        <Msg>{msg}</Msg>
        <div className="actions"><button className="btn" disabled={busy}>{busy ? 'Ekleniyor…' : 'Not ekle'}</button></div>
      </form>
    ) : <p className="hint">Notu yalnızca görevin sorumlusu veya yönetim ekleyebilir.</p>}
  </>);
}

/* ---------- Görev şablonu formu ---------- */
function PresetForm({ initial, c, onSaved, onCancel }) {
  const i = initial || {};
  const [f, setF] = useState({ name: i.name || '', title: i.title || '', description: i.description || '', category_id: i.category_id ?? (c.catList[0]?.id || ''),
    shift: i.shift || 'A', assignee: i.assignee || '', level: i.level || 1, due_n: i.due_n || '', due_unit: i.due_unit || 'saat' });
  const [msg, setMsg] = useState(''); const set = (k, v) => setF(x => ({ ...x, [k]: v }));
  const save = async e => {
    e.preventDefault(); setMsg('');
    const row = { name: f.name.trim(), title: f.title.trim(), description: f.description || null, category_id: f.category_id || null, shift: f.shift,
      assignee: f.assignee || null, level: Number(f.level), due_n: f.due_n ? Number(f.due_n) : null, due_unit: f.due_n ? f.due_unit : null };
    const { error } = i.id ? await supabase.from('task_presets').update(row).eq('id', i.id) : await supabase.from('task_presets').insert(row);
    if (error) setMsg('Kaydedilemedi: ' + errText(error)); else onSaved();
  };
  return (
    <form onSubmit={save}>
      <Field label="Şablon adı" required hint="Listede bu adla görünür."><input value={f.name} onChange={e => set('name', e.target.value)} data-autofocus /></Field>
      <Field label="Görev başlığı" required><input value={f.title} onChange={e => set('title', e.target.value)} /></Field>
      <Field label="Açıklama" optional><textarea value={f.description} onChange={e => set('description', e.target.value)} /></Field>
      <div className="grid">
        <Field label="Kategori"><select value={f.category_id} onChange={e => set('category_id', e.target.value)}>{c.catList.map(k => <option key={k.id} value={k.id}>{k.name}</option>)}</select></Field>
        <Field label="Vardiya"><select value={f.shift} onChange={e => set('shift', e.target.value)}>{Object.entries(SHIFT_SHORT).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select></Field>
        <Field label="Varsayılan sorumlu" optional><select value={f.assignee} onChange={e => set('assignee', e.target.value)}><option value="">Atanmamış</option>{c.people.filter(p => p.active && canTake(p, f.level)).map(p => <option key={p.id} value={p.id}>{nameOf(p)}</option>)}</select></Field>
        <Field label="Görev derecesi"><select value={f.level} onChange={e => setF(x => ({ ...x, level: Number(e.target.value), assignee: canTake(c.people.find(p => p.id === x.assignee), Number(e.target.value)) ? x.assignee : '' }))}>{Object.entries(LEVELS).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select></Field>
        <Field label="Varsayılan süre" optional><input type="number" min="1" value={f.due_n} onChange={e => set('due_n', e.target.value)} /></Field>
        <Field label="Süre birimi"><select value={f.due_unit} onChange={e => set('due_unit', e.target.value)}><option value="saat">saat</option><option value="gün">gün</option></select></Field>
      </div>
      <Msg>{msg}</Msg>
      <div className="actions"><button className="btn">Kaydet</button><button type="button" className="btn ghost" onClick={onCancel}>Vazgeç</button></div>
    </form>
  );
}

/* ---------- Kullanıcı yönetimi (yönetici) ---------- */
const userRules = 'Küçük harf (a-z), rakam, nokta, tire, alt çizgi; 3-30 karakter.';
const onlyDigits = v => v.replace(/\D/g, '');

function Users({ c }) {
  const [ed, setEd] = useState(null); const [adding, setAdding] = useState(false); const [bulk, setBulk] = useState(false);
  const [contacts, setContacts] = useState(null); const [contactErr, setContactErr] = useState('');
  const [find, setFind] = useState('');
  const { apply, th, sort, setSort } = useSort('name');
  const token = async () => (await supabase.auth.getSession()).data.session.access_token;
  const loadContacts = useCallback(async () => {
    try {
      const r = await fetch('/api/users', { headers: { Authorization: `Bearer ${await token()}` } });
      const j = await r.json().catch(() => ({}));
      if (!r.ok) throw new Error(j.error || 'İşlem başarısız.');
      setContacts(Object.fromEntries((j.contacts || []).map(x => [x.id, x]))); setContactErr('');
    } catch (x) { setContactErr(errText(x)); }
  }, []);
  useEffect(() => { loadContacts(); }, [loadContacts]);
  const call = async (method, body) => {
    if (c.preview) return 'Önizleme modunda değişiklik yapılamaz.';
    try {
      const r = await fetch('/api/users', { method, headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${await token()}` }, body: JSON.stringify(body) });
      const j = await r.json().catch(() => ({})); if (r.ok) loadContacts(); return r.ok ? null : (j.error || 'İşlem başarısız.');
    } catch (x) { return errText(x); }
  };
  const q = lower(find.trim());
  const shown = apply(c.people.filter(p => !q || [p.full_name, p.username, groupName(p)].some(x => lower(x).includes(q))),
    (p, k) => (k === 'name' ? nameOf(p) || '' : k === 'username' ? p.username || '' : k === 'role' ? groupName(p) : p.active ? 'Aktif' : 'Pasif'));
  return (<>
    <PageHead page="users" sub={`${c.people.filter(p => p.active).length} aktif kullanıcı`}>
      <button type="button" className="btn ghost" onClick={() => setBulk(true)}>Toplu Kullanıcı ekle</button>
      <button type="button" className="btn" onClick={() => setAdding(true)}><Icon name="manage" size={16} />Yeni kullanıcı</button>
    </PageHead>
    {contactErr && <div className="notice is-warn" role="alert">Hatırlatma e-postaları yüklenemedi: {contactErr}</div>}
    <div className="toolbar">
      <SearchBox value={find} onChange={setFind} label="İsim, kullanıcı adı veya rol ara" />
      <div className="sortpick"><select value={sort.key} onChange={e => setSort({ key: e.target.value, dir: 1 })} aria-label="Sırala"><option value="name">İsme göre</option><option value="role">Gruba göre</option><option value="status">Duruma göre</option></select></div>
    </div>
    {!shown.length ? <Empty title="Eşleşen kullanıcı yok" action={<button type="button" className="btn ghost" onClick={() => setFind('')}>Aramayı temizle</button>} /> : (
      <table className="rtable">
        <thead><tr>{th('name', 'İsim')}{th('username', 'Kullanıcı adı')}{th('role', 'Grup')}<th>Rol gücü</th>{th('status', 'Durum')}<th><span className="sr">İşlemler</span></th></tr></thead>
        <tbody>{shown.map(p => (
          <tr key={p.id}>
            <td className="lead">{p.full_name || '—'}</td>
            <td data-label="Kullanıcı adı">{p.username || <span className="meta">tanımsız</span>}</td>
            <td data-label="Grup">{groupName(p)}</td>
            <td data-label="Rol gücü">{powerOf(p)}</td>
            <td data-label="Durum"><span className={`badge ${p.active ? 'is-ok' : ''}`}>{p.active ? 'Aktif' : 'Pasif'}</span></td>
            <td className="n act"><button type="button" className="btn ghost sm" aria-label={`Düzenle: ${nameOf(p)}`} onClick={() => setEd(p)}>Düzenle</button></td>
          </tr>))}</tbody>
      </table>
    )}
    {adding && (
      <Modal title="Yeni kullanıcı ekle" onClose={() => setAdding(false)}>
        <NewUser call={call} onCancel={() => setAdding(false)} onDone={() => { setAdding(false); toast('Kullanıcı eklendi.'); c.reloadPeople(); }} />
      </Modal>
    )}
    {bulk && (
      <Modal title="Toplu kullanıcı ekle" onClose={() => setBulk(false)}>
        <BulkUsers people={c.people} call={call} onAdded={c.reloadPeople} onClose={() => setBulk(false)} />
      </Modal>
    )}
    {ed && (
      <Modal key={ed.id} title={`Düzenle: ${nameOf(ed)}`} onClose={() => setEd(null)}>
        <EditUser user={ed} contacts={contacts} call={call} onCancel={() => setEd(null)} onDone={() => { setEd(null); toast('Kullanıcı güncellendi.'); c.reloadPeople(); }} />
      </Modal>
    )}
  </>);
}

const GroupFields = ({ v, set, self }) => {
  const fixed = ['admin', 'supervisor'].includes(GROUPS[v.user_group]?.role);
  return (<>
    <Field label="Kullanıcı grubu"><select value={v.user_group} onChange={e => set({ ...v, user_group: e.target.value, power: GROUPS[e.target.value].power })}>{Object.entries(GROUPS).map(([k, g]) => <option key={k} value={k}>{g.label}</option>)}</select></Field>
    <Field label="Rol gücü" hint="Gruptan bağımsız değiştirilebilir. Görev derecesi bu değerden yüksekse kişiye atanamaz."><select value={fixed ? 5 : v.power} disabled={fixed} onChange={e => set({ ...v, power: Number(e.target.value) })}>{[1, 2, 3, 4, 5].map(n => <option key={n} value={n}>{n}</option>)}</select></Field>
  </>);
};

function NewUser({ call, onDone, onCancel }) {
  const [f, setF] = useState({ full_name: '', username: '', pin: '', user_group: 'receptionist', power: 3, notify_email: '' });
  const [msg, setMsg] = useState(''); const [busy, setBusy] = useState(false);
  const add = async e => { e.preventDefault(); setMsg(''); setBusy(true);
    const err = await call('POST', { ...f, group: f.user_group }); setBusy(false); if (err) setMsg(err); else onDone(); };
  return (
    <form onSubmit={add}>
      <div className="grid">
        <Field label="İsim" required><input value={f.full_name} onChange={e => setF({ ...f, full_name: e.target.value })} data-autofocus autoComplete="off" /></Field>
        <Field label="Kullanıcı adı" required hint={userRules}><input value={f.username} onChange={e => setF({ ...f, username: e.target.value.toLowerCase() })} placeholder="örn. ayse.k" autoComplete="off" autoCapitalize="none" /></Field>
        <Field label="PIN" required hint="4-6 rakam."><input inputMode="numeric" maxLength={6} value={f.pin} onChange={e => setF({ ...f, pin: onlyDigits(e.target.value) })} autoComplete="off" /></Field>
        <GroupFields v={f} set={setF} />
        <Field label="Hatırlatma e-postası" optional wide><input type="email" value={f.notify_email} onChange={e => setF({ ...f, notify_email: e.target.value })} /></Field>
      </div>
      <Msg>{msg}</Msg>
      <div className="actions"><button className="btn" disabled={busy}>{busy ? 'Ekleniyor…' : 'Kullanıcıyı ekle'}</button><button type="button" className="btn ghost" onClick={onCancel}>Vazgeç</button></div>
    </form>
  );
}

function EditUser({ user, contacts, call, onDone, onCancel }) {
  // E-posta listesi yüklenemediyse alan kapalıdır ve gönderilmez (kayıtlı adres silinmesin)
  const [known] = useState(contacts !== null);
  const [ed, setEd] = useState({ ...user, notify_email: contacts?.[user.id]?.notify_email || '', pin: '' });
  const [msg, setMsg] = useState(''); const [busy, setBusy] = useState(false);
  const save = async e => {
    e.preventDefault(); setMsg(''); setBusy(true);
    const b = { id: ed.id, full_name: ed.full_name, group: ed.user_group, power: ed.power, active: ed.active };
    if (known) b.notify_email = ed.notify_email || '';
    if (ed.username) b.username = ed.username; if (ed.pin) b.pin = ed.pin;
    const err = await call('PATCH', b); setBusy(false); if (err) setMsg(err); else onDone();
  };
  return (
    <form onSubmit={save}>
      <div className="grid">
        <Field label="İsim" required><input value={ed.full_name || ''} onChange={e => setEd({ ...ed, full_name: e.target.value })} /></Field>
        <Field label="Kullanıcı adı" hint={userRules}><input value={ed.username || ''} onChange={e => setEd({ ...ed, username: e.target.value.toLowerCase() })} placeholder="örn. ayse.k" autoCapitalize="none" autoComplete="off" /></Field>
        <Field label="Yeni PIN" optional hint="4-6 rakam. Boş bırakılırsa değişmez."><input inputMode="numeric" maxLength={6} value={ed.pin} onChange={e => setEd({ ...ed, pin: onlyDigits(e.target.value) })} autoComplete="off" /></Field>
        <GroupFields v={ed} set={setEd} />
        <Field label="Hatırlatma e-postası" optional hint={known ? undefined : 'Mevcut adres yüklenemediği için değiştirilemez.'}><input type="email" value={ed.notify_email} disabled={!known} onChange={e => setEd({ ...ed, notify_email: e.target.value })} /></Field>
        <Field label="Durum"><select value={ed.active ? '1' : '0'} onChange={e => setEd({ ...ed, active: e.target.value === '1' })}><option value="1">Aktif</option><option value="0">Pasif (giriş yapamaz)</option></select></Field>
      </div>
      <Msg>{msg}</Msg>
      <div className="actions"><button className="btn" disabled={busy}>{busy ? 'Kaydediliyor…' : 'Kaydet'}</button><button type="button" className="btn ghost" onClick={onCancel}>Vazgeç</button></div>
    </form>
  );
}
