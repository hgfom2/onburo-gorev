# Kullanım Takibi Implementation Plan

**Goal:** Vardiyada olup uygulamayı kullanmayanları göstermek.
**Spec:** docs/superpowers/specs/2026-12-08-kullanim-takibi-design.md
**Tech:** Next.js 14, plain JS, Supabase. Yeni bağımlılık yok.

## Global Constraints
Arayüz ve yorumlar Türkçe; saat Europe/Nicosia; "sistemde" = son 5 dk; kayıt aralığı 2 dk; saklama 30 gün; SQL canlıda elle; push yok.

## Review Focus
1. Yayından önceki tarih herkesi "açmadı" göstermemeli.
2. SQL çalıştırılmamışsa hata görünmeli, boş kayıt gibi davranmamalı.
3. C vardiyası gece yarısını aşar.
4. Hesabı olmayan / pasif hesaplı personel "açmadı" sayılmaz.
5. Henüz başlamamış vardiya "açmadı" göstermemeli.

## Task 1: lib/presence.js (saf hesap) + test/presence.test.mjs
Produces: `ONLINE_MS`, `shiftWindow(code, date, types) -> {from,to}|null` (ms),
`roster({from,to,staff,rows,types,presence,people,now}) -> {list, extras}`;
list: `{staff, status:'online'|'seen'|'none'|'noaccount', first, last, uncertain}`; extras: `{userId, first, last}`;
presence satırı `{user_id, first_seen, last_seen}`. Test önce yazılır.

## Task 2: supabase/migration_v42.sql + schema.sql
`app_presence(user_id, slot, first_seen, last_seen)`, `touch_presence()`, RLS (admin, supervisor okur), grant'ler.

## Task 3: app/usage.js, page.js (kayıt + sayfa), shell.js, ui.js (ikon), cron (30 gün), CLAUDE.md
`usePresence(userId|null)`, `UsageScreen({ c })`. Doğrulama: derleme ve sahte veriyle ekran kontrolü.
