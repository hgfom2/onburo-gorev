/* Yazdırılabilir eğitim formları (10 belge). Veri yoksa alanlar elle doldurulmak üzere boş basılır. */
import { addDays, fmtD, dateOf } from './util';

const esc = s => String(s ?? '').replace(/[&<>"']/g, ch => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[ch]));
const SECT = [['knowledge', 'Ürün ve operasyon bilgisi', 20], ['technical', 'Teknik beceri', 25], ['guest', 'Misafir hizmeti ve iletişim', 20], ['sop', 'SOP uyumu', 20], ['team', 'Ekip çalışması ve profesyonel davranış', 15]];
const STAGE = { 1: 'Ön hazırlık', 2: 'Otel oryantasyonu', 3: 'Departman oryantasyonu', 4: 'İşbaşı eğitimi', 5: 'Bağımsız çalışma değerlendirmesi' };
const BOX = '☐';

export const DOCS = {
  orientation: '1. Genel oryantasyon kontrol listesi', plan: '2. Pozisyon eğitim planı', daily: '3. Günlük eğitim programı',
  trainer: '4. Eğitmen değerlendirme formu', self: '5. Personel öz değerlendirme formu', competency: '6. Yeterlilik kontrol listesi',
  scenario: '7. Senaryo değerlendirme formu', test: '8. Yazılı bilgi testi', approval: '9. Final onay formu', followup: '10. 30. gün performans değerlendirmesi',
};

const day = i => (i.day_no ? `${i.day_no}. gün` : 'Başlamadan');
const table = (head, rows) => `<table><thead><tr>${head.map(h => `<th>${h}</th>`).join('')}</tr></thead><tbody>${rows.map(r => `<tr>${r.map(x => `<td>${x}</td>`).join('')}</tr>`).join('')}</tbody></table>`;
const blankLines = (label, n = 3) => `<h3>${label}</h3>${'<div class="line"></div>'.repeat(n)}`;
const text = (label, v, n) => (v ? `<h3>${label}</h3><p>${esc(v)}</p>` : blankLines(label, n));
const signs = list => `<div class="signs">${list.map(([role, name, date]) => `<div><b>${role}</b><span>${esc(name || '')}</span><span>${date ? esc(date) : 'Tarih / imza'}</span></div>`).join('')}</div>`;

function body(kind, x) {
  const { items, e, names } = x;
  const prog = i => x.progress?.find(p => p.item_id === i.id);
  const approved = i => { const p = prog(i); return p?.approved_at ? `✓ ${esc(names[p.approved_by] || '')} · ${fmtD(dateOf(p.approved_at))}` : BOX; };
  const score = (row, title) => table(['Bölüm', 'En fazla', title], SECT.map(([k, l, max]) => [l, max, row ? row[k] : ''])
    .concat([['<b>Toplam</b>', '<b>100</b>', row ? `<b>${row.total}</b>` : '']]));
  const who = id => (id ? names[id] : '');
  const a = x.assessments?.[0]; const f = x.followups?.[0]; const s = x.selfs?.[0];
  switch (kind) {
    case 'orientation':
      return table(['Aşama', 'Konu', 'Sorumlu', 'Onay'], items.filter(i => i.stage <= 3).map(i => [STAGE[i.stage], esc(i.topic), esc(i.trainer), approved(i)]))
        + signs([['Personel', who(e?.user_id)], ['Eğitmen', who(e?.mentor_id)]]);
    case 'plan':
      return (x.program.handbook ? `<h2>Pozisyon rehberi</h2><p>${esc(x.program.handbook)}</p>` : '') + Object.keys(STAGE).map(n => {
        const rows = items.filter(i => i.stage === Number(n));
        return rows.length ? `<h2>${STAGE[n]}</h2>` + table(['Zaman', 'Konu', 'Hedef', 'Beklenen sonuç'], rows.map(i => [day(i), esc(i.topic), esc(i.objective), esc(i.outcome)])) : '';
      }).join('');
    case 'daily':
      return table(['Gün', 'Eğitim konusu', 'Öğrenme hedefi', 'Eğitmen', 'Uygulama', 'Beklenen sonuç', 'Değerlendirme'],
        [...items].sort((p, q) => p.day_no - q.day_no || p.sort - q.sort).map(i => [e ? `${day(i)}<br>${fmtD(addDays(e.start_date, i.day_no ? i.day_no - 1 : -1))}` : day(i),
          esc(i.topic), esc(i.objective), esc(i.trainer), esc(i.activity), esc(i.outcome), esc(i.method)]));
    case 'trainer':
      return score(a, 'Puan') + `<p>Kritik hata: ${a ? esc(a.critical || 'Yok') : `${BOX} Yok ${BOX} Var:`}</p>`
        + `<p>Geçme puanı: ${a?.pass_score ?? x.settings.pass_score} · Bölüm alt sınırı: %${x.settings.section_min_pct} · Sonuç: ${a ? (a.passed ? 'Başarılı' : 'Tekrar eğitim') : `${BOX} Başarılı ${BOX} Tekrar eğitim`}</p>`
        + text('Eğitmen notu', a?.note) + signs([['Eğitmen', who(a?.evaluator_id || e?.mentor_id), a && fmtD(dateOf(a.created_at))]]);
    case 'self':
      return table(['Başlık', 'Puan (1 Yetersiz – 5 Çok iyi)'], SECT.map(([k, l]) => [l, s ? s[k] : `1 ${BOX} 2 ${BOX} 3 ${BOX} 4 ${BOX} 5 ${BOX}`]))
        + text('Desteğe ihtiyaç duyduğum konular', s?.comment, 4) + signs([['Personel', who(e?.user_id)]]);
    case 'competency':
      return table(['Gösterilmesi gereken yeterlilik', 'Aşama', 'Geçti / Onay', 'Kaldı'], items.filter(i => i.stage >= 3).map(i => [esc(i.topic), STAGE[i.stage], approved(i), BOX]))
        + signs([['Eğitmen', who(e?.mentor_id)], ['Supervisor']]);
    case 'scenario':
      if (!x.scenarios.length) return '<p>Bu programda tanımlı senaryo yok.</p>';
      return x.scenarios.map((sc, n) => {
        const r = x.results?.find(y => y.scenario_id === sc.id);
        return `<section><h2>${n + 1}. ${esc(sc.title)}</h2>`
          + [['Durum', sc.situation], ['Beklenen davranış', sc.expected], ['Doğru prosedür', sc.procedure], ['Kaçınılacak hatalar', sc.mistakes]].map(([l, v]) => (v ? `<p><b>${l}:</b> ${esc(v)}</p>` : '')).join('')
          + `<p>Sonuç: ${r ? `${r.passed ? 'Başarılı' : 'Tekrar'} · ${esc(who(r.evaluator_id))} · ${fmtD(dateOf(r.created_at))}${r.note ? ` · ${esc(r.note)}` : ''}` : `${BOX} Başarılı ${BOX} Tekrar · Not:`}</p></section>`;
      }).join('') + signs([['Eğitmen', who(e?.mentor_id)]]);
    case 'test':
      if (!x.questions.length) return '<p>Bu programda tanımlı soru yok.</p>';
      return x.questions.map((q, n) => `<section><p><b>${n + 1}. ${esc(q.question)}</b></p>${q.options.map(o => `<p class="opt">${BOX} ${esc(o)}</p>`).join('')}</section>`).join('')
        + signs([['Personel', who(e?.user_id)]]);
    case 'approval': {
      const ok = a?.decision === 'approved' ? a : null; const t = x.tests?.[0];
      return `<p>Onaylanan eğitim maddesi: ${e ? `${items.filter(i => prog(i)?.approved_at).length} / ${items.length}` : `…… / ${items.length}`}<br>Yazılı test: ${t ? `%${t.pct}` : '……'}</p>`
        + score(a, 'Puan') + `<p>Sonuç: ${ok ? 'Bağımsız çalışabilir' : `${BOX} Bağımsız çalışabilir ${BOX} Tekrar eğitim`}</p>` + text('Müdür notu', ok?.decision_note, 2)
        + signs([['Personel', who(e?.user_id)], ['Eğitmen', who(ok?.evaluator_id || e?.mentor_id), ok && fmtD(dateOf(ok.created_at))], ['Departman müdürü', who(ok?.decided_by), ok && fmtD(dateOf(ok.decided_at))]]);
    }
    default:
      return score(f, 'Puan') + text('Güçlü yönler', f?.strengths) + text('Gelişim alanları', f?.improve) + text('Eylem planı', f?.action)
        + `<p>Sonuç: ${f ? (f.outcome === 'ok' ? 'Beklentiyi karşılıyor' : 'Ek destek gerekli') : `${BOX} Beklentiyi karşılıyor ${BOX} Ek destek gerekli`}</p>`
        + text('Personel görüşü', f?.ack_comment, 2)
        + signs([['Personel', who(e?.user_id), f?.ack_at && fmtD(dateOf(f.ack_at))], ['Değerlendiren', who(f?.evaluator_id), f && fmtD(dateOf(f.created_at))]]);
  }
}

export function docHtml(kind, x) {
  const { program, e, names } = x;
  const title = DOCS[kind].replace(/^\d+\. /, '');
  const info = e
    ? `Personel: <b>${esc(names[e.user_id])}</b> · Eğitmen: ${esc(names[e.mentor_id] || '—')} · Başlangıç: ${fmtD(e.start_date)}`
    : 'Personel: ……………………… · Eğitmen: ……………………… · Başlangıç: ……………';
  return `<!doctype html><html lang="tr"><head><meta charset="utf-8"><title>${esc(title)}${e ? ` - ${esc(names[e.user_id])}` : ''}</title><style>
@page{size:A4${kind === 'daily' ? ' landscape' : ''};margin:14mm}
body{font:10.5pt/1.4 "Segoe UI",Arial,sans-serif;color:#111;margin:0}
header{border-bottom:2px solid #17408b;margin-bottom:10px;padding-bottom:6px}
header small{color:#555}h1{font-size:15pt;margin:2px 0}h2{font-size:12pt;margin:12px 0 6px}h3{font-size:10.5pt;margin:12px 0 4px}p{margin:4px 0;white-space:pre-wrap}
table{width:100%;border-collapse:collapse;margin:6px 0}th,td{border:1px solid #999;padding:4px 6px;text-align:left;vertical-align:top}th{background:#eef1f7}
thead{display:table-header-group}tr,section,.signs{break-inside:avoid}.line{border-bottom:1px solid #999;height:22px}.opt{margin-left:14px}
.signs{display:flex;gap:16px;margin-top:28px}.signs div{flex:1;border-top:1px solid #111;padding-top:4px;display:flex;flex-direction:column;min-height:48px}
</style></head><body><header><small>Grand Sapphire · Ön Büro</small><h1>${esc(title)}</h1><div>${esc(program.title)} · sürüm ${program.version} · ${program.duration_days} gün</div><div>${info}</div></header>${body(kind, x)}</body></html>`;
}

/* Excel'in Türkçe ayarıyla açılır; formül gibi başlayan hücreler metne çevrilir */
export const toCsv = rows => '﻿' + rows.map(r => r.map(v => {
  let s = String(v ?? '');
  if (/^[=+\-@\t\r]/.test(s)) s = `'${s}`;
  return `"${s.replace(/"/g, '""')}"`;
}).join(';')).join('\r\n');
