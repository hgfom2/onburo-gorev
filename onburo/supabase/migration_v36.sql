-- v36: Eğitim içeriği, Resepsiyonist programı (rehber, günlük plan, senaryolar, test). v35'ten sonra bir kez çalıştırın.
-- Yalnızca taslağa yazar; elle girilmiş metinlerin, senaryoların ve soruların üzerine yazmaz.
begin;

alter table public.training_programs add column handbook text;

create or replace function public.training_publish(pid uuid) returns void
language plpgsql security definer set search_path = public as $$
declare src training_programs; n int; mark text := '%[HOTEL MANAGEMENT TO CONFIRM]%';
begin
  if my_role() is distinct from 'admin' then raise exception 'Yetkisiz.'; end if;
  select * into src from training_programs where id = pid and status = 'draft' for update;
  if not found then raise exception 'Taslak bulunamadı.'; end if;
  if not exists (select 1 from training_items where program_id = pid) then raise exception 'Programda madde yok.'; end if;
  select (select count(*) from training_items i where program_id = pid and (needs_confirm or i::text like mark))
       + (select count(*) from training_scenarios s where program_id = pid and (needs_confirm or s::text like mark))
       + (select count(*) from training_questions q where program_id = pid and (needs_confirm or q::text like mark))
       + (case when src.handbook like mark then 1 else 0 end) into n;
  if n > 0 then raise exception '% kayıt yönetim onayı bekliyor (işaret veya [HOTEL MANAGEMENT TO CONFIRM] metni). Onaylanmadan yayınlanamaz.', n; end if;
  update training_programs set status = 'archived' where position = src.position and status = 'published';
  update training_programs set status = 'published', published_by = auth.uid(), published_at = now() where id = pid;
end $$;

-- Yeni sürüme rehber metni de taşınır
create function public.training_copy_handbook() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.handbook is null then
    select handbook into new.handbook from training_programs where position = new.position and status = 'published';
  end if;
  return new;
end $$;
revoke execute on function public.training_copy_handbook() from public, anon, authenticated;
create trigger training_programs_handbook before insert on public.training_programs for each row execute function public.training_copy_handbook();

