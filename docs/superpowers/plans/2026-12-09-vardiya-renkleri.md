# Vardiya renkleri ve aciliyet ağırlığı Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Her vardiyaya (A/B/C) tek bir renk vermek ve görevleri aciliyet durumuna göre farklı ağırlıkta göstermek.

**Architecture:** Renkler `globals.css` değişkenleridir (açık + iki koyu blok). Anlık vardiya `<html data-shift>` özniteliğiyle CSS'e taşınır; vardiya bölümleri `data-shift={s}` taşır. Ekran yapısı, veri ve yetki mantığı değişmez.

**Tech Stack:** Next.js 14 App Router, düz JS, düz CSS, `node --test`.

**Spec:** `docs/superpowers/specs/2026-12-09-vardiya-renkleri-design.md`

## Global Constraints

- Arayüz metinleri ve kod yorumları Türkçe kalır. Yeni bağımlılık, font, migration yok.
- Renkler yalnızca CSS değişkenlerinden gelir; bileşen CSS'inde sabit hex yok. Yeni değişkenler üç yere yazılır: `:root`, `@media (prefers-color-scheme:dark) :root:not([data-theme="light"])`, `:root[data-theme="dark"]` (iki koyu blok birleştirilmez).
- Vardiya renkleri (yazı / zemin), spec'ten aynen:
  - A: açık `#0b6b78` / `#e2f4f6`, koyu `#6fd3df` / `#0f2a2e`
  - B: açık `#9b2d6b` / `#fbe9f2`, koyu `#f08fc0` / `#2d1424`
  - C: açık `#3f3a9e` / `#ecebfb`, koyu `#b3b0ff` / `#1c1a3d`
- Renk tek başına bilgi taşımaz: A/B/C harfi her yerde görünür. Görev kartının sol kenarı aciliyete ayrılır, vardiya için kullanılmaz.
- Yazı/zemin kontrastı en az 4.5:1. Kontrast tutmazsa ton bir kademe ayarlanır.
- `main`'e push yok; bu depoya yalnızca okuma erişimi var. Commit'ler yerel yapılır ve her commit mesajı şu iki satırla biter:
  `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` ve
  `Claude-Session: https://claude.ai/code/session_0117owbqAX1YGs4MRBSqkKQU`
- Çalışma dizini `onburo/`; komutlar oradan çalışır.

## Review Focus

1. Koyu tema yalnızca sistem tercihiyle seçilmiş (`data-theme` yok): vardiya değişkenleri o blokta da tanımlı olmalı. Task 1 testi üç bloğu da yoklar.
2. Sekme sayısı 6'dan az olan kullanıcı (yetkisiz sayfalar): alt çubukta boş sütun kalmamalı. Task 4 elle kontrol eder.
3. Büyük yazı ayarı (`data-font="large"`): alt çubuk yazısı sabit px değil `--fs-xs` olmalı. Task 1 testi bunu yoklar.
4. Sekme 15:59'dan 16:00'ya açık kalırsa üst çubuk rengi yenilenmeden değişmeli. Task 3 dakikalık zamanlayıcı ile sağlar; elle kontrol edilir.
5. 320px genişlikte "Gecikti" + vardiya rozeti + "Derece" rozeti taşmadan alt satıra kırılmalı. Task 2 elle kontrol eder.

---

### Task 1: Vardiya renk değişkenleri ve kontrast testi

**Files:**
- Modify: `onburo/app/globals.css` (`:root` ~satır 3-17, iki koyu blok ~25-47)
- Create: `onburo/test/shiftcolors.test.mjs`

**Interfaces:**
- Produces: `--shA`, `--shA-bg`, `--shB`, `--shB-bg`, `--shC`, `--shC-bg` (açık ve iki koyu blokta). Sonraki task'lar bunları `var(--shX)` olarak kullanır.

