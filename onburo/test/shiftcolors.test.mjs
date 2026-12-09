// Çalıştırma: cd onburo && node --test test/shiftcolors.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const css = readFileSync(new URL('../app/globals.css', import.meta.url), 'utf8');

// Verilen başlangıç işaretinden sonraki ilk { ... } bloğunun içeriği
const block = marker => {
  const i = css.indexOf(marker);
  assert.ok(i >= 0, `${marker} bulunamadı`);
  const open = css.indexOf('{', i);
  return css.slice(open + 1, css.indexOf('}', open));
};
const hex = (b, name) => {
  const m = b.match(new RegExp(`${name}:(#[0-9a-fA-F]{6})`));
  assert.ok(m, `${name} tanımlı değil`);
  return m[1];
};
// WCAG göreli parlaklık ve kontrast oranı
const lum = h => {
  const [r, g, b] = [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16) / 255)
    .map(v => (v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4));
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
};
const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };

test('her vardiya değişkeni üç blokta tanımlı', () => {
  for (const k of ['A', 'B', 'C']) {
    for (const name of [`--sh${k}`, `--sh${k}-bg`]) {
      const n = css.match(new RegExp(`(?<![\\w-])${name}:`, 'g'))?.length || 0;
      assert.equal(n, 3, `${name}: ${n} kez tanımlı, 3 olmalı`);
    }
  }
});

test('yazı/zemin kontrastı en az 4.5', () => {
  const light = block(':root{');
  const dark = block(':root[data-theme="dark"]{');
  for (const k of ['A', 'B', 'C']) {
    for (const [ad, b] of [['açık', light], ['koyu', dark]]) {
      const r = ratio(hex(b, `--sh${k}`), hex(b, `--sh${k}-bg`));
      assert.ok(r >= 4.5, `${k} ${ad} tema kontrastı ${r.toFixed(2)}`);
    }
  }
});

test('alt çubuk yazısı sabit 11px değil', () => {
  const rule = block('.bottombar .navlink{');
  assert.ok(!/font-size:11px/.test(rule), 'sabit 11px kaldı');
});

test('alt çubuk ızgarası sekme sayısına uyar', () => {
  const rule = block('.bottombar{display:grid');
  assert.ok(rule.includes('repeat(var(--tabs,6)'), 'sabit sütun sayısı kaldı');
});

test('geciken görev hafif zemin alır', () => {
  assert.ok(block('.task.late{').includes('background:var(--late-bg)'), 'geciken görevde zemin yok');
});

test('alt çubuk etiketi dar hücrede taşmaz, kısalır', () => {
  const rule = block('.bottombar .navlink span{');
  assert.ok(rule.includes('text-overflow:ellipsis') && rule.includes('overflow:hidden'), 'etiket taşabilir');
});
