# Vardiya renkleri ve aciliyet ağırlığı — tasarım (kısa)

Tarih: 2026-12-09 · Boyut: küçük/orta (çoğu CSS, birkaç satır JS)

## Amaç ve neden
Kullanıcı: arayüz çok jenerik, her şey aynı görünüyor; kolay kullanılmalı ve kolay anlaşılmalı.
Uygulamanın asıl ekseni A/B/C vardiyaları, ama bugün görsel kimliği yok. Hedef: kim hangi vardiyada, neyin acil olduğu tek bakışta anlaşılsın.

## Seçilen yaklaşım (kullanıcı seçti: A + B)
- **A. Vardiya renkleri:** her vardiyanın tek bir rengi olur. Uygulamanın akılda kalan tek öğesi budur.
- **B. Aciliyet ağırlığı:** görevler durumuna göre farklı ağırlıkta görünür (geciken ağır, atanmamış belirgin, benim normal, tamamlanan soluk).
- Elenenler: C (bölüm rengi): gezinmeye yardım eder, vardiya sorununu çözmez. Şimdilik kapsam dışı.

## Kararlar (benim önerim; onayda düzeltilebilir)
**Renkler.** Durum renkleri (geç = turuncu, ok = yeşil, tehlike = kırmızı, yeni = sarı, marka = mavi) ile karışmasın diye vardiyalara kalan tonlar verilir:
| Vardiya | Anlam | Açık tema (yazı / zemin) | Koyu tema (yazı / zemin) |
|---|---|---|---|
| A 08–16 | sabah, deniz | `#0b6b78` / `#e2f4f6` | `#6fd3df` / `#0f2a2e` |
| B 16–24 | akşam, günbatımı | `#9b2d6b` / `#fbe9f2` | `#f08fc0` / `#2d1424` |
| C gece | gece | `#3f3a9e` / `#ecebfb` | `#b3b0ff` / `#1c1a3d` |
Yeni değişkenler: `--shA`, `--shA-bg`, `--shB`, … hem açık hem koyu tema bloğuna eklenir (iki koyu blok zaten var; ikisine de yazılır, birleştirmeye girişilmez).
Renk tek başına bilgi taşımaz: her yerde harf (A/B/C) de görünür.

**Nerede görünür.**
- Vardiya başlıkları (`ShiftGroups` içindeki `h2`): sol kenarda vardiya renginde şerit + harf rozeti; "Şu an" rozeti vardiya renginde.
- Üst çubuk (telefon) ve yan menü markası: o anki vardiyanın rengiyle ince alt/sol çizgi ve "A vardiyası" yazısı.
- Görev kartı: vardiyaların karıştığı listelerde (Görevlerim, Geciken görevler) küçük A/B/C rozeti. Kartın sol kenarı vardiya için kullanılmaz; orası aciliyete ayrılır.

**Aciliyet ağırlığı (CSS).**
- Geciken: kalın sol kenar (var) + hafif `--late-bg` zemin.
- Atanmamış seçici: mevcut kesik çizgili turuncu stil korunur.
- Tamamlanan / iptal: daha az kontrast, daha sıkı boşluk.
- Başlık, sıralama ve metinler değişmez.

**JS değişiklikleri (küçük).**
- `shell.js`: `nowShift()` (`handover.js`) ile `document.documentElement.dataset.shift` ayarlanır, dakikada bir güncellenir.
- `task.js`: `ShiftGroups` bölümüne `data-shift={s}`; görev kartına vardiya rozeti.
- Alt çubuk ızgarası `repeat(6,…)` yerine sekme sayısına uyar (yetkisi olmayan kullanıcıda boş sütun kalmasın) — küçük düzeltme, benim kararım.
- Alt çubuk yazısı 11px yerine `--fs-xs` (12px).

## Hedef dışı / istemediğimiz
- Yeni bağımlılık, yeni font, ekran yeniden yazımı yok. Metinler Türkçe kalır.
- Koyu tema bozulmaz; yeni renkler değişkenlerden gelir (sabit hex yok).
- Veritabanı, yetki, saat dilimi mantığı değişmez. Migration yok.

## Doğrulama
`npm run build` (import eklenir). Açık/koyu temada Görev Merkezim, Vardiya Operasyonları, Operasyon Merkezi ve telefon genişliği elle kontrol edilir. Kontrast: yazı/zemin çiftleri en az 4.5:1.

## Builder'a bırakılanlar
Tam piksel değerleri, rozet boyutu ve şerit kalınlığı; kontrast çıkmazsa tonların bir kademe ayarı.
