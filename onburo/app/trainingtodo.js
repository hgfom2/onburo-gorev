'use client';
/* Bana düşen eğitim işleri: menü rozeti ve Görevlerim uyarısı */
import { useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';

const TEXT = { test: 'açık yazılı test', ack: 'okunacak 30. gün değerlendirmesi', approve: 'onay bekleyen eğitim maddesi', followup: 'zamanı gelen 30. gün değerlendirmesi', decide: 'final onayı bekleyen eğitim' };

export function useTrainingTodo(userId, ver) {
  const [t, setT] = useState({});
  useEffect(() => {
    if (!userId) { setT({}); return; }
    let live = true;
    supabase.rpc('training_todo').then(({ data, error }) => { if (live && !error) setT(data || {}); }); // v32 çalıştırılmadıysa sessiz kalır
    return () => { live = false; };
  }, [userId, ver]);
  const lines = Object.keys(TEXT).filter(k => t[k] > 0).map(k => `${t[k]} ${TEXT[k]}`);
  return { count: Object.keys(TEXT).reduce((n, k) => n + (t[k] || 0), 0), text: lines.join(' · ') };
}