do $mig$
declare pid uuid;
begin
  select id into pid from training_programs where position = 'resepsiyon' and status = 'draft';
  if pid is null then raise exception 'Resepsiyonist taslağı yok. Programlar sekmesinden yeni sürüm açıp tekrar çalıştırın.'; end if;

  update training_programs set handbook = coalesce(handbook, $j$GÖREVİN AMACI
Misafirin giriş, konaklama ve çıkış işlemlerini doğru ve bekletmeden yürütmek; resepsiyona gelen her talebin sahibi olmak. Resepsiyon, misafirin otelle ilk ve son temasıdır; buradaki hata oda, ödeme ve diğer departmanlara yansır.

ÖN BÜRODAKİ YERİ
Shift Leader'a bağlı çalışır. Bell Desk, Santral, Rezervasyon, Housekeeping, Muhasebe ve Teknik Servis ile gün boyu temas halindedir.

VARDİYA BAŞI
- Devir notlarını ve açık görevleri okumak, onaylanmamış bilgilendirmeleri onaylamak.
- Günün giriş, çıkış, VIP ve grup listelerini kontrol etmek.
- Oda durumu, bekleyen oda değişiklikleri ve geç çıkışları gözden geçirmek.
- Kasa ve anahtar teslimini saymak. Eğitmen aktarır: kasa sayım ve teslim kuralı.

VARDİYA İÇİNDE
- Giriş, çıkış, oda tahsisi ve misafir taleplerini yürütmek.
- Her talebi kaydetmek, sorumlusunu ve saatini belirtmek, kapanışını kontrol etmek.
- Oda hazır oldukça bekleyen misafiri bilgilendirmek.

VARDİYA SONU
- Açık talepleri, bekleyen ödemeleri ve sorunlu odaları devir notuna yazmak.
- Kasayı kapatıp teslim etmek, sistem oturumunu kapatmak.

RAPORLAMA
Yetkiyi aşan istek, kasa farkı, kayıp anahtar, güvenlik veya sağlık olayı ve tekrar eden şikâyet Shift Leader'a hemen bildirilir.

SİSTEM VE ARAÇLAR
Elektraweb (PMS), görev uygulaması, telefon, anahtar kart sistemi, ödeme cihazı. Eğitmen aktarır: anahtar sistemi ve zorunlu formlar.

MİSAFİR HİZMET STANDARDI
- Misafir yaklaşınca işi bırakıp göz teması kurmak ve karşılamak; meşgulse beklediğinin fark edildiğini belli etmek.
- Misafire adıyla hitap etmek; oda numarasını yüksek sesle söylememek.
- "Bilmiyorum" yerine "Hemen öğrenip size dönüyorum" demek ve dönmek.
- Dik durmak; desk'te telefonla ilgilenmemek, yemek yememek.
- Zor durumda sesi yükseltmemek, tartışmamak, gerekirse konuşmayı daha sakin bir alana taşımak ve yöneticiyi çağırmak.

KOORDİNASYON VE AKTARIM
- Housekeeping: oda durumu, öncelikli odalar, geç çıkış, oda değişikliği.
- Bell Desk: bagaj, oda eşliği, bagaj emaneti.
- Rezervasyon: hatalı veya eksik rezervasyon, uzatma, fazla satış riski.
- Teknik Servis: arıza, oda no ve misafirin uygun olduğu saat.
- Aktarım sırası: Shift Leader, Supervisor, Ön Büro Müdürü; mesai dışında nöbetçi müdür.$j$) where id = pid;

  update training_items i set
    trainer = x.trainer, objective = x.objective, activity = x.activity, outcome = x.outcome, method = x.method, needs_confirm = i.needs_confirm or x.c
  from jsonb_to_recordset($j$[
 {
  "topic": "Personel evrakları ve işe giriş hazırlığı",
  "trainer": "Supervisor",
  "objective": "İlk gün eksiksiz başlamak için gerekli kayıtların tamamlanması.",
  "activity": "Evrak listesi tek tek kontrol edilir. Eğitmen aktarır: istenecek evrak listesi ve teslim edilecek birim.",
  "outcome": "İlk günden önce eksik evrak kalmaz.",
  "method": "Kontrol listesi",
  "c": false
 },
 {
  "topic": "Üniforma ve ekipman hazırlığı",
  "trainer": "Supervisor",
  "objective": "Personelin ilk gün uygun görünümle ve ekipmanla başlaması.",
  "activity": "Üniforma denemesi, yaka kartı ve ekipman teslimi. Eğitmen aktarır: üniforma parçaları, yaka kartı ve teslim edilecek ekipman.",
  "outcome": "Üniforma ve ekipman imza karşılığı teslim edilmiş olur.",
  "method": "Teslim kontrolü",
  "c": false
 },
 {
  "topic": "Çalışma noktası ve sistem erişimleri",
  "trainer": "Supervisor",
  "objective": "Kişiye özel kullanıcı hesaplarının hazır olması.",
  "activity": "Elektraweb, e-posta, telefon ve görev uygulaması hesapları açılır; ortak şifre kullanılmaz. Eğitmen aktarır: açılacak sistemler, yetki seviyesi ve onaylayan kişi.",
  "outcome": "Personel kendi hesabıyla giriş yapabilir.",
  "method": "Giriş denemesi",
  "c": false
 },
 {
  "topic": "Eğitim materyalleri ve eğitmen ataması",
  "trainer": "Supervisor",
  "objective": "Eğitimin sahibinin ve programının belli olması.",
  "activity": "Eğitmen atanır, program ve formlar paylaşılır, ilk haftanın vardiyaları eğitmenle eşleştirilir.",
  "outcome": "Personel kime bağlı olduğunu ve ilk hafta planını bilir.",
  "method": "Kontrol listesi",
  "c": false
 },
 {
  "topic": "Otel tanıtımı ve organizasyon yapısı",
  "trainer": "Supervisor",
  "objective": "Otelin yapısını ve yönetim kadrosunu tanımak.",
  "activity": "Organizasyon şeması üzerinden anlatım ve otel turu.",
  "outcome": "Departman müdürlerini ve nöbetçi müdür uygulamasını sayabilir.",
  "method": "Soru-cevap",
  "c": false
 },
 {
  "topic": "Otel olanakları ve hizmet noktaları",
  "trainer": "Eğitmen",
  "objective": "Misafirin sık sorduğu yerleri ve saatleri doğru aktarmak.",
  "activity": "Restoran, bar, havuz, plaj, spa, etkinlik alanları ve resepsiyon noktaları gezilir; saat listesi çıkarılır. Eğitmen aktarır: güncel hizmet saatleri ve ücretli hizmetler.",
  "outcome": "Rastgele seçilen 10 sorunun tamamında doğru yer ve saati verir.",
  "method": "Sözlü test",
  "c": false
 },
 {
  "topic": "Departman yapısı ve raporlama hattı",
  "trainer": "Supervisor",
  "objective": "Hangi konuyu kime ileteceğini bilmek.",
  "activity": "Ön büro raporlama hattı çizilir: Resepsiyonist, Shift Leader, Supervisor, Ön Büro Müdürü. Eğitmen aktarır: unvanlar ve nöbetçi müdüre doğrudan ulaşılacak durumlar.",
  "outcome": "Beş örnek olayda doğru kişiyi söyler.",
  "method": "Örnek olay",
  "c": false
 },
 {
  "topic": "Otel kuralları ve personel davranışı",
  "trainer": "Supervisor",
  "objective": "Davranış kurallarını ve misafir bilgisinin gizliliğini uygulamak.",
  "activity": "Kurallar okunur, örnek durumlar tartışılır. Eğitmen aktarır: telefon kullanımı, mola, bahşiş, hediye ve misafirle özel iletişim kuralları.",
  "outcome": "Kuralları imzalar; gizlilik örneklerinde doğru davranışı seçer.",
  "method": "Soru-cevap",
  "c": false
 },
 {
  "topic": "Kişisel bakım ve görünüm standartları",
  "trainer": "Supervisor",
  "objective": "Vardiya boyunca standarda uygun görünümü korumak.",
  "activity": "Vardiya başı görünüm kontrolü eğitmenle yapılır. Eğitmen aktarır: saç, sakal, makyaj, takı, parfüm ve ayakkabı standartları.",
  "outcome": "Üç vardiya üst üste uyarı almadan kontrolü geçer.",
  "method": "Gözlem",
  "c": false
 },
 {
  "topic": "Misafirle iletişim standartları",
  "trainer": "Eğitmen",
  "objective": "Karşılama, hitap ve beden dilini tutarlı uygulamak.",
  "activity": "Türkçe ve İngilizce karşılama, bekletme ve uğurlama canlandırılır: ayakta karşılama, göz teması, adıyla hitap, işlem sırasında bilgilendirme.",
  "outcome": "Misafir yaklaştığında gecikmeden fark edip karşılar; adını en az iki kez doğru kullanır.",
  "method": "Rol canlandırma",
  "c": false
 },
 {
  "topic": "Acil durum ve güvenlik prosedürleri",
  "trainer": "Güvenlik / Supervisor",
  "objective": "Acil durumda ilk adımları ve arama sırasını bilmek.",
  "activity": "Acil çıkışlar, toplanma noktası, yangın paneli bildirimi ve ilk yardım noktası sahada gösterilir. Eğitmen aktarır: acil numaralar, arama sırası, tahliye görevi ve misafir listesi alma yöntemi.",
  "outcome": "Yangın ve sağlık vakasında ilk üç adımı eksiksiz söyler.",
  "method": "Saha tatbikatı",
  "c": false
 },
 {
  "topic": "İlgili departmanlarla tanışma",
  "trainer": "Eğitmen",
  "objective": "Günlük çalışılan ekipleri tanımak.",
  "activity": "Housekeeping, Bell Desk, Santral, Rezervasyon, Muhasebe, Teknik Servis ve Güvenlik ziyaret edilir.",
  "outcome": "Her departmanın irtibat kanalını ve sorumlusunu not eder.",
  "method": "Saha turu",
  "c": false
 },
 {
  "topic": "Ön büro yapısı ve iş akışı",
  "trainer": "Eğitmen",
  "objective": "Bir misafirin rezervasyondan çıkışa kadar izlediği yolu anlamak.",
  "activity": "Örnek bir rezervasyon baştan sona takip edilir.",
  "outcome": "Akışı kendi cümleleriyle doğru sırada anlatır.",
  "method": "Sözlü anlatım",
  "c": false
 },
 {
  "topic": "Pozisyona özel sorumluluklar ve günlük rutin",
  "trainer": "Eğitmen",
  "objective": "Vardiya başı, vardiya içi ve vardiya sonu işlerini bilmek.",
  "activity": "Eğitmenle bir vardiya gözlenir; pozisyon rehberindeki kontrol sırası uygulanır.",
  "outcome": "Vardiya başı kontrollerini hatırlatma olmadan sayar.",
  "method": "Gözlem",
  "c": false
 },
 {
  "topic": "İletişim kanalları ve diğer departmanlarla koordinasyon",
  "trainer": "Eğitmen",
  "objective": "Doğru bilgiyi doğru kanaldan, kayıt bırakarak iletmek.",
  "activity": "Görev uygulamasında talep açma, telefonla teyit ve kapanış takibi yapılır. Eğitmen aktarır: telsiz, telefon ve yazılı kanalların kullanım kuralları.",
  "outcome": "Açtığı her talepte oda no, istek, saat ve sorumlu bulunur.",
  "method": "Kayıt kontrolü",
  "c": false
 },
 {
  "topic": "Vardiya prosedürleri ve devir teslim",
  "trainer": "Eğitmen",
  "objective": "A, B ve C vardiyalarının işleyişini ve devri bilmek.",
  "activity": "Devir notları ve açık görevler incelenir. Eğitmen aktarır: vardiya başlangıç ve bitiş saatleri ile devir için erken geliş süresi.",
  "outcome": "Devirde açık kalan işi, sorumlusunu ve son saatini belirtir.",
  "method": "Gözlem",
  "c": false
 },
 {
  "topic": "Standart operasyon prosedürleri (SOP)",
  "trainer": "Supervisor",
  "objective": "Yazılı prosedürleri bulup uygulamak.",
  "activity": "Check-in, check-out, anahtar, ödeme ve şikâyet prosedürleri okunur. Eğitmen aktarır: geçerli SOP dosyaları ve sürüm tarihleri.",
  "outcome": "Prosedürün yerini bilir; sorulan adımı doğru anlatır.",
  "method": "Soru-cevap",
  "c": false
 },
 {
  "topic": "Rezervasyon doğrulama",
  "trainer": "Eğitmen",
  "objective": "Girişten önce rezervasyon bilgisindeki hataları yakalamak.",
  "activity": "Ertesi günün giriş listesinde tarih, oda tipi, kişi sayısı, pansiyon, ödeme durumu ve özel istek kontrol edilir.",
  "outcome": "20 rezervasyonu kontrol eder, eksikleri listeleyip Rezervasyon departmanına iletir.",
  "method": "Liste kontrolü",
  "c": false
 },
 {
  "topic": "Misafir kaydı",
  "trainer": "Eğitmen",
  "objective": "Kimlik ve kayıt bilgisini eksiksiz ve gizli biçimde almak.",
  "activity": "Kimlik veya pasaportla kayıt alıştırması yapılır; belge işlem biter bitmez sahibine verilir. Eğitmen aktarır: zorunlu kayıt alanları, imza formu, resmi makam bildirimi ve belge saklama kuralı.",
  "outcome": "10 kayıtta eksik veya hatalı alan olmaz.",
  "method": "Kayıt kontrolü",
  "c": false
 },
 {
  "topic": "PMS kullanımı ve temel ekranlar",
  "trainer": "Eğitmen",
  "objective": "Elektraweb üzerinde günlük işlemleri doğru ekrandan yapmak.",
  "activity": "Rezervasyon arama, oda durumu, misafir kartı, folyo ve giriş/çıkış listeleri uygulanır. Eğitmen aktarır: kullanılacak ekranlar, yetkiler ve eğitim ortamı.",
  "outcome": "Verilen 5 işlemi yardımsız ve doğru kayıtla tamamlar.",
  "method": "Sistem uygulaması",
  "c": false
 },
 {
  "topic": "Check-in",
  "trainer": "Eğitmen",
  "objective": "Girişi doğru, anlaşılır ve bekletmeden tamamlamak.",
  "activity": "Karşılama, kimlik, rezervasyon teyidi, ödeme veya provizyon, oda teslimi ve bilgilendirme adımları gözetim altında uygulanır. Eğitmen aktarır: hedef işlem süresi ve provizyon kuralı.",
  "outcome": "Üst üste 5 girişte adım atlamaz.",
  "method": "Gözlemli uygulama",
  "c": false
 },
 {
  "topic": "Oda tahsisi",
  "trainer": "Eğitmen",
  "objective": "Misafir isteğine ve oda durumuna uygun odayı vermek.",
  "activity": "Özel istek, varış saati, erişilebilirlik ihtiyacı ve oda durumuna göre tahsis yapılır.",
  "outcome": "Temiz ve kontrol edilmemiş odayı teslim etmez; aynı odayı iki kez vermez.",
  "method": "Liste kontrolü",
  "c": false
 },
 {
  "topic": "Ödeme ve folyo işlemleri",
  "trainer": "Eğitmen",
  "objective": "Folyoyu doğru okumak, tahsilatı doğru kaydetmek.",
  "activity": "Örnek folyo üzerinde harcama kontrolü, bölme ve tahsilat uygulanır. Eğitmen aktarır: ödeme türleri, döviz kuru kaynağı, indirim ve iptal yetkisi, fatura kuralları.",
  "outcome": "5 örnek folyoda tutar ve kayıt hatası olmaz.",
  "method": "Folyo kontrolü",
  "c": false
 },
 {
  "topic": "Check-out",
  "trainer": "Eğitmen",
  "objective": "Çıkışı açık bakiye ve eksik teslim bırakmadan kapatmak.",
  "activity": "Folyo misafirle gözden geçirilir, ödeme alınır, anahtar ve emanetler teslim alınır, bagaj ve ulaşım ihtiyacı sorulur.",
  "outcome": "5 çıkışta açık bakiye ve kapatılmamış oda kalmaz.",
  "method": "Gözlemli uygulama",
  "c": false
 },
 {
  "topic": "Oda değişikliği",
  "trainer": "Eğitmen",
  "objective": "Oda değişikliğini tüm birimlere bildirerek yapmak.",
  "activity": "Neden kaydedilir, yeni oda hazırlanır, anahtar yenilenir, bagaj için Bell Desk, oda için Housekeeping ve Santral bilgilendirilir. Eğitmen aktarır: onay gerektiren değişiklikler ve fiyat farkı kuralı.",
  "outcome": "Değişiklikte sistem, anahtar ve bildirimler aynı anda güncellenir.",
  "method": "Örnek olay",
  "c": false
 },
 {
  "topic": "Geç çıkış",
  "trainer": "Eğitmen",
  "objective": "Geç çıkış talebini müsaitlik ve yetkiye göre yanıtlamak.",
  "activity": "Müsaitlik ve yeni girişler kontrol edilir, karar ve ücret kaydedilir, Housekeeping bilgilendirilir. Eğitmen aktarır: ücretsiz süre, ücret tablosu ve onay yetkisi.",
  "outcome": "Yetkisini aşan söz vermez; onaylanan saati kayda geçirir.",
  "method": "Rol canlandırma",
  "c": false
 },
 {
  "topic": "VIP ve özel misafirler",
  "trainer": "Supervisor",
  "objective": "VIP, balayı ve özel günleri girişten önce hazırlamak.",
  "activity": "Günün VIP ve balayı listesi incelenir; oda, ikram ve karşılama kontrol edilir. Eğitmen aktarır: VIP seviyeleri, ikramlar ve karşılayacak kişiler.",
  "outcome": "Giriş öncesi hazırlık kontrolünü eksiksiz yapar.",
  "method": "Kontrol listesi",
  "c": false
 },
 {
  "topic": "Şikâyet yönetimi",
  "trainer": "Supervisor",
  "objective": "Şikâyeti sahiplenmek, çözmek ve takibini kapatmak.",
  "activity": "Dinle, özür dile, anladığını tekrar et, seçenek ve süre söyle, kaydet, geri ara adımları canlandırılır. Eğitmen aktarır: telafi seçenekleri ve resepsiyonistin yetki sınırı.",
  "outcome": "Her şikâyette kayıt, sorumlu ve geri dönüş saati bulunur.",
  "method": "Rol canlandırma",
  "c": false
 },
 {
  "topic": "Vardiya devri",
  "trainer": "Eğitmen",
  "objective": "Sonraki vardiyaya eksiksiz bilgi bırakmak.",
  "activity": "Açık talep, bekleyen ödeme, sorunlu oda ve beklenen girişler devir notuna yazılır ve sözlü aktarılır.",
  "outcome": "Devralan kişi ek soru sormadan açık işleri sürdürebilir.",
  "method": "Devir notu kontrolü",
  "c": false
 },
 {
  "topic": "Housekeeping, Bell Desk ve Rezervasyon koordinasyonu",
  "trainer": "Eğitmen",
  "objective": "Departmanlar arası bilgi kaybını önlemek.",
  "activity": "Erken giriş, oda değişikliği, bagaj ve rezervasyon hatası örnekleri üzerinden bildirim yapılır.",
  "outcome": "Bildirimlerini teyit alıp kapanışını kontrol ederek tamamlar.",
  "method": "Örnek olay",
  "c": false
 }
]$j$::jsonb) as x(topic text, trainer text, objective text, activity text, outcome text, method text, c boolean)
  where i.program_id = pid and i.topic = x.topic and i.objective is null and i.activity is null and i.outcome is null;

  insert into training_items (program_id, stage, day_no, sort, topic, trainer, objective, activity, outcome, method)
  select pid, x.stage, x.day_no, x.sort, x.topic, x.trainer, x.objective, x.activity, x.outcome, x.method
  from jsonb_to_recordset($j$[
 {
  "stage": 4,
  "day_no": 15,
  "sort": 14,
  "topic": "Artan sorumluluk: gözetim altında tam vardiya",
  "trainer": "Eğitmen",
  "objective": "Bir vardiyanın işlerini önceliklendirerek yürütmek.",
  "activity": "Giriş, çıkış, telefon ve talepleri personel yönetir; eğitmen yalnızca gerektiğinde müdahale eder.",
  "outcome": "İki tam vardiyada kritik hata olmaz, açık işler devre yazılır.",
  "method": "Gözlem"
 },
 {
  "stage": 4,
  "day_no": 22,
  "sort": 15,
  "topic": "Yeterlilik haftası: gözlemli bağımsız vardiya",
  "trainer": "Supervisor",
  "objective": "Bağımsız çalışmaya hazır olduğunu göstermek.",
  "activity": "Yazılı test, senaryo canlandırmaları ve gözlemli vardiya yapılır.",
  "outcome": "Final değerlendirme için tüm maddeler, test ve senaryolar tamamlanır.",
  "method": "Test, senaryo, gözlem"
 }
]$j$::jsonb) as x(stage int, day_no int, sort int, topic text, trainer text, objective text, activity text, outcome text, method text)
  where not exists (select 1 from training_items i where i.program_id = pid and i.topic = x.topic);

  if not exists (select 1 from training_scenarios where program_id = pid) then
    insert into training_scenarios (program_id, title, situation, expected, procedure, mistakes, needs_confirm, created_at)
    select pid, x.title, x.situation, x.expected, x.procedure, x.mistakes, x.c, now() + x.n * interval '1 millisecond'
    from jsonb_to_recordset($j$[
 {
  "n": 0,
  "title": "Oda hazır değilken erken giriş",
  "situation": "Misafir sabah erken saatte geliyor; ayrılan oda henüz hazır değil.",
  "expected": "Karşılar; uygun hazır oda varsa ücretsiz verir. Yoksa durumu açıkça söyler, tahmini saati bildirir ve MICE misafiri değilse kahvaltı ikram eder.",
  "procedure": "Kaydı tamamla; uygunluk varsa odayı ücretsiz ver. Oda yoksa bagajı Bell Desk'e teslim et; MICE misafirleri dışındakilere kahvaltı ikram et; Housekeeping'den odayı öncelikli iste; hazır olunca misafiri ara.",
  "mistakes": "Erken giriş için ücret istemek; MICE istisnasını atlamak; kesin olmayan saat vermek; kontrol edilmemiş odayı teslim etmek.",
  "c": false
 },
 {
  "n": 1,
  "title": "Rezervasyon bulunamıyor",
  "situation": "Misafir onay belgesi gösteriyor ancak sistemde kayıt görünmüyor.",
  "expected": "Sakin kalır, misafiri suçlamaz; rezervasyonun kontrolü için Rezervasyon departmanı ile iletişime geçer.",
  "procedure": "Soyad, onay numarası, acente ve tarihle ara; rezervasyonun kontrolü için Rezervasyon departmanı ile iletişime geç; misafiri bilgilendir; çözülmezse Shift Leader'a aktar.",
  "mistakes": "\"Rezervasyonunuz yok\" deyip bırakmak; yetkisiz fiyatla yeni kayıt açmak.",
  "c": false
 },
 {
  "n": 2,
  "title": "Yoğun saatte desk ve telefon aynı anda",
  "situation": "Desk'te giriş yapan bir misafir ve arkasında bekleyenler var; telefon ısrarla çalıyor.",
  "expected": "Önündeki misafirden izin ister, bekleyenleri fark ettiğini belli eder, kimseyi takipsiz bırakmaz.",
  "procedure": "Telefonu kısaca yanıtla, adı ve konuyu not al, geri arayacağın süreyi söyle; desk'teki işleme dön; kuyruk için destek iste; sözünü verdiğin sürede geri ara.",
  "mistakes": "Telefonu açık unutmak; desk'teki misafire sormadan uzun görüşme yapmak; geri aramayı unutmak.",
  "c": false
 },
 {
  "n": 3,
  "title": "Folyoda itiraz edilen harcama",
  "situation": "Misafir çıkışta bir harcamayı kabul etmiyor; arkada kuyruk var.",
  "expected": "İtirazı dinler, belgeyi kontrol eder, ilgili departmana bilgi verip araştırılmasını ister ve durumu yöneticisine aktarır.",
  "procedure": "Harcama belgesini kontrol et; ilgili departmana bilgi ver ve araştırılmasını iste; durumu yöneticine aktar; sonucu misafire bildir ve kaydet; kuyruk için destek iste.",
  "mistakes": "Belgeye bakmadan silmek; yöneticiye bilgi vermemek; misafirle desk'te tartışmak.",
  "c": false
 },
 {
  "n": 4,
  "title": "Oda numarası ve misafir bilgisi isteyen ziyaretçi",
  "situation": "Bir kişi, yakını olduğunu söyleyerek bir misafirin oda numarasını soruyor.",
  "expected": "Bilgi vermez, konaklayıp konaklamadığını doğrulamaz; nazikçe mesaj iletmeyi önerir.",
  "procedure": "Ziyaretçinin adını al; misafire dahili hattan ulaşıp onayını iste; ısrarda Güvenlik ve Shift Leader'ı bilgilendir.",
  "mistakes": "Oda numarasını söylemek veya görünür yazmak; kapıya yönlendirmek.",
  "c": false
 },
 {
  "n": 5,
  "title": "Dolu odaya giriş verilmesi",
  "situation": "Yeni giriş yapan misafir, verilen odada başka birinin eşyalarının olduğunu söyleyerek desk'i arıyor.",
  "expected": "Mazeret anlatmadan özür diler, iki misafirin gizliliğini korur ve hemen yeni oda sağlar.",
  "procedure": "Oda durumunu sistemden kontrol et; hazır olduğu doğrulanmış yeni odayı ver; Bell Desk ile anahtar ve bagajı ulaştır; eski odanın anahtarını iptal et; Shift Leader ve Housekeeping'i bilgilendir; hatayı kayda geçir.",
  "mistakes": "Diğer misafirin adını veya bilgisini söylemek; misafirden odada beklemesini istemek; kayıt hatasını bildirmemek.",
  "c": false
 },
 {
  "n": 6,
  "title": "Gürültü şikâyeti",
  "situation": "Gece vardiyasında misafir yan odadan gelen gürültüden şikâyet ediyor.",
  "expected": "Özür diler, ne yapacağını ve ne zaman döneceğini söyler, geri arar.",
  "procedure": "Odayı ara, gerekirse Güvenlik gönder; 10-15 dakika içinde şikâyet sahibini ara; sürerse Shift Leader'a aktar; kaydet. Eğitmen aktarır: oda değişikliği ve müdahale yetkisi.",
  "mistakes": "Geri dönmemek; şikâyet edenin kimliğini diğer odaya söylemek.",
  "c": false
 },
 {
  "n": 7,
  "title": "Odada arıza",
  "situation": "Misafir klimanın çalışmadığını üçüncü kez bildiriyor.",
  "expected": "Tekrar ettiğini kabul eder, sahiplenir, seçenek sunar.",
  "procedure": "Önceki kayıtları kontrol et; Teknik Servis'e öncelikli ilet; süre aşılırsa oda değişikliği öner; Shift Leader'a bildir; sonucu misafirle teyit et.",
  "mistakes": "Yeni kayıt açıp geçmişi yok saymak; kontrol etmeden \"yapıldı\" demek.",
  "c": false
 },
 {
  "n": 8,
  "title": "Geç çıkış talebi, oda satılmış",
  "situation": "Misafir akşama kadar odada kalmak istiyor; aynı odaya öğleden sonra giriş var.",
  "expected": "Net yanıt verir ve alternatif sunar.",
  "procedure": "Müsaitliği kontrol et; onaylanabilecek en geç saati veya başka seçeneği söyle; bagaj emaneti öner; kararı Housekeeping'e bildir. Eğitmen aktarır: geç çıkış ücreti ve yetkisi.",
  "mistakes": "Kontrol etmeden onaylamak; yalnızca \"olmaz\" demek.",
  "c": false
 },
 {
  "n": 9,
  "title": "Balayı çiftinin hazırlığı yapılmamış",
  "situation": "Girişte misafir balayı olduğunu söylüyor; odada hazırlık yok.",
  "expected": "Mazeret anlatmadan özür diler, hazırlığın süresini söyler.",
  "procedure": "Kaydı kontrol et; ilgili departmanlardan hazırlığı iste; Shift Leader'ı bilgilendir; hazır olunca teyit et; hatanın nedenini devre yaz. Eğitmen aktarır: balayı ikramları ve telafi seçenekleri.",
  "mistakes": "Başka departmanı misafir önünde suçlamak.",
  "c": false
 },
 {
  "n": 10,
  "title": "Desk'te sağlık acili",
  "situation": "Lobide bir misafir fenalaşıp yere yığılıyor.",
  "expected": "Soğukkanlı kalır, yardım çağırır, misafiri yalnız bırakmaz.",
  "procedure": "Otelin acil arama sırasını başlat; yer ve durumu net bildir; kalabalığı uzaklaştır; yetkisi ve eğitimi olmayan müdahale yapmaz; olayı kaydet. Eğitmen aktarır: acil numaralar, doktor çağırma sırası ve olay raporu formu.",
  "mistakes": "İlaç vermek; misafiri gereksiz taşımak; aramayı başkasının yaptığını varsaymak.",
  "c": false
 },
 {
  "n": 11,
  "title": "Vardiya sonu kasa farkı",
  "situation": "Devir öncesi sayımda kasa ile sistem tutmuyor.",
  "expected": "Farkı gizlemez, kendi parasından tamamlamaz, hemen bildirir.",
  "procedure": "İşlemleri ve belgeleri karşılaştır; yeniden say; Shift Leader'a bildir; farkı kayda geçir ve tutanak sürecini başlat. Eğitmen aktarır: kasa farkı tutanağı ve onay süreci.",
  "mistakes": "Farkı kapatmak için kayıt değiştirmek; devirde söylememek.",
  "c": false
 }
]$j$::jsonb) as x(n int, title text, situation text, expected text, procedure text, mistakes text, c boolean);
  end if;

  if not exists (select 1 from training_questions where program_id = pid) then
    insert into training_questions (program_id, question, options, correct, created_at)
    select pid, x.question, array(select jsonb_array_elements_text(x.options)), x.correct, now() + x.n * interval '1 millisecond'
    from jsonb_to_recordset($j$[
 {
  "n": 0,
  "question": "Resepsiyona misafir yaklaşırken telefonda başka bir işle ilgileniyorsunuz. İlk yapmanız gereken nedir?",
  "options": [
   "İşi bitirene kadar ekrana bakmaya devam etmek",
   "Göz teması kurup beklediğini fark ettiğinizi belli etmek",
   "Misafiri başka noktaya göndermek"
  ],
  "correct": 2
 },
 {
  "n": 1,
  "question": "Ziyaretçi bir misafirin oda numarasını soruyor. Doğru davranış hangisidir?",
  "options": [
   "Soyadını doğru söylerse numarayı vermek",
   "Numarayı kâğıda yazıp vermek",
   "Numarayı vermemek, misafire ulaşıp onay istemek"
  ],
  "correct": 3
 },
 {
  "n": 2,
  "question": "Check-in sırasında oda numarasını nasıl bildirirsiniz?",
  "options": [
   "Yüksek sesle söylerim",
   "Yazılı olarak gösteririm, yüksek sesle söylemem",
   "Santralden aratırım"
  ],
  "correct": 2
 },
 {
  "n": 3,
  "question": "Rezervasyon sistemde görünmüyorsa ilk adım nedir?",
  "options": [
   "Farklı bilgilerle aramak ve Rezervasyon ile teyit etmek",
   "Misafire rezervasyonu olmadığını söylemek",
   "Yeni fiyatla kayıt açmak"
  ],
  "correct": 1
 },
 {
  "n": 4,
  "question": "Hangi oda misafire teslim edilebilir?",
  "options": [
   "Çıkışı yapılmış, temizlenmemiş oda",
   "Temizlendiği ve hazır olduğu sistemde doğrulanmış oda",
   "Boş görünen herhangi bir oda"
  ],
  "correct": 2
 },
 {
  "n": 5,
  "question": "Oda değişikliğinde hangisi eksik bırakılmamalıdır?",
  "options": [
   "Yalnızca anahtarı yenilemek",
   "Sistem, anahtar ve ilgili departman bildirimlerini birlikte güncellemek",
   "Değişikliği vardiya sonunda sisteme girmek"
  ],
  "correct": 2
 },
 {
  "n": 6,
  "question": "Kimliği doğrulanamayan kişi yeni oda kartı istiyor. Ne yaparsınız?",
  "options": [
   "Oda numarasını biliyorsa veririm",
   "Doğrulama yapılmadan kart vermem",
   "Eski kartı iptal etmeden yenisini veririm"
  ],
  "correct": 2
 },
 {
  "n": 7,
  "question": "Şikâyette doğru sıra hangisidir?",
  "options": [
   "Savunma, açıklama, kapatma",
   "Dinleme, özür, anladığını teyit, çözüm ve süre, takip",
   "Yöneticiye yönlendirip ilgilenmeme"
  ],
  "correct": 2
 },
 {
  "n": 8,
  "question": "Yetkinizi aşan bir telafi isteniyorsa ne yaparsınız?",
  "options": [
   "Misafiri memnun etmek için söz veririm",
   "Shift Leader'a aktarır, misafire geri dönüş süresi söylerim",
   "İsteği yok sayarım"
  ],
  "correct": 2
 },
 {
  "n": 9,
  "question": "Vardiya sonu kasa farkında doğru davranış hangisidir?",
  "options": [
   "Kendi paramla tamamlamak",
   "Sonraki vardiyaya bırakmak",
   "Yeniden sayıp yöneticiye bildirmek ve kayda geçirmek"
  ],
  "correct": 3
 },
 {
  "n": 10,
  "question": "İyi bir devir notunda hangisi bulunur?",
  "options": [
   "Açık iş, oda no, sorumlu, son saat ve yapılanlar",
   "Yalnızca \"yoğun vardiyaydı\"",
   "Sadece tamamlanan işler"
  ],
  "correct": 1
 },
 {
  "n": 11,
  "question": "Geç çıkış talebinde karar vermeden önce neyi kontrol edersiniz?",
  "options": [
   "Misafirin milliyetini",
   "Oda müsaitliğini, gelecek girişleri ve yetki kuralını",
   "Yalnızca lobinin yoğunluğunu"
  ],
  "correct": 2
 },
 {
  "n": 12,
  "question": "Check-out sırasında hangisi yapılmalıdır?",
  "options": [
   "Folyoyu misafirle gözden geçirip bakiyeyi kapatmak",
   "Folyoyu göstermeden tahsilat yapmak",
   "Anahtarı sormadan çıkışı kapatmak"
  ],
  "correct": 1
 },
 {
  "n": 13,
  "question": "Ertesi günün girişlerinde eksik bilgi gördünüz. Ne zaman çözülmelidir?",
  "options": [
   "Misafir geldiğinde",
   "Giriş öncesinde, ilgili departmana bildirilerek",
   "Çıkışta"
  ],
  "correct": 2
 },
 {
  "n": 14,
  "question": "Kimlik veya pasaport işlemden sonra ne yapılır?",
  "options": [
   "Desk'te bekletilir",
   "Hemen sahibine teslim edilir",
   "Başka misafirle birlikte toplu verilir"
  ],
  "correct": 2
 },
 {
  "n": 15,
  "question": "Bir soruya cevabı bilmiyorsunuz. Hangisi doğrudur?",
  "options": [
   "Tahmini bilgi vermek",
   "\"Bilmiyorum\" deyip konuyu kapatmak",
   "Öğrenip döneceğinizi söylemek ve dönmek"
  ],
  "correct": 3
 },
 {
  "n": 16,
  "question": "Sistem kullanıcı hesabı için hangisi doğrudur?",
  "options": [
   "Yoğunlukta arkadaşımın hesabını kullanırım",
   "Herkes kendi hesabını kullanır ve ayrılırken oturumu kapatır",
   "Şifreyi desk'e not ederim"
  ],
  "correct": 2
 },
 {
  "n": 17,
  "question": "Teknik arıza bildiriminde hangi bilgiler gerekir?",
  "options": [
   "Oda no, arıza, saat ve misafirin uygunluğu",
   "Yalnızca kat numarası",
   "Yalnızca misafirin adı"
  ],
  "correct": 1
 },
 {
  "n": 18,
  "question": "VIP girişi için hazırlık ne zaman kontrol edilir?",
  "options": [
   "Misafir desk'e geldiğinde",
   "Giriş saatinden önce",
   "İlk gecenin sonunda"
  ],
  "correct": 2
 },
 {
  "n": 19,
  "question": "Lobide sağlık acili yaşandığında hangisi yanlıştır?",
  "options": [
   "Acil arama sırasını başlatmak",
   "Misafire kendi ilacınızı vermek",
   "Kalabalığı uzaklaştırmak"
  ],
  "correct": 2
 }
]$j$::jsonb) as x(n int, question text, options jsonb, correct int);
  end if;
  -- İçerik 2026-12-05'te yönetim tarafından onaylandı
  update training_items set needs_confirm = false where program_id = pid;
end $mig$;

commit;
