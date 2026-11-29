'use client';
import { useState } from 'react';
import { toast } from './ui';

/* Tarayıcı bildirimi: yalnızca uygulama (sekme) açıkken çalışır; kapalı tarayıcıya bildirim gönderilmez. */
const supported = () => typeof window !== 'undefined' && 'Notification' in window;
const store = { get: k => { try { return localStorage.getItem(k); } catch { return null; } }, set: (k, v) => { try { localStorage.setItem(k, v); } catch {} } };

// Canlı değişiklik (tasks) bana yeni atanmış bir görevse bildir. Şablon/grup tarafından üretilen günlük görevler bildirilmez.
export function notifyAssigned(p, meId) {
  const n = p.new, o = p.old;
  if (!n || !meId || n.assignee !== meId || n.status !== 'open') return;
  if (p.eventType === 'INSERT') { if (n.template_id || n.group_id || n.created_by === meId) return; }
  else if (p.eventType === 'UPDATE') { if (!o || o.assignee === n.assignee) return; }
  else return;
  const body = n.title;
  if (supported() && Notification.permission === 'granted') {
    const note = new Notification('Size yeni görev atandı', { body, tag: n.id });
    note.onclick = () => { window.focus(); window.location.hash = 'mine'; note.close(); };
  } else {
    toast('Size yeni görev atandı: ' + body); // izin verilmediyse uygulama içi bildirim
  }
}

/* Üstte ince şerit: tarayıcı bildirim izni henüz sorulmadıysa */
export function NotifyPrompt() {
  const [perm, setPerm] = useState(() => (supported() ? Notification.permission : 'unsupported'));
  const [hidden, setHidden] = useState(() => store.get('notify-dismissed') === '1');
  if (perm !== 'default' || hidden) return null;
  const ask = async () => { try { setPerm(await Notification.requestPermission()); } catch { setPerm('denied'); } };
  return (
    <div className="handover" role="region" aria-label="Bildirim izni" style={{ display: 'flex', gap: 12, alignItems: 'center', flexWrap: 'wrap', justifyContent: 'space-between' }}>
      <span>Size görev atandığında tarayıcı bildirimi almak için izin verin. (Yalnızca uygulama bir sekmede açıkken çalışır.)</span>
      <span style={{ display: 'flex', gap: 8 }}>
        <button type="button" className="btn sm" onClick={ask}>Bildirimleri aç</button>
        <button type="button" className="btn ghost sm" onClick={() => { store.set('notify-dismissed', '1'); setHidden(true); }}>Şimdi değil</button>
      </span>
    </div>
  );
}
