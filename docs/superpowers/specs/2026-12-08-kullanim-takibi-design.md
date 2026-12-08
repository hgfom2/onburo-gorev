# Kullanım takibi: kısa tasarım

## Amaç
Vardiyada olduğu halde uygulamayı kullanmayan personeli görmek. Ayrıca şu an kimin sistemde olduğunu ve ne zaman açtığını görmek.

## Hedefler / hedef olmayanlar
- Hedef: anlık durum ve geçmiş günlerin vardiya bazında görünümü.
- Hedef değil: bildirim veya uyarı, hareketsizlik ölçümü, konum, çıkış saati kaydı.
- Başarısızlık sayılır: personelin bir şeye basması gerekmesi; hesabı olmayanın "kullanmıyor" görünmesi.

## Yaklaşımlar
1. **Otomatik "buradayım" kaydı (seçildi).** Anlık durum ve geçmiş verir; SQL güncellemesi gerekir.
2. Yalnızca anlık liste. SQL gerekmez; geçmiş yoktur.
3. Yapılan işlemlerden çıkarım. Yalnızca okuyanı kaçırır.

## Davranış
- Giriş yapılmış ve uygulama ekranda görünürken 2 dakikada bir, ayrıca ekrana her dönüşte otomatik kayıt.
- Saat ve kullanıcı sunucuda belirlenir; istemci başkası adına ya da geçmişe kayıt yazamaz.
- Rol önizlemesinde kayıt, bakılan kişi adına yazılmaz.
- Kayıtlar 30 gün saklanır; günlük cron eskileri siler.

## Ekran
- Sistem menüsünde "Kullanım takibi". Yönetici ve süpervizör görür (veritabanında da kısıtlı).
- Varsayılan: şu an vardiyada olanlar (shift planındaki gerçek başlangıç ve bitiş saatine göre).
  - Sistemde: son 5 dakikada görüldü.
  - Açtı, şu an yok: bu vardiyada görüldü.
  - Henüz açmadı: bu vardiyada hiç görülmedi.
  - Hesabı yok: personel hesaba bağlı değil, takip edilemiyor.
- Her satırda bu vardiyadaki ilk açılış ve son görülme saati.
- Ayrı bölüm: vardiyada olmayıp şu an sistemde olanlar.
- Tarih ve vardiya (A, B, C) seçerek geçmişe bakış. C vardiyası ertesi güne taşar; saatler Europe/Nicosia.
- İzinli personel listelenmez. Plan yüklü değilse ekran bunu açıkça söyler.

## Veritabanı
- `migration_v42.sql`: yeni tablo (kullanıcı, 5 dakikalık dilim, son görülme), kayıt fonksiyonu, RLS ve açık grant'ler; aynısı `schema.sql` sonuna.
- Sıra: önce SQL (Supabase SQL Editor), sonra yayın.

## Sınırlar
- "Sistemde", uygulamanın ekranda açık olduğunu gösterir; kişinin çalıştığını göstermez.
- "Ne zaman açtı" PIN girişi değil, uygulamanın görüldüğü ilk andır.
- Geçmiş, yayından itibaren birikir.

## Uygulayana bırakılanlar
Tablo ve dosya adları, ekran yerleşimi (mevcut sınıflar ve koyu tema), yenileme sıklığı.