- [ ] **Step 1: Testi yaz** — `test/shiftcolors.test.mjs`, `app/globals.css` dosyasını okur. Test adları ve iddialar:
  - `her vardiya değişkeni üç blokta tanımlı`: `--shA:`, `--shA-bg:` … her biri `globals.css` içinde tam 3 kez geçer.
  - `yazı/zemin kontrastı en az 4.5`: açık değerler `:root` bloğundan, koyu değerler `:root[data-theme="dark"]` bloğundan okunur; A, B, C için `ratio(fg, bg) >= 4.5` (WCAG göreli parlaklık, yerel yardımcı fonksiyon).
  - `alt çubuk yazısı sabit 11px değil`: `.bottombar .navlink` kuralı `font-size:11px` içermez.
- [ ] **Step 2: Çalıştır, başarısız olduğunu gör:** `node --test test/shiftcolors.test.mjs` → 3 test FAIL (değişkenler yok, 11px var).
- [ ] **Step 3: Değişkenleri ekle** — Global Constraints'teki değerlerle, üç bloğa.
- [ ] **Step 4: Alt çubuk yazısını düzelt** — `@media (max-width:999px)` içindeki `.bottombar .navlink` kuralında `font-size:11px` → `font-size:var(--fs-xs)`.
- [ ] **Step 5: Çalıştır:** `node --test test/shiftcolors.test.mjs` → 3 test PASS. Ayrıca `node --test test/presence.test.mjs` hâlâ PASS.
- [ ] **Step 6: Commit** — `feat: vardiya renk değişkenleri ve kontrast testi`

### Task 2: Vardiya başlıkları ve görev kartı rozeti

**Files:**
- Modify: `onburo/app/task.js` (`ShiftGroups` ~148-158; `Task` rozet satırı ~51)
- Modify: `onburo/app/globals.css` (`.shiftblock`, `.badge` yakını)

**Interfaces:**
- Consumes: `--shX`, `--shX-bg` (Task 1); `SHIFT_NAME(k)` (`common.js`).
- Produces: sınıf `.shbadge` (içinde harf) ve öznitelik `data-shift="A|B|C"`; CSS `[data-shift="A"]` vb. ile `--sh` ve `--sh-bg` yerel değişkenlerini atar.

- [ ] **Step 1: CSS** — `[data-shift="A"]{--sh:var(--shA);--sh-bg:var(--shA-bg)}` (B, C için aynı). `.shiftblock[data-shift]>h2` sol kenarda 4px `var(--sh)` şerit ve `var(--sh)` yazı; `.shbadge`: `--sh-bg` zemin, `--sh` yazı, 22px yuvarlak/kare harf rozeti, `font-weight:700`.
- [ ] **Step 2: `ShiftGroups`** — `<section key={s} className="shiftblock" data-shift={s}>`; başlıktaki "Şu an" rozeti `badge is-info` yerine `shbadge now` (metin "Şu an"), başlığa harf rozeti eklenir.
- [ ] **Step 3: `Task` kartı** — `inShift` yanlışken (`meta` içindeki `SHIFT_NAME(t.shift) · ` metni) yerine `chips` içinde `<span className="shbadge" data-shift={t.shift} title={SHIFT_NAME(t.shift)}>{t.shift}</span>` göster; `meta` metni yalnızca `Son: …` olur. `follow` dalı değişmez.
- [ ] **Step 4: Elle kontrol:** `npm run dev`; Görev Merkezim ve Vardiya Operasyonları, açık + koyu tema, 320px genişlikte "Gecikti" + vardiya + "Derece" rozetleri taşmadan kırılır.
- [ ] **Step 5: Commit** — `feat: vardiya başlığı ve görev kartı vardiya rozeti`

### Task 3: Anlık vardiya göstergesi (üst çubuk, yan menü)

**Files:**
- Modify: `onburo/app/shell.js` (`Shell`)
- Modify: `onburo/app/globals.css` (`.brand`, `.topbar`)

**Interfaces:**
- Consumes: `nowShift(): 'A'|'B'|'C'` (`./handover`); `SHIFT_NAME` (`./common`); `[data-shift]` kuralları (Task 2).
- Produces: `<html data-shift>` her zaman o anki vardiyayı taşır; `Shell` içinde `const shift = useNowShift()` (yerel hook, 60 sn'de bir yeniler).

- [ ] **Step 1: Hook** — `shell.js` içinde `function useNowShift(): 'A'|'B'|'C'`: `useState(nowShift)`, `setInterval` 60000 ms ile `setShift(nowShift())`, temizlikte `clearInterval`; her değişimde `document.documentElement.dataset.shift = shift`.
- [ ] **Step 2: Markup** — `.brand` ve `.topbar` içindeki ikinci satıra `<span className="shbadge" data-shift={shift}>{shift}</span> {SHIFT_NAME(shift)}` eklenir (yan menüde marka altı, üst çubukta kullanıcı adının yanı).
- [ ] **Step 3: CSS** — `.topbar{border-bottom:3px solid var(--sh,var(--line))}`; yan menü markasına `border-left:4px solid var(--sh,transparent)`. `data-shift` yokken (ilk çizim) nötr görünür.
- [ ] **Step 4: Elle kontrol:** tarayıcıda `document.documentElement.dataset.shift` doğru harfi verir; konsolda `dataset.shift='B'` yazınca üst çubuk rengi değişir (renk bağlantısı kanıtı). Zamanlayıcı: kodda 60000 ms ve temizleme okunur.
- [ ] **Step 5: Commit** — `feat: anlık vardiya göstergesi`

### Task 4: Aciliyet ağırlığı ve alt çubuk

**Files:**
- Modify: `onburo/app/globals.css` (`.task*` kuralları ~201-222; `.bottombar` ~337)
- Modify: `onburo/app/shell.js` (alt çubuk `<nav>`)

**Interfaces:**
- Consumes: mevcut `--late`, `--late-bg`, `--late-line`.
- Produces: alt çubuk `style={{ '--tabs': n }}` (n = görünen sekme sayısı + Menü).

- [ ] **Step 1: Geciken görev** — `.task.late{background:var(--late-bg)}` (sol kenar ve çerçeve aynen kalır).
- [ ] **Step 2: Tamamlanan / iptal** — `.task.done,.task.cancelled` için daha sıkı dikey boşluk (`padding-block:var(--s1)`) ve `.t` rengi `--mute` (zaten var; boşluk eklenir). Atanmamış seçici stili değişmez.
- [ ] **Step 3: Alt çubuk ızgarası** — `.bottombar{grid-template-columns:repeat(var(--tabs,6),minmax(0,1fr))}`; `shell.js`'te `<nav className="bottombar" style={{ '--tabs': tabs.length + 1 }}>` (`tabs = BOTTOM.filter(k => keys.includes(k))`).
- [ ] **Step 4: Çalıştır:** `node --test test/shiftcolors.test.mjs test/presence.test.mjs` PASS.
- [ ] **Step 5: Elle kontrol:** yetkisiz kullanıcı (ör. `can` ile bir sayfayı gizle) alt çubukta boş sütun bırakmaz; büyük yazı ayarında etiketler okunur.
- [ ] **Step 6: Commit** — `feat: aciliyet ağırlığı ve alt çubuk düzeltmesi`

### Task 5: Doğrulama ve teslim

**Files:**
- Create: yok (yama dosyası `/tmp` dışında çalışma dizininde `vardiya-renkleri.patch`)

- [ ] **Step 1: Derleme:** `npm run build` → hatasız biter (import eklendi).
- [ ] **Step 2: Testler:** `node --test test/shiftcolors.test.mjs test/presence.test.mjs` → hepsi PASS.
- [ ] **Step 3: Elle tarama:** Görev Merkezim, Vardiya Operasyonları, Operasyon Merkezi; açık/koyu tema; 320px ve masaüstü. Sorun varsa ilgili task'ta düzelt.
- [ ] **Step 4: Teslim:** depoya yazma yetkisi olmadığından `git format-patch` ile tek yama dosyası üretilir ve kullanıcıya gönderilir. Migration yok; uygulama sırası notu gerekmez.
- [ ] **Step 5:** `PROJECT.md` / `CLAUDE.md` güncellemesi gerekmez (yapı ve kurallar değişmedi).
