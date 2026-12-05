-- v37: Eğitim içeriği, kalan altı pozisyon (Buggy Driver içeriği OPS-BGY-001 prosedürüne dayanır). v36'dan sonra bir kez çalıştırın.
-- Yalnızca taslaklara yazar; elle girilmiş metinlerin, senaryoların ve soruların üzerine yazmaz.
begin;

do $mig$
declare d jsonb; pid uuid;
begin
  for d in select * from jsonb_array_elements($j$[
 {
  "pos": "buggy",
  "handbook": "GÖREVİN AMACI\nOtel, rezidans ve plaj arasında misafir transferini güvenli, düzenli ve güler yüzlü yürütmek. Güvenlik, hızdan önce gelir.\n\nÖN BÜRODAKİ YERİ\nVardiya amirine bağlı çalışır; Bell Desk, Resepsiyon, Rezidans ve Güvenlik ile koordinedir.\n\nVARDİYA BAŞI\n- Devir alınan aracı devreden şoförle fiziksel kontrol etmek, Araç Devir Formu'nu imzalamak.\n- Sabah vardiyasında araçların iç ve dış temizliğini yapmak.\n- WhatsApp grubunu, telsizi ve bildirilen VIP transferlerini kontrol etmek.\n\nVARDİYA İÇİNDE\n- Talepte gruba varış yeri ve tahmini süre yazmak, bitince \"Görev tamamlandı\" bildirmek.\n- Yaya alanlarında azami 10 km/saat; acele durumda da aşılmaz.\n- Kapıları kendisi açıp kapatmak; herkes oturmadan hareket etmemek.\n- Açık buggy arkasında yük taşımamak; kapasiteyi aşmamak.\n\nVARDİYA SONU\n- Km, şarj / yakıt ve hasarları forma yazmak, Özet Devir Formu ile üst yöneticiye teslim etmek.\n- Aracı park yerine çekip şarja bağlamak.\n\nRAPORLAMA\nKaza veya olay üst yönetime derhal; arıza, şarj istasyonu sorunu, bariyer arızası ve anlaşmazlık vardiya amirine bildirilir.\n\nARAÇ VE İLETİŞİM\nBuggy, telsiz / telefon, WhatsApp operasyon grubu (yalnız iş için), Araç Devir Formu, Özet Devir Formu. Anahtar şoförün üzerinde veya emanet kutusunda durur.\n\nMİSAFİR HİZMET STANDARDI\n- Temiz üniforma, güler yüz, adıyla hitap.\n- Görevde telefon görüşmesi, yemek ve içecek yok; cihaz sessizde.\n- Alkol veya uyuşturucu etkisinde araç kullanmak kesinlikle yasaktır ve derhal işten çıkarma nedenidir.\n- Güzergâh ve hizmet noktaları hakkında doğru bilgi vermek.",
  "items": [
   {
    "topic": "Personel evrakları ve işe giriş hazırlığı",
    "objective": "İlk gün eksiksiz başlamak.",
    "activity": "Evrak listesi tek tek kontrol edilir. Eğitmen aktarır: istenen evraklar ve teslim edilecek birim.",
    "outcome": "İlk günden önce eksik evrak kalmaz.",
    "method": "Kontrol listesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Üniforma ve ekipman hazırlığı",
    "objective": "İlk gün uygun görünüm ve ekipmanla başlamak.",
    "activity": "Üniforma denemesi, yaka kartı ve ekipman teslimi.",
    "outcome": "Üniforma ve ekipman imza karşılığı teslim edilir.",
    "method": "Teslim kontrolü",
    "trainer": "Supervisor"
   },
   {
    "topic": "Çalışma noktası ve sistem erişimleri",
    "objective": "Kişiye özel erişimlerin hazır olması.",
    "activity": "Buggy WhatsApp operasyon grubuna ekleme, telsiz / telefon teslimi ve görev uygulaması hesabı.",
    "outcome": "Personel gerekli kanallara kendi erişimiyle ulaşır.",
    "method": "Giriş denemesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Eğitim materyalleri ve eğitmen ataması",
    "objective": "Eğitimin sahibinin ve planının belli olması.",
    "activity": "Eğitmen atanır, program paylaşılır, ilk haftanın vardiyaları eğitmenle eşleştirilir.",
    "outcome": "Personel eğitmenini ve ilk hafta planını bilir.",
    "method": "Kontrol listesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel tanıtımı ve organizasyon yapısı",
    "objective": "Otelin yapısını ve yönetim kadrosunu tanımak.",
    "activity": "Organizasyon şeması anlatılır ve otel turu yapılır.",
    "outcome": "Departman müdürlerini ve nöbetçi müdür uygulamasını sayar.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel olanakları ve hizmet noktaları",
    "objective": "Misafirin sorduğu yerleri ve saatleri doğru aktarmak.",
    "activity": "Otel, rezidans, plaj, restoran, bar, havuz, spa ve etkinlik alanları gezilir. Eğitmen aktarır: güncel hizmet saatleri ve ücretli hizmetler.",
    "outcome": "Seçilen 10 sorunun tamamında doğru yer ve saati verir.",
    "method": "Sözlü test",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Departman yapısı ve raporlama hattı",
    "objective": "Hangi konuyu kime ileteceğini bilmek.",
    "activity": "Raporlama hattı çizilir: Buggy Driver, vardiya amiri, Ön Büro Supervisor, Ön Büro Müdürü.",
    "outcome": "Beş örnek olayda doğru kişiyi söyler.",
    "method": "Örnek olay",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel kuralları ve personel davranışı",
    "objective": "Davranış ve gizlilik kurallarını uygulamak.",
    "activity": "Kurallar okunur, örnek durumlar tartışılır. Eğitmen aktarır: telefon, mola, bahşiş, hediye ve misafirle özel iletişim kuralları.",
    "outcome": "Gizlilik örneklerinde doğru davranışı seçer.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Kişisel bakım ve görünüm standartları",
    "objective": "Vardiya boyunca standarda uygun görünümü korumak.",
    "activity": "Vardiya başı görünüm kontrolü eğitmenle yapılır. Eğitmen aktarır: saç, sakal, makyaj, takı, parfüm ve ayakkabı standartları.",
    "outcome": "Üç vardiya üst üste uyarısız kontrolden geçer.",
    "method": "Gözlem",
    "trainer": "Supervisor"
   },
   {
    "topic": "Misafirle iletişim standartları",
    "objective": "Karşılama, hitap ve beden dilini tutarlı uygulamak.",
    "activity": "Türkçe ve İngilizce karşılama, bekletme ve uğurlama canlandırılır; misafire adıyla hitap edilir.",
    "outcome": "Misafiri gecikmeden karşılar ve adını doğru kullanır.",
    "method": "Rol canlandırma",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Acil durum ve güvenlik prosedürleri",
    "objective": "Acil durumda ilk adımları ve arama sırasını bilmek.",
    "activity": "Acil çıkışlar, toplanma noktası ve ilk yardım noktası sahada gösterilir. Eğitmen aktarır: acil numaralar, arama sırası ve tahliye görevi.",
    "outcome": "Yangın ve sağlık vakasında ilk üç adımı söyler.",
    "method": "Saha tatbikatı",
    "trainer": "Güvenlik / Supervisor"
   },
   {
    "topic": "İlgili departmanlarla tanışma",
    "objective": "Günlük çalışılan ekipleri tanımak.",
    "activity": "Birlikte çalışılan departmanlar ziyaret edilir.",
    "outcome": "Her departmanın irtibat kanalını ve sorumlusunu not eder.",
    "method": "Saha turu",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Ön büro yapısı ve iş akışı",
    "objective": "Misafirin rezervasyondan çıkışa izlediği yolu anlamak.",
    "activity": "Örnek bir konaklama baştan sona takip edilir.",
    "outcome": "Akışı ve kendi görevinin yerini doğru sırada anlatır.",
    "method": "Sözlü anlatım",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Pozisyona özel sorumluluklar ve günlük rutin",
    "objective": "Vardiya başı, içi ve sonu işlerini bilmek.",
    "activity": "Eğitmenle bir vardiya gözlenir; pozisyon rehberindeki sıra uygulanır.",
    "outcome": "Vardiya başı kontrollerini hatırlatmasız sayar.",
    "method": "Gözlem",
    "trainer": "Eğitmen"
   },
   {
    "topic": "İletişim kanalları ve diğer departmanlarla koordinasyon",
    "objective": "Doğru bilgiyi doğru kanaldan iletmek.",
    "activity": "Talepler WhatsApp grubundan takip edilir: varış yeri ve tahmini süre yazılır, bitince \"Görev tamamlandı\" yazılır. Acil durumda vardiya amiri telsiz veya telefonla doğrudan aranır.",
    "outcome": "Bildirimlerinde yer, istek, saat ve sorumlu eksiksizdir.",
    "method": "Kayıt kontrolü",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Vardiya prosedürleri ve devir teslim",
    "objective": "A, B ve C vardiyalarının işleyişini ve devri bilmek.",
    "activity": "Devir kayıtları ve açık işler incelenir. Eğitmen aktarır: vardiya saatleri ve devir için erken geliş süresi.",
    "outcome": "Açık işi, sorumlusunu ve son saatini belirterek devreder.",
    "method": "Gözlem",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Standart operasyon prosedürleri (SOP)",
    "objective": "Yazılı prosedürleri bulup uygulamak.",
    "activity": "OPS-BGY-001 Buggy Hizmeti Operasyon Prosedürü baştan sona okunur; Sorumluluk ve Taahhüt Belgesi imzalanır (prosedür güncellenince yeniden). Bir kopya personele verilir, aslı personel dosyasına konur.",
    "outcome": "Prosedürün yerini bilir ve sorulan adımı doğru anlatır.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Vardiya öncesi ve sonrası araç kontrolü",
    "objective": "Arızalı veya hasarlı aracı fark etmeden kullanmamak.",
    "activity": "Devreden ve devralan birlikte kontrol eder: dış yüzey, ayna, lastik, aydınlatma ve sinyal, koltuk ve kemer, şarj / yakıt, km, şarj kablosu, fren, korna, temizlik. Her araca Araç Devir Formu, tüm araçlara Özet Devir Formu doldurulur.",
    "outcome": "Km, şarj / yakıt yüzdesi ve hasarlar eksiksiz; iki imza tam; form üst yöneticiye teslim.",
    "method": "Form kontrolü",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Otel içinde güvenli sürüş",
    "objective": "Yaya alanlarında güvenli sürmek.",
    "activity": "Güzergâhta sürüş: yaya alanlarında azami 10 km/saat; kalabalıkta, çocuk ve engelli misafir yanında daha yavaş. Bariyerde tam duruş. Araç hareket halindeyken veya çalışırken inilmez, binilmez.",
    "outcome": "Gözlemli sürüşlerde hız ve bariyer kuralı ihlali olmaz.",
    "method": "Gözlemli sürüş",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Misafir taşıma prosedürü",
    "objective": "Biniş, yolculuk ve inişi güvenli yönetmek.",
    "activity": "Tam duruş, kapıyı şoför açıp kapatır, hamile / yaşlı / engelli / çocuklu misafire öncelikli yardım, kapasite kontrolü, herkes oturunca hareket. Açık buggy’de uzuvları dışarı çıkarmama uyarısı yapılır.",
    "outcome": "10 transferde adım atlanmaz.",
    "method": "Gözlemli uygulama",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Misafir yardımı ve bagaj koordinasyonu",
    "objective": "Bagajı güvenli taşımak.",
    "activity": "Açık buggy’nin arka bölümüne yük konmaz; küçük çanta kucakta taşınır; valiz için kapalı araç veya taşıma ekipmanı Bell Desk ile ayarlanır.",
    "outcome": "Her senaryoda doğru aracı ve yöntemi seçer.",
    "method": "Örnek olay",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Güzergâh ve lokasyon bilgisi",
    "objective": "Misafiri doğru noktaya en güvenli yoldan götürmek.",
    "activity": "Otel, rezidans ve plaj güzergâhları, hız kısıtlı bölgeler ve bariyerler sürülerek öğrenilir. Talep edilen güzergâh dışına çıkılmaz.",
    "outcome": "Seçilen 10 noktayı yol sormadan bulur.",
    "method": "Saha testi",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Araç temizliği ve şarj / yakıt işlemleri",
    "objective": "Aracı temiz, şarjlı ve düzgün park edilmiş tutmak.",
    "activity": "Sabah vardiyası göreve başlamadan iç ve dış temizlik yapar (yönetici gece vardiyasına alabilir). Araç belirlenen yere park edilir, şarja bağlanır, kablo yere sarkıtılmaz; yangın çıkışı, yaya geçişi ve acil yol kapatılmaz.",
    "outcome": "Park ve şarj kontrolünde uygunsuzluk olmaz.",
    "method": "Saha kontrolü",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Kaza ve acil durum prosedürü",
    "objective": "Kazada doğru sırayla hareket etmek.",
    "activity": "Canlandırma: aracı durdur, misafir güvenliğini sağla, yaralıda ilk yardım ve gerekirse ambulans, alanı güvene al, üst yönetime derhal bildir, yönetici gözetiminde rapor (tanık, konum, saat). İzinsiz alan terk edilmez, kayıt olmadan sürüş sürmez.",
    "outcome": "Adımları sırasıyla ve eksiksiz uygular.",
    "method": "Tatbikat",
    "trainer": "Supervisor"
   },
   {
    "topic": "Bell Captain ve resepsiyonla iletişim",
    "objective": "Talebi kayıpsız alıp kapatmak.",
    "activity": "Talep alınır, gruba varış yeri ve süre yazılır, gecikme olursa güncellenir, bitince \"Görev tamamlandı\" yazılır. Yazışma araç dururken yapılır.",
    "outcome": "Hiçbir talep bildirimsiz ve kapanışsız kalmaz.",
    "method": "Mesaj kaydı kontrolü",
    "trainer": "Eğitmen"
   }
  ],
  "extra": [
   {
    "stage": 4,
    "day_no": 10,
    "sort": 40,
    "topic": "Artan sorumluluk: gözetim altında tam vardiya",
    "trainer": "Eğitmen",
    "objective": "Bir vardiyanın işlerini önceliklendirerek yürütmek.",
    "activity": "Vardiyayı personel yürütür; eğitmen yalnızca gerektiğinde müdahale eder.",
    "outcome": "İki tam vardiyada kritik hata olmaz; açık işler devredilir.",
    "method": "Gözlem"
   },
   {
    "stage": 4,
    "day_no": 17,
    "sort": 41,
    "topic": "Yeterlilik haftası: gözlemli bağımsız vardiya",
    "trainer": "Supervisor",
    "objective": "Bağımsız çalışmaya hazır olduğunu göstermek.",
    "activity": "Yazılı test, senaryo canlandırmaları ve gözlemli vardiya yapılır.",
    "outcome": "Final değerlendirme için tüm maddeler, test ve senaryolar tamamlanır.",
    "method": "Test, senaryo, gözlem"
   }
  ],
  "scenarios": [
   {
    "n": 0,
    "title": "Acele eden misafir",
    "situation": "Misafir restorana geç kaldığını söyleyip hızlanmanızı istiyor.",
    "expected": "Nazikçe reddeder, tahmini süreyi söyler.",
    "procedure": "10 km/saat sınırını koru; süreyi bildir; gerekirse Resepsiyon’dan restorana haber verilmesini iste.",
    "mistakes": "Sınırı aşmak; misafirle tartışmak."
   },
   {
    "n": 1,
    "title": "Açık buggy’ye büyük valiz",
    "situation": "Misafir iki büyük valizi açık buggy’nin arkasına koymak istiyor.",
    "expected": "Güvenlik nedenini açıklar, uygun araç ayarlar.",
    "procedure": "Arkaya yük koyma; Bell Desk’ten kapalı araç veya taşıma ekipmanı iste; süreyi bildir.",
    "mistakes": "\"Bir kerelik\" deyip yüklemek; valizi misafirin kucağına vermek."
   },
   {
    "n": 2,
    "title": "Kapasite fazlası grup",
    "situation": "Araçta yer kalmadı, grubun son iki kişisi de binmek istiyor.",
    "expected": "Kapasiteyi aşmaz, ikinci seferi planlar.",
    "procedure": "Kapasiteyi açıkla; ikinci aracı veya dönüş süresini gruba yaz; bekleyenlere süre ver.",
    "mistakes": "Kucakta veya ayakta yolcu almak."
   },
   {
    "n": 3,
    "title": "Sarkan çocuk",
    "situation": "Açık buggy’de bir çocuk kolunu ve bacağını dışarı sarkıtıyor.",
    "expected": "Aracı güvenle durdurur, ebeveyni nazikçe uyarır.",
    "procedure": "Tam dur; güvenli oturuşu sağla; emin olunca devam et.",
    "mistakes": "Hareket halinde arkaya dönüp uyarmak; görmezden gelmek."
   },
   {
    "n": 4,
    "title": "Hareket halinde inmek isteyen misafir",
    "situation": "Misafir durağa yaklaşırken ayağa kalkıyor.",
    "expected": "Oturmasını ister, tam durunca kapıyı açar.",
    "procedure": "Yavaşça tam dur; kapıyı kendin aç; inişe yardım et.",
    "mistakes": "Yarı hareket halinde indirmek."
   },
   {
    "n": 5,
    "title": "Bariyer arızası",
    "situation": "Güzergâhtaki bariyer yarım açık kalmış.",
    "expected": "Altından geçmez, bildirip güzergâh değiştirir.",
    "procedure": "Tam dur; yöneticiye bildir; onaylı alternatif güzergâhı kullan; misafiri bilgilendir.",
    "mistakes": "Yarı açık bariyerin altından geçmek."
   },
   {
    "n": 6,
    "title": "Küçük çarpma",
    "situation": "Park manevrasında araç bir bordüre çarpıyor, misafir iyi olduğunu söylüyor.",
    "expected": "Küçük olsa da derhal bildirir.",
    "procedure": "Aracı durdur; misafiri kontrol et; üst yönetime bildir; yönetici gözetiminde rapor doldur; izin olmadan sürme veya ayrılma.",
    "mistakes": "Gizlemek; devir formuna yazmamak."
   },
   {
    "n": 7,
    "title": "Gece far arızası",
    "situation": "Gece vardiyasında farlar yanmıyor ve bekleyen bir talep var.",
    "expected": "Görevi sonlandırır ve bildirir.",
    "procedure": "Misafir varsa güvenli yerde dur; yöneticiye bildir; başka araç yönlendir; arızayı forma yaz.",
    "mistakes": "Telefon ışığıyla sürüşe devam etmek."
   },
   {
    "n": 8,
    "title": "Devirde yazılmamış hasar",
    "situation": "Devralırken aynanın kırık olduğunu görüyorsunuz; formda yok.",
    "expected": "Devreden ile birlikte kontrol edip kayda geçirir.",
    "procedure": "Hasarı forma ayrıntılı yaz; iki imzayı al; yöneticiye bildir; güvenli değilse aracı kullanma.",
    "mistakes": "Kaydetmeden devralmak."
   },
   {
    "n": 9,
    "title": "Güzergâh dışı tur isteği",
    "situation": "Misafir otel çevresinde gezinti yaptırmanızı istiyor.",
    "expected": "Nazikçe reddeder, doğru kanalı önerir.",
    "procedure": "Talep edilen hizmet güzergâhında kal; Resepsiyon’dan bilgi alabileceğini söyle.",
    "mistakes": "Güzergâh değiştirmek."
   },
   {
    "n": 10,
    "title": "Sürüşte gelen mesaj",
    "situation": "Misafir taşırken gruba yeni talep düşüyor ve telefon çalıyor.",
    "expected": "Sürüşte telefonla ilgilenmez.",
    "procedure": "Güvenli noktada tam durduktan veya yolcu indirdikten sonra gruba süre yazarak yanıt ver.",
    "mistakes": "Sürerken yazmak veya görüşmek."
   }
  ],
  "questions": [
   {
    "n": 0,
    "question": "Yaya kullanımına açık alanda azami hız nedir?",
    "options": [
     "20 km/saat",
     "10 km/saat",
     "Acele durumda serbest"
    ],
    "correct": 2
   },
   {
    "n": 1,
    "question": "Buggy kapılarını kim açar ve kapatır?",
    "options": [
     "Her durumda şoför",
     "Misafir",
     "Yakında olan kim ise"
    ],
    "correct": 1
   },
   {
    "n": 2,
    "question": "Açık buggy’nin arka bagaj bölümünde ne taşınır?",
    "options": [
     "Küçük valizler",
     "Plaj çantaları",
     "Hiçbir yük taşınmaz"
    ],
    "correct": 3
   },
   {
    "n": 3,
    "question": "Araç ne zaman hareket ettirilir?",
    "options": [
     "Misafir binerken yavaşça",
     "Misafir tam oturduktan sonra",
     "Kapı kapanırken"
    ],
    "correct": 2
   },
   {
    "n": 4,
    "question": "Araç Devir Formu’na her vardiyada mutlaka ne yazılır?",
    "options": [
     "Km ve şarj / yakıt yüzdesi",
     "Yalnızca şoför adı",
     "Yalnızca temizlik saati"
    ],
    "correct": 1
   },
   {
    "n": 5,
    "question": "İmzasız devir formu için doğru olan hangisidir?",
    "options": [
     "Amir isterse geçerlidir",
     "Ertesi gün imzalanması yeterlidir",
     "Geçersizdir"
    ],
    "correct": 3
   },
   {
    "n": 6,
    "question": "Talep tamamlandığında ne yapılır?",
    "options": [
     "Bir şey yapılmaz",
     "Gruba \"Görev tamamlandı\" yazılır",
     "Vardiya sonunda toplu bildirilir"
    ],
    "correct": 2
   },
   {
    "n": 7,
    "question": "Kaza anında ilk yapılacak nedir?",
    "options": [
     "Aracı durdurup misafir güvenliğini sağlamak",
     "Aracı park alanına götürmek",
     "Rapor formunu doldurmak"
    ],
    "correct": 1
   },
   {
    "n": 8,
    "question": "Teknik anormallik fark edilen araç için doğru olan hangisidir?",
    "options": [
     "Dikkatli sürülerek kullanılır",
     "Vardiya sonunda bildirilir",
     "Amire bildirilir ve misafir taşınmaz"
    ],
    "correct": 3
   },
   {
    "n": 9,
    "question": "Yarı açık bariyerle karşılaşınca ne yapılır?",
    "options": [
     "Yavaşça altından geçilir",
     "Tam durulur, yönetici bilgilendirilir",
     "Misafirden başını eğmesi istenir"
    ],
    "correct": 2
   },
   {
    "n": 10,
    "question": "Görev dışındaki elektrikli araç nerede olmalıdır?",
    "options": [
     "Park yerinde, şarja düzgün bağlı",
     "En yakın kapı önünde",
     "Yaya geçişinin yanında"
    ],
    "correct": 1
   },
   {
    "n": 11,
    "question": "Araç anahtarı nerede durur?",
    "options": [
     "Araç üzerinde",
     "Resepsiyon deskinin üstünde",
     "Şoförün üzerinde veya emanet kutusunda"
    ],
    "correct": 3
   }
  ]
 },
 {
  "pos": "bellboy",
  "handbook": "GÖREVİN AMACI\nMisafirin ve bagajının varıştan ayrılışa kadar güvenli, hızlı ve nazik biçimde yönlendirilmesi.\n\nÖN BÜRODAKİ YERİ\nBell Captain / Shift Leader'a bağlıdır; Resepsiyon, Buggy, Housekeeping ve Güvenlik ile çalışır.\n\nVARDİYA BAŞI\n- Devir notu, emanet kayıtları ve bekleyen teslimleri kontrol etmek.\n- Günün giriş, çıkış, VIP ve grup listesine bakmak.\n- Bagaj arabaları ve etiketleri hazırlamak.\n\nVARDİYA İÇİNDE\n- Karşılama, taşıma, odaya eşlik ve emanet işlemlerini yürütmek.\n- Her bagajı sayıp etiketlemek.\n\nVARDİYA SONU\n- Teslim edilmemiş bagaj ve açık talepleri parça sayısı ve yeriyle devretmek.\n\nRAPORLAMA\nHasar, kayıp, sahipsiz çanta ve şüpheli durum derhal Shift Leader'a, gerekirse Güvenlik'e bildirilir.\n\nARAÇ VE BELGELER\nBagaj arabası, etiket ve fiş, emanet kaydı, telsiz / telefon, görev uygulaması.\n\nMİSAFİR HİZMET STANDARDI\n- Misafire adıyla hitap etmek, bagajı izinle almak.\n- Odada gereğinden uzun kalmamak, bahşiş beklentisi göstermemek.\n- Misafir bilgisini ve oda numarasını başkasına söylememek.",
  "items": [
   {
    "topic": "Personel evrakları ve işe giriş hazırlığı",
    "objective": "İlk gün eksiksiz başlamak.",
    "activity": "Evrak listesi tek tek kontrol edilir. Eğitmen aktarır: istenen evraklar ve teslim edilecek birim.",
    "outcome": "İlk günden önce eksik evrak kalmaz.",
    "method": "Kontrol listesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Üniforma ve ekipman hazırlığı",
    "objective": "İlk gün uygun görünüm ve ekipmanla başlamak.",
    "activity": "Üniforma denemesi, yaka kartı ve ekipman teslimi.",
    "outcome": "Üniforma ve ekipman imza karşılığı teslim edilir.",
    "method": "Teslim kontrolü",
    "trainer": "Supervisor"
   },
   {
    "topic": "Çalışma noktası ve sistem erişimleri",
    "objective": "Kişiye özel erişimlerin hazır olması.",
    "activity": "Görev uygulaması hesabı, telsiz / telefon ve bagaj odası erişimi.",
    "outcome": "Personel gerekli kanallara kendi erişimiyle ulaşır.",
    "method": "Giriş denemesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Eğitim materyalleri ve eğitmen ataması",
    "objective": "Eğitimin sahibinin ve planının belli olması.",
    "activity": "Eğitmen atanır, program paylaşılır, ilk haftanın vardiyaları eğitmenle eşleştirilir.",
    "outcome": "Personel eğitmenini ve ilk hafta planını bilir.",
    "method": "Kontrol listesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel tanıtımı ve organizasyon yapısı",
    "objective": "Otelin yapısını ve yönetim kadrosunu tanımak.",
    "activity": "Organizasyon şeması anlatılır ve otel turu yapılır.",
    "outcome": "Departman müdürlerini ve nöbetçi müdür uygulamasını sayar.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel olanakları ve hizmet noktaları",
    "objective": "Misafirin sorduğu yerleri ve saatleri doğru aktarmak.",
    "activity": "Otel, rezidans, plaj, restoran, bar, havuz, spa ve etkinlik alanları gezilir. Eğitmen aktarır: güncel hizmet saatleri ve ücretli hizmetler.",
    "outcome": "Seçilen 10 sorunun tamamında doğru yer ve saati verir.",
    "method": "Sözlü test",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Departman yapısı ve raporlama hattı",
    "objective": "Hangi konuyu kime ileteceğini bilmek.",
    "activity": "Raporlama hattı çizilir: Bellboy, Bell Captain, Shift Leader, Supervisor, Ön Büro Müdürü.",
    "outcome": "Beş örnek olayda doğru kişiyi söyler.",
    "method": "Örnek olay",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel kuralları ve personel davranışı",
    "objective": "Davranış ve gizlilik kurallarını uygulamak.",
    "activity": "Kurallar okunur, örnek durumlar tartışılır. Eğitmen aktarır: telefon, mola, bahşiş, hediye ve misafirle özel iletişim kuralları.",
    "outcome": "Gizlilik örneklerinde doğru davranışı seçer.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Kişisel bakım ve görünüm standartları",
    "objective": "Vardiya boyunca standarda uygun görünümü korumak.",
    "activity": "Vardiya başı görünüm kontrolü eğitmenle yapılır. Eğitmen aktarır: saç, sakal, makyaj, takı, parfüm ve ayakkabı standartları.",
    "outcome": "Üç vardiya üst üste uyarısız kontrolden geçer.",
    "method": "Gözlem",
    "trainer": "Supervisor"
   },
   {
    "topic": "Misafirle iletişim standartları",
    "objective": "Karşılama, hitap ve beden dilini tutarlı uygulamak.",
    "activity": "Türkçe ve İngilizce karşılama, bekletme ve uğurlama canlandırılır; misafire adıyla hitap edilir.",
    "outcome": "Misafiri gecikmeden karşılar ve adını doğru kullanır.",
    "method": "Rol canlandırma",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Acil durum ve güvenlik prosedürleri",
    "objective": "Acil durumda ilk adımları ve arama sırasını bilmek.",
    "activity": "Acil çıkışlar, toplanma noktası ve ilk yardım noktası sahada gösterilir. Eğitmen aktarır: acil numaralar, arama sırası ve tahliye görevi.",
    "outcome": "Yangın ve sağlık vakasında ilk üç adımı söyler.",
    "method": "Saha tatbikatı",
    "trainer": "Güvenlik / Supervisor"
   },
   {
    "topic": "İlgili departmanlarla tanışma",
    "objective": "Günlük çalışılan ekipleri tanımak.",
    "activity": "Birlikte çalışılan departmanlar ziyaret edilir.",
    "outcome": "Her departmanın irtibat kanalını ve sorumlusunu not eder.",
    "method": "Saha turu",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Ön büro yapısı ve iş akışı",
    "objective": "Misafirin rezervasyondan çıkışa izlediği yolu anlamak.",
    "activity": "Örnek bir konaklama baştan sona takip edilir.",
    "outcome": "Akışı ve kendi görevinin yerini doğru sırada anlatır.",
    "method": "Sözlü anlatım",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Pozisyona özel sorumluluklar ve günlük rutin",
    "objective": "Vardiya başı, içi ve sonu işlerini bilmek.",
    "activity": "Eğitmenle bir vardiya gözlenir; pozisyon rehberindeki sıra uygulanır.",
    "outcome": "Vardiya başı kontrollerini hatırlatmasız sayar.",
    "method": "Gözlem",
    "trainer": "Eğitmen"
   },
   {
    "topic": "İletişim kanalları ve diğer departmanlarla koordinasyon",
    "objective": "Doğru bilgiyi doğru kanaldan iletmek.",
    "activity": "Talepler görev uygulaması, telefon ve telsizle alınır; buggy talepleri WhatsApp grubundan takip edilir.",
    "outcome": "Bildirimlerinde yer, istek, saat ve sorumlu eksiksizdir.",
    "method": "Kayıt kontrolü",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Vardiya prosedürleri ve devir teslim",
    "objective": "A, B ve C vardiyalarının işleyişini ve devri bilmek.",
    "activity": "Devir kayıtları ve açık işler incelenir. Eğitmen aktarır: vardiya saatleri ve devir için erken geliş süresi.",
    "outcome": "Açık işi, sorumlusunu ve son saatini belirterek devreder.",
    "method": "Gözlem",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Standart operasyon prosedürleri (SOP)",
    "objective": "Yazılı prosedürleri bulup uygulamak.",
    "activity": "Bagaj karşılama, etiketleme, emanet, oda teslimi ve kayıp eşya prosedürleri okunur.",
    "outcome": "Prosedürün yerini bilir ve sorulan adımı doğru anlatır.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Misafir karşılama ve uğurlama desteği",
    "objective": "Varış ve ayrılışta misafiri bekletmemek.",
    "activity": "Araç kapısında karşılama, adla hitap, bagaj sayısı teyidi, desk’e eşlik ve uğurlama uygulanır.",
    "outcome": "5 varış ve 5 ayrılışta bagaj sayısı teyitsiz kalmaz.",
    "method": "Gösterim ve gözetimli uygulama",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Bagaj taşıma ve tanımlama",
    "objective": "Bagajı karıştırmadan ve hasarsız taşımak.",
    "activity": "Misafirle birlikte sayma, görünen hasarı belirtme, arabaya ağır parça altta yükleme uygulanır.",
    "outcome": "Hiçbir parça etiketsiz veya sayımsız taşınmaz.",
    "method": "Gösterim ve gözetimli uygulama",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Bagaj etiketleme ve emanet",
    "objective": "Emaneti doğru kişiye eksiksiz teslim etmek.",
    "activity": "Etikete ad, oda, parça sayısı, tarih ve teslim saati yazılır; fiş misafire verilir; teslimde fiş eşleştirilir. [HOTEL MANAGEMENT TO CONFIRM]: fiş formatı, kimliksiz teslim kuralı, değerli ve bozulabilir eşya kabulü.",
    "outcome": "10 emanet işleminde kayıt ve fiş tam eşleşir.",
    "method": "Kayıt kontrolü",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Odaya bagaj teslimi",
    "objective": "Bagajı doğru odaya zamanında ulaştırmak.",
    "activity": "Oda ve ad teyidi, kapıyı çalıp haber verme, yerleştirme, parça teyidi ve teslim kaydı uygulanır. Misafir yoksa: [HOTEL MANAGEMENT TO CONFIRM]: odaya misafirsiz bagaj bırakma kuralı ve hedef teslim süresi.",
    "outcome": "Yanlış odaya teslim olmaz.",
    "method": "Gözlemli uygulama",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Oda tanıtımı",
    "objective": "Odayı kısa ve işe yarar biçimde tanıtmak.",
    "activity": "Anahtar, elektrik, klima, kasa, telefon ve acil çıkış bilgisi canlandırılır.",
    "outcome": "Tanıtımı 3-4 dakikada, adım atlamadan yapar.",
    "method": "Rol canlandırma",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Misafire eşlik etme",
    "objective": "Eşlik sırasında güven ve yön bilgisi vermek.",
    "activity": "Yarım adım önde yürüme, asansör ve kapıda öncelik verme, oda numarasını yüksek sesle söylememe uygulanır.",
    "outcome": "Güzergâhı sorunsuz kullanır ve misafiri geride bırakmaz.",
    "method": "Gösterim ve gözetimli uygulama",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Bell desk düzeni",
    "objective": "Desk ve bagaj odasında her parçanın yerini bilmek.",
    "activity": "Emanet raf düzeni, bekleyen teslim listesi ve ekipman kontrolü yapılır.",
    "outcome": "Rastgele sorulan emaneti bir dakika içinde bulur.",
    "method": "Saha kontrolü",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Kayıp bagaj ve kayıp eşya prosedürü",
    "objective": "Kayıpta gecikmeden ve kayıtlı hareket etmek.",
    "activity": "Son görülme yeri, tarif ve saat alınır; arama yapılır; bulunan eşya kayda geçirilip teslim edilir. [HOTEL MANAGEMENT TO CONFIRM]: bulunan eşya teslim birimi, saklama süresi ve teslim belgesi.",
    "outcome": "Her olayda kayıt, sorumlu ve geri dönüş saati vardır.",
    "method": "Örnek olay",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Buggy sürücüleriyle koordinasyon",
    "objective": "Misafir ve bagaj transferini aynı anda planlamak.",
    "activity": "Parça sayısı ve nokta bildirilir; açık buggy arkasına yük konmaz; valiz için kapalı araç veya ekipman istenir.",
    "outcome": "Transferde misafir bagajını beklemez ve güvenlik kuralı ihlal edilmez.",
    "method": "Örnek olay",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Bagaj teslim gecikmesini önleme",
    "objective": "Bekleyen teslimleri görünür tutmak.",
    "activity": "Giriş listesi, hazır olmayan odalar ve bekleyen bagajlar vardiya içinde düzenli kontrol edilir.",
    "outcome": "Vardiya sonunda sahipsiz veya unutulmuş teslim kalmaz.",
    "method": "Liste kontrolü",
    "trainer": "Eğitmen"
   }
  ],
  "extra": [
   {
    "stage": 4,
    "day_no": 10,
    "sort": 40,
    "topic": "Artan sorumluluk: gözetim altında tam vardiya",
    "trainer": "Eğitmen",
    "objective": "Bir vardiyanın işlerini önceliklendirerek yürütmek.",
    "activity": "Vardiyayı personel yürütür; eğitmen yalnızca gerektiğinde müdahale eder.",
    "outcome": "İki tam vardiyada kritik hata olmaz; açık işler devredilir.",
    "method": "Gözlem"
   },
   {
    "stage": 4,
    "day_no": 17,
    "sort": 41,
    "topic": "Yeterlilik haftası: gözlemli bağımsız vardiya",
    "trainer": "Supervisor",
    "objective": "Bağımsız çalışmaya hazır olduğunu göstermek.",
    "activity": "Yazılı test, senaryo canlandırmaları ve gözlemli vardiya yapılır.",
    "outcome": "Final değerlendirme için tüm maddeler, test ve senaryolar tamamlanır.",
    "method": "Test, senaryo, gözlem"
   }
  ],
  "scenarios": [
   {
    "n": 0,
    "title": "Grup girişi",
    "situation": "Aynı anda 40 parçalık grup bagajı geliyor.",
    "expected": "Sayar, etiketler, oda listesine göre dağıtır.",
    "procedure": "Toplam parça sayısını grup sorumlusuyla teyit et; odaya göre etiketle; destek ve buggy iste; teslimleri listeden işaretle.",
    "mistakes": "Saymadan dağıtmaya başlamak."
   },
   {
    "n": 1,
    "title": "Eksik parça",
    "situation": "Misafir üç valizden ikisinin geldiğini söylüyor.",
    "expected": "Sahiplenir ve aramayı başlatır.",
    "procedure": "Etiket ve taşıma kaydını kontrol et; araç, lobi ve komşu teslimleri ara; Shift Leader’a bildir; misafire dönüş saati ver.",
    "mistakes": "\"Gelmemiştir\" deyip bırakmak."
   },
   {
    "n": 2,
    "title": "Hasarlı valiz",
    "situation": "Misafir valizin tekerleğinin kırıldığını söylüyor.",
    "expected": "Tartışmaz, kayda alır ve yöneticiye aktarır.",
    "procedure": "Özür dile; hasarı kaydet; Shift Leader’ı çağır; ne zaman döneceğini söyle.",
    "mistakes": "Tazmin sözü vermek veya suçu misafire yüklemek."
   },
   {
    "n": 3,
    "title": "Oda hazır değil",
    "situation": "Misafir erken geldi, oda hazır değil.",
    "expected": "Bagajı güvenle emanete alır.",
    "procedure": "Etiketle ve fiş ver; oda hazır olunca teslim için Resepsiyon ile takipte kal.",
    "mistakes": "Bagajı lobide sahipsiz bırakmak."
   },
   {
    "n": 4,
    "title": "Fişsiz emanet talebi",
    "situation": "Bir kişi fişini kaybettiğini söyleyip bavul istiyor.",
    "expected": "Doğrulama olmadan teslim etmez.",
    "procedure": "Shift Leader’ı çağır; kimlik ve içerik tarifiyle doğrulat; teslimi imzalı kayda al.",
    "mistakes": "Yalnızca isim söylendi diye vermek."
   },
   {
    "n": 5,
    "title": "Sahipsiz çanta",
    "situation": "Lobide uzun süredir sahibi görünmeyen bir çanta var.",
    "expected": "Dokunmadan güvenliği bilgilendirir.",
    "procedure": "Yakındakilere nazikçe sor; açma ve taşıma; Güvenlik ve Shift Leader’a bildir; alanı gözle.",
    "mistakes": "Çantayı açmak."
   },
   {
    "n": 6,
    "title": "Odada misafir yok",
    "situation": "Bagaj teslimine gittiğinizde kapı açılmıyor.",
    "expected": "Zorlamaz, kurala göre hareket eder.",
    "procedure": "\"Rahatsız etmeyin\" işaretine uy; Resepsiyon ile teyit et; bagajı emanete alıp mesaj bırak.",
    "mistakes": "İzinsiz odaya girmek; koridora bırakmak."
   },
   {
    "n": 7,
    "title": "Açık buggy ve valiz",
    "situation": "Misafir valizleriyle açık buggy’ye binmek istiyor.",
    "expected": "Arkaya yük koydurmaz.",
    "procedure": "Kapalı araç veya taşıma ekipmanı ayarla; süreyi bildir.",
    "mistakes": "Valizi açık buggy arkasına koymak."
   },
   {
    "n": 8,
    "title": "Ayrılışta geç kalan bagaj",
    "situation": "Misafir 10 dakika içinde transfer olacak, bagaj hâlâ odada.",
    "expected": "Önceliklendirir ve bilgi verir.",
    "procedure": "Hemen görevli yönlendir; Resepsiyon ve transfer sorumlusuna haber ver; parça sayısını misafirle teyit et.",
    "mistakes": "Teyitsiz araca yüklemek."
   },
   {
    "n": 9,
    "title": "Kırılacak eşya emaneti",
    "situation": "Misafir elektronik eşya içeren çantayı bırakmak istiyor.",
    "expected": "Riski açıklar ve yöneticiye danışır.",
    "procedure": "Değerli eşya kuralını uygula; görünen durumu not et; Shift Leader’dan onay al.",
    "mistakes": "Kayıtsız kabul etmek."
   }
  ],
  "questions": [
   {
    "n": 0,
    "question": "Bagaj alınırken ilk teyit edilmesi gereken nedir?",
    "options": [
     "Valizin rengi",
     "Parça sayısı ve sahibi",
     "Misafirin ülkesi"
    ],
    "correct": 2
   },
   {
    "n": 1,
    "question": "Emanet teslimi neyle yapılır?",
    "options": [
     "Fiş ve kayıt eşleştirilerek",
     "Sözlü beyanla",
     "Valizi tanıyan personelin onayıyla"
    ],
    "correct": 1
   },
   {
    "n": 2,
    "question": "Eşlik sırasında oda numarası için doğru davranış hangisidir?",
    "options": [
     "Lobide teyit için bağırmak",
     "Diğer misafirlere sormak",
     "Yüksek sesle söylememek"
    ],
    "correct": 3
   },
   {
    "n": 3,
    "question": "Sahipsiz çantada ne yapılır?",
    "options": [
     "İçine bakılır",
     "Açmadan Güvenlik’e bildirilir",
     "Bagaj odasına kaldırılır"
    ],
    "correct": 2
   },
   {
    "n": 4,
    "question": "\"Rahatsız etmeyin\" işareti olan odaya bagaj için ne yapılır?",
    "options": [
     "Kapı zorlanmaz, Resepsiyon ile teyit edilir",
     "Anahtarla girilir",
     "Bagaj kapıda bırakılır"
    ],
    "correct": 1
   },
   {
    "n": 5,
    "question": "Açık buggy’nin arkasına valiz konur mu?",
    "options": [
     "Kısa mesafede evet",
     "Misafir tutarsa evet",
     "Hayır"
    ],
    "correct": 3
   },
   {
    "n": 6,
    "question": "Valiz hasarı bildirilirse ne yapılır?",
    "options": [
     "Hemen tazmin sözü verilir",
     "Kayda alınıp Shift Leader’a aktarılır",
     "Yok sayılır"
    ],
    "correct": 2
   },
   {
    "n": 7,
    "question": "Vardiya devrinde bekleyen bagaj için ne yazılır?",
    "options": [
     "Ad, oda, parça sayısı ve yeri",
     "Yalnızca \"bagaj var\"",
     "Yalnızca oda tipi"
    ],
    "correct": 1
   },
   {
    "n": 8,
    "question": "Odada bagaj tesliminde son adım hangisidir?",
    "options": [
     "Sessizce ayrılmak",
     "Bahşiş beklemek",
     "Parça sayısını misafirle teyit etmek"
    ],
    "correct": 3
   },
   {
    "n": 9,
    "question": "Oda tanıtımında hangisi bulunmalıdır?",
    "options": [
     "Kişisel yorumlar",
     "Acil çıkış ve temel ekipman bilgisi",
     "Diğer misafirlerin odaları"
    ],
    "correct": 2
   },
   {
    "n": 10,
    "question": "Misafire nasıl hitap edilir?",
    "options": [
     "Adıyla",
     "\"Hey\" diyerek",
     "Oda numarasıyla"
    ],
    "correct": 1
   }
  ]
 },
 {
  "pos": "rezidans",
  "handbook": "GÖREVİN AMACI\nRezidans sakinlerinin giriş, konaklama, talep ve çıkış işlemlerini kayıtlı ve güvenli yürütmek.\n\nÖN BÜRODAKİ YERİ\nShift Leader / Supervisor'a bağlıdır; Housekeeping, Teknik Servis, Muhasebe, Güvenlik ve Buggy ile çalışır.\n\nVARDİYA BAŞI\n- Devir notu, açık arızalar, günün giriş-çıkışları ve anahtar kaydı kontrol edilir.\n\nVARDİYA İÇİNDE\n- Giriş-çıkış, anahtar, talep, bakiye takibi ve sakin iletişimi yürütülür.\n\nVARDİYA SONU\n- Teslim edilmemiş anahtar, açık talep ve bekleyen ödeme devredilir.\n\nRAPORLAMA\nKayıp anahtar, hasar, güvenlik olayı, su / elektrik arızası ve ödeme anlaşmazlığı yöneticiye bildirilir.\n\nSİSTEM VE BELGELER\nElektraweb, görev uygulaması, sözleşme dosyası, anahtar kaydı, teslim tutanağı.\n\nMİSAFİR HİZMET STANDARDI\n- Misafire adıyla hitap etmek; uzun süreli sakinle mesafeli ve nazik ilişki.\n- Daireye izinsiz girmemek ve girdirmemek.\n- Sözleşme ve bakiye bilgisini üçüncü kişiyle paylaşmamak.",
  "items": [
   {
    "topic": "Personel evrakları ve işe giriş hazırlığı",
    "objective": "İlk gün eksiksiz başlamak.",
    "activity": "Evrak listesi tek tek kontrol edilir. Eğitmen aktarır: istenen evraklar ve teslim edilecek birim.",
    "outcome": "İlk günden önce eksik evrak kalmaz.",
    "method": "Kontrol listesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Üniforma ve ekipman hazırlığı",
    "objective": "İlk gün uygun görünüm ve ekipmanla başlamak.",
    "activity": "Üniforma denemesi, yaka kartı ve ekipman teslimi.",
    "outcome": "Üniforma ve ekipman imza karşılığı teslim edilir.",
    "method": "Teslim kontrolü",
    "trainer": "Supervisor"
   },
   {
    "topic": "Çalışma noktası ve sistem erişimleri",
    "objective": "Kişiye özel erişimlerin hazır olması.",
    "activity": "Elektraweb, görev uygulaması, anahtar / erişim sistemi hesabı.",
    "outcome": "Personel gerekli kanallara kendi erişimiyle ulaşır.",
    "method": "Giriş denemesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Eğitim materyalleri ve eğitmen ataması",
    "objective": "Eğitimin sahibinin ve planının belli olması.",
    "activity": "Eğitmen atanır, program paylaşılır, ilk haftanın vardiyaları eğitmenle eşleştirilir.",
    "outcome": "Personel eğitmenini ve ilk hafta planını bilir.",
    "method": "Kontrol listesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel tanıtımı ve organizasyon yapısı",
    "objective": "Otelin yapısını ve yönetim kadrosunu tanımak.",
    "activity": "Organizasyon şeması anlatılır ve otel turu yapılır.",
    "outcome": "Departman müdürlerini ve nöbetçi müdür uygulamasını sayar.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel olanakları ve hizmet noktaları",
    "objective": "Misafirin sorduğu yerleri ve saatleri doğru aktarmak.",
    "activity": "Otel, rezidans, plaj, restoran, bar, havuz, spa ve etkinlik alanları gezilir. Eğitmen aktarır: güncel hizmet saatleri ve ücretli hizmetler.",
    "outcome": "Seçilen 10 sorunun tamamında doğru yer ve saati verir.",
    "method": "Sözlü test",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Departman yapısı ve raporlama hattı",
    "objective": "Hangi konuyu kime ileteceğini bilmek.",
    "activity": "Raporlama hattı çizilir: Rezidans Resepsiyonisti, Shift Leader, Supervisor, Ön Büro Müdürü.",
    "outcome": "Beş örnek olayda doğru kişiyi söyler.",
    "method": "Örnek olay",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel kuralları ve personel davranışı",
    "objective": "Davranış ve gizlilik kurallarını uygulamak.",
    "activity": "Kurallar okunur, örnek durumlar tartışılır. Eğitmen aktarır: telefon, mola, bahşiş, hediye ve misafirle özel iletişim kuralları.",
    "outcome": "Gizlilik örneklerinde doğru davranışı seçer.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Kişisel bakım ve görünüm standartları",
    "objective": "Vardiya boyunca standarda uygun görünümü korumak.",
    "activity": "Vardiya başı görünüm kontrolü eğitmenle yapılır. Eğitmen aktarır: saç, sakal, makyaj, takı, parfüm ve ayakkabı standartları.",
    "outcome": "Üç vardiya üst üste uyarısız kontrolden geçer.",
    "method": "Gözlem",
    "trainer": "Supervisor"
   },
   {
    "topic": "Misafirle iletişim standartları",
    "objective": "Karşılama, hitap ve beden dilini tutarlı uygulamak.",
    "activity": "Türkçe ve İngilizce karşılama, bekletme ve uğurlama canlandırılır; misafire adıyla hitap edilir.",
    "outcome": "Misafiri gecikmeden karşılar ve adını doğru kullanır.",
    "method": "Rol canlandırma",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Acil durum ve güvenlik prosedürleri",
    "objective": "Acil durumda ilk adımları ve arama sırasını bilmek.",
    "activity": "Acil çıkışlar, toplanma noktası ve ilk yardım noktası sahada gösterilir. Eğitmen aktarır: acil numaralar, arama sırası ve tahliye görevi.",
    "outcome": "Yangın ve sağlık vakasında ilk üç adımı söyler.",
    "method": "Saha tatbikatı",
    "trainer": "Güvenlik / Supervisor"
   },
   {
    "topic": "İlgili departmanlarla tanışma",
    "objective": "Günlük çalışılan ekipleri tanımak.",
    "activity": "Birlikte çalışılan departmanlar ziyaret edilir.",
    "outcome": "Her departmanın irtibat kanalını ve sorumlusunu not eder.",
    "method": "Saha turu",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Ön büro yapısı ve iş akışı",
    "objective": "Misafirin rezervasyondan çıkışa izlediği yolu anlamak.",
    "activity": "Örnek bir konaklama baştan sona takip edilir.",
    "outcome": "Akışı ve kendi görevinin yerini doğru sırada anlatır.",
    "method": "Sözlü anlatım",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Pozisyona özel sorumluluklar ve günlük rutin",
    "objective": "Vardiya başı, içi ve sonu işlerini bilmek.",
    "activity": "Eğitmenle bir vardiya gözlenir; pozisyon rehberindeki sıra uygulanır.",
    "outcome": "Vardiya başı kontrollerini hatırlatmasız sayar.",
    "method": "Gözlem",
    "trainer": "Eğitmen"
   },
   {
    "topic": "İletişim kanalları ve diğer departmanlarla koordinasyon",
    "objective": "Doğru bilgiyi doğru kanaldan iletmek.",
    "activity": "Talep ve arızalar görev uygulamasına blok ve daire numarasıyla kaydedilir; Housekeeping ve Teknik Servis’e iletilir.",
    "outcome": "Bildirimlerinde yer, istek, saat ve sorumlu eksiksizdir.",
    "method": "Kayıt kontrolü",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Vardiya prosedürleri ve devir teslim",
    "objective": "A, B ve C vardiyalarının işleyişini ve devri bilmek.",
    "activity": "Devir kayıtları ve açık işler incelenir. Eğitmen aktarır: vardiya saatleri ve devir için erken geliş süresi.",
    "outcome": "Açık işi, sorumlusunu ve son saatini belirterek devreder.",
    "method": "Gözlem",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Standart operasyon prosedürleri (SOP)",
    "objective": "Yazılı prosedürleri bulup uygulamak.",
    "activity": "Rezidans giriş-çıkış, anahtar, ödeme takibi ve arıza bildirimi prosedürleri okunur.",
    "outcome": "Prosedürün yerini bilir ve sorulan adımı doğru anlatır.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Rezidans check-in ve check-out",
    "objective": "Daire teslim ve iadesini kayıtlı yapmak.",
    "activity": "Kimlik, sözleşme, anahtar, demirbaş ve sayaç kontrolü uygulanır. [HOTEL MANAGEMENT TO CONFIRM]: teslim tutanağı, sayaç okuma ve depozito kuralı.",
    "outcome": "Teslimde eksik imza veya kayıtsız hasar olmaz.",
    "method": "Gösterim ve gözetimli uygulama",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Uzun ve kısa süreli konaklama işlemleri",
    "objective": "İki konaklama tipini karıştırmamak.",
    "activity": "Örnek dosyalarla giriş, uzatma ve çıkış adımları karşılaştırılır. [HOTEL MANAGEMENT TO CONFIRM]: süre sınırları, temizlik sıklığı ve faturalama dönemi.",
    "outcome": "Verilen dosyada doğru süreci seçer.",
    "method": "Örnek olay",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Daire ve sözleşme bilgisi",
    "objective": "Daire özelliklerini ve sözleşme tarihlerini doğru aktarmak.",
    "activity": "Blok ve daire tipleri gezilir; örnek sözleşmede tarih ve yükümlülükler bulunur. [HOTEL MANAGEMENT TO CONFIRM]: sözleşme bilgisine erişim yetkisi ve paylaşılabilecek maddeler.",
    "outcome": "Yetkisi dışında yorum veya söz vermez.",
    "method": "Soru-cevap",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Anahtar ve erişim yönetimi",
    "objective": "Anahtarı yalnızca yetkili kişiye vermek.",
    "activity": "Kimlik doğrulama, teslim imzası, kayıp ve iptal adımları uygulanır. [HOTEL MANAGEMENT TO CONFIRM]: yetkili kişi tanımı, üçüncü kişiye teslim ve kayıp ücreti.",
    "outcome": "Kayıtsız anahtar hareketi olmaz.",
    "method": "Kayıt kontrolü",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Misafir talep ve şikâyetleri",
    "objective": "Sakinin talebini sonuca ulaştırmak.",
    "activity": "Dinleme, kayıt, süre verme, takip ve geri dönüş canlandırılır.",
    "outcome": "Her talepte sorumlu ve tarih bulunur.",
    "method": "Rol canlandırma",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Housekeeping ve Teknik Servis koordinasyonu",
    "objective": "Daire hizmetlerini randevuyla yönetmek.",
    "activity": "Arıza ve temizlik talebi daire no, tanım, uygun saat ve giriş izniyle açılır.",
    "outcome": "İzinsiz giriş planlanmaz; kapanış teyit edilir.",
    "method": "Örnek olay",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Ödeme ve açık bakiye takibi",
    "objective": "Bakiyeyi zamanında ve gizlilikle takip etmek.",
    "activity": "Açık bakiye listesi incelenir, hatırlatma görüşmesi canlandırılır. [HOTEL MANAGEMENT TO CONFIRM]: ödeme günleri, gecikme adımları ve yetkili kişi.",
    "outcome": "Listede takipsiz bakiye kalmaz.",
    "method": "Liste kontrolü",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Sakin iletişimi ve kayıtlar",
    "objective": "Yazılı iletişimi düzenli ve gizli tutmak.",
    "activity": "Örnek duyuru, mesaj ve görüşme notu hazırlanır.",
    "outcome": "Notlardan olayın geçmişi anlaşılır.",
    "method": "Kayıt kontrolü",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Daire operasyon raporlaması",
    "objective": "Dolu, boş, arızalı ve hareketli daireleri raporlamak.",
    "activity": "Günlük rapor eğitmenle hazırlanır. [HOTEL MANAGEMENT TO CONFIRM]: rapor formatı, saati ve alıcıları.",
    "outcome": "Rapor sistemle tutarlıdır.",
    "method": "Rapor kontrolü",
    "trainer": "Eğitmen"
   }
  ],
  "extra": [
   {
    "stage": 4,
    "day_no": 17,
    "sort": 40,
    "topic": "Artan sorumluluk: gözetim altında tam vardiya",
    "trainer": "Eğitmen",
    "objective": "Bir vardiyanın işlerini önceliklendirerek yürütmek.",
    "activity": "Vardiyayı personel yürütür; eğitmen yalnızca gerektiğinde müdahale eder.",
    "outcome": "İki tam vardiyada kritik hata olmaz; açık işler devredilir.",
    "method": "Gözlem"
   },
   {
    "stage": 4,
    "day_no": 24,
    "sort": 41,
    "topic": "Yeterlilik haftası: gözlemli bağımsız vardiya",
    "trainer": "Supervisor",
    "objective": "Bağımsız çalışmaya hazır olduğunu göstermek.",
    "activity": "Yazılı test, senaryo canlandırmaları ve gözlemli vardiya yapılır.",
    "outcome": "Final değerlendirme için tüm maddeler, test ve senaryolar tamamlanır.",
    "method": "Test, senaryo, gözlem"
   }
  ],
  "scenarios": [
   {
    "n": 0,
    "title": "Su kaçağı",
    "situation": "Alt kattaki sakin tavandan su aktığını bildiriyor.",
    "expected": "Acil olarak ele alır.",
    "procedure": "Teknik Servis’i hemen çağır; üst daireye ulaş; Shift Leader’a bildir; hasarı kaydet.",
    "mistakes": "Ertesi güne bırakmak; izinsiz ve tek başına daireye girmek."
   },
   {
    "n": 1,
    "title": "Yetkisiz anahtar talebi",
    "situation": "Sakinin arkadaşı olduğunu söyleyen biri anahtar istiyor.",
    "expected": "Yetkisiz teslim etmez.",
    "procedure": "Sakine ulaş; yazılı onayı kurala göre al; ulaşılamazsa teslim etme.",
    "mistakes": "Tanıdık görünüyor diye vermek."
   },
   {
    "n": 2,
    "title": "Gecikmiş ödeme",
    "situation": "Sakin açık bakiyesi hatırlatılınca sinirleniyor.",
    "expected": "Gizlilikle ve sakin yürütür.",
    "procedure": "Uygun alanda dökümü göster; itirazı kaydet; Muhasebe ve yöneticiye aktar.",
    "mistakes": "Başkalarının yanında konuşmak; yetkisiz erteleme vermek."
   },
   {
    "n": 3,
    "title": "Teslimde hasar",
    "situation": "Çıkışta masada hasar görülüyor.",
    "expected": "Sakinle birlikte kayda alır.",
    "procedure": "Teslim tutanağıyla karşılaştır; fotoğraf ve not al; yöneticiye bildir.",
    "mistakes": "Tutanaksız ücret yazmak."
   },
   {
    "n": 4,
    "title": "Tekrarlayan klima arızası",
    "situation": "Klima ikinci hafta da arızalı.",
    "expected": "Geçmişi sahiplenir.",
    "procedure": "Eski kayıtları aç; Teknik Servis’ten tarih al; yöneticiye aktar; sakine yazılı bilgi ver.",
    "mistakes": "Yalnızca yeni kayıt açmak."
   },
   {
    "n": 5,
    "title": "Gece dışarıda kalan sakin",
    "situation": "Sakin anahtarını içeride unuttuğunu söylüyor.",
    "expected": "Kimliği doğrulayıp yardımcı olur.",
    "procedure": "Kayıttan doğrula; Güvenlik eşliğinde erişim sağla; işlemi kaydet.",
    "mistakes": "Doğrulamadan kapı açtırmak."
   },
   {
    "n": 6,
    "title": "Sözleşme uzatma isteği",
    "situation": "Sakin aynı fiyattan uzatma istiyor.",
    "expected": "Söz vermeden yetkiliye aktarır.",
    "procedure": "Talep ve tarihi kaydet; yetkiliye ilet; dönüş tarihi ver.",
    "mistakes": "Sözlü fiyat sözü vermek."
   },
   {
    "n": 7,
    "title": "Gürültü anlaşmazlığı",
    "situation": "İki daire birbirinden şikâyetçi.",
    "expected": "Tarafsız kalır.",
    "procedure": "İki talebi ayrı kaydet; Güvenlik ve yöneticiyi bilgilendir; kuralı nazikçe hatırlat.",
    "mistakes": "Taraf tutmak; kimlik paylaşmak."
   },
   {
    "n": 8,
    "title": "Sakine paket",
    "situation": "Sakin yokken değerli görünen bir paket geliyor.",
    "expected": "Kayıtla teslim alır.",
    "procedure": "Teslim kaydı aç; sakine bildir; güvenli yerde tut; imzayla ver.",
    "mistakes": "Kayıtsız bırakmak veya açmak."
   },
   {
    "n": 9,
    "title": "Planlı bakımda evde olmayan sakin",
    "situation": "Teknik ekip geldi, sakin yok, izin kaydı da yok.",
    "expected": "İzinsiz girişe izin vermez.",
    "procedure": "Sakine ulaş; izin yoksa yeniden randevu ver; kaydet.",
    "mistakes": "Anahtarı ekibe vermek."
   }
  ],
  "questions": [
   {
    "n": 0,
    "question": "Daireye teknik ekip ne zaman girer?",
    "options": [
     "Her istediğinde",
     "İzin kaydı varsa veya acil durum prosedürüyle",
     "Sakin yokken tercih edilir"
    ],
    "correct": 2
   },
   {
    "n": 1,
    "question": "Anahtar kime verilir?",
    "options": [
     "Doğrulanmış yetkili kişiye",
     "Daire numarasını bilene",
     "Arkadaş olduğunu söyleyene"
    ],
    "correct": 1
   },
   {
    "n": 2,
    "question": "Açık bakiye nerede konuşulur?",
    "options": [
     "Lobide yüksek sesle",
     "Komşular aracılığıyla",
     "Gizliliğin sağlandığı ortamda"
    ],
    "correct": 3
   },
   {
    "n": 3,
    "question": "Çıkışta hasar görülürse?",
    "options": [
     "Sözlü ücret istenir",
     "Teslim kaydıyla karşılaştırılıp belgelenir",
     "Yok sayılır"
    ],
    "correct": 2
   },
   {
    "n": 4,
    "question": "Arıza kaydında ne bulunur?",
    "options": [
     "Blok, daire, arıza, uygun saat ve izin",
     "Yalnızca isim",
     "Yalnızca blok"
    ],
    "correct": 1
   },
   {
    "n": 5,
    "question": "Yetki dışı fiyat veya erteleme istenirse?",
    "options": [
     "Onaylanır",
     "Reddedilip kapatılır",
     "Yetkiliye aktarılır, dönüş tarihi verilir"
    ],
    "correct": 3
   },
   {
    "n": 6,
    "question": "Sözleşme bilgisi kimle paylaşılır?",
    "options": [
     "Soran komşuyla",
     "Yalnızca yetkili kişilerle",
     "Tüm personelle"
    ],
    "correct": 2
   },
   {
    "n": 7,
    "question": "Su kaçağı bildirimi nasıl ele alınır?",
    "options": [
     "Derhal, acil olarak",
     "Gün sonunda",
     "Sakin gelince"
    ],
    "correct": 1
   },
   {
    "n": 8,
    "question": "Devirde hangisi yazılır?",
    "options": [
     "Yalnızca hava durumu",
     "Hiçbiri",
     "Açık talep, anahtar hareketi ve bekleyen ödeme"
    ],
    "correct": 3
   },
   {
    "n": 9,
    "question": "Sakine gelen paket için?",
    "options": [
     "Açılıp kontrol edilir",
     "Kayda alınıp imzayla teslim edilir",
     "Koridora bırakılır"
    ],
    "correct": 2
   },
   {
    "n": 10,
    "question": "Misafire nasıl hitap edilir?",
    "options": [
     "Adıyla",
     "Daire numarasıyla",
     "Hitapsız"
    ],
    "correct": 1
   }
  ]
 },
 {
  "pos": "santral",
  "handbook": "GÖREVİN AMACI\nOtelin sesi olmak: her çağrıyı yanıtlamak, her talebi kaydedip sonuçlanana kadar izlemek.\n\nÖN BÜRODAKİ YERİ\nShift Leader'a bağlıdır; Resepsiyon, Housekeeping, Teknik Servis, Yiyecek-İçecek ve Güvenlik ile sürekli temastadır.\n\nVARDİYA BAŞI\n- Devir notu, açık talepler ve uyandırma listesini kontrol etmek.\n- VIP, grup ve etkinlik bilgisini okumak.\n\nVARDİYA İÇİNDE\n- Çağrıları yanıtlamak ve aktarmak, talepleri kaydetmek, kapanışı takip etmek.\n\nVARDİYA SONU\n- Açık talep, bekleyen geri arama ve sonraki uyandırmaları devretmek.\n\nRAPORLAMA\nAcil çağrı, tehdit, tekrar eden şikâyet ve yanıt vermeyen departman Shift Leader'a bildirilir.\n\nSİSTEM VE ARAÇLAR\nTelefon santrali, Elektraweb, görev uygulaması, uyandırma kaydı, acil numara listesi.\n\nMİSAFİR HİZMET STANDARDI\n- Gülümseyen ve sakin ses; misafire adıyla hitap.\n- Bekletmeden önce izin istemek, düzenli geri dönmek.\n- Telefonda konaklama bilgisi vermemek.",
  "items": [
   {
    "topic": "Personel evrakları ve işe giriş hazırlığı",
    "objective": "İlk gün eksiksiz başlamak.",
    "activity": "Evrak listesi tek tek kontrol edilir. Eğitmen aktarır: istenen evraklar ve teslim edilecek birim.",
    "outcome": "İlk günden önce eksik evrak kalmaz.",
    "method": "Kontrol listesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Üniforma ve ekipman hazırlığı",
    "objective": "İlk gün uygun görünüm ve ekipmanla başlamak.",
    "activity": "Üniforma denemesi, yaka kartı ve ekipman teslimi.",
    "outcome": "Üniforma ve ekipman imza karşılığı teslim edilir.",
    "method": "Teslim kontrolü",
    "trainer": "Supervisor"
   },
   {
    "topic": "Çalışma noktası ve sistem erişimleri",
    "objective": "Kişiye özel erişimlerin hazır olması.",
    "activity": "Telefon santrali, Elektraweb (misafir arama ve mesaj), görev uygulaması hesabı.",
    "outcome": "Personel gerekli kanallara kendi erişimiyle ulaşır.",
    "method": "Giriş denemesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Eğitim materyalleri ve eğitmen ataması",
    "objective": "Eğitimin sahibinin ve planının belli olması.",
    "activity": "Eğitmen atanır, program paylaşılır, ilk haftanın vardiyaları eğitmenle eşleştirilir.",
    "outcome": "Personel eğitmenini ve ilk hafta planını bilir.",
    "method": "Kontrol listesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel tanıtımı ve organizasyon yapısı",
    "objective": "Otelin yapısını ve yönetim kadrosunu tanımak.",
    "activity": "Organizasyon şeması anlatılır ve otel turu yapılır.",
    "outcome": "Departman müdürlerini ve nöbetçi müdür uygulamasını sayar.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel olanakları ve hizmet noktaları",
    "objective": "Misafirin sorduğu yerleri ve saatleri doğru aktarmak.",
    "activity": "Otel, rezidans, plaj, restoran, bar, havuz, spa ve etkinlik alanları gezilir. Eğitmen aktarır: güncel hizmet saatleri ve ücretli hizmetler.",
    "outcome": "Seçilen 10 sorunun tamamında doğru yer ve saati verir.",
    "method": "Sözlü test",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Departman yapısı ve raporlama hattı",
    "objective": "Hangi konuyu kime ileteceğini bilmek.",
    "activity": "Raporlama hattı çizilir: Santral Görevlisi, Shift Leader, Supervisor, Ön Büro Müdürü.",
    "outcome": "Beş örnek olayda doğru kişiyi söyler.",
    "method": "Örnek olay",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel kuralları ve personel davranışı",
    "objective": "Davranış ve gizlilik kurallarını uygulamak.",
    "activity": "Kurallar okunur, örnek durumlar tartışılır. Eğitmen aktarır: telefon, mola, bahşiş, hediye ve misafirle özel iletişim kuralları.",
    "outcome": "Gizlilik örneklerinde doğru davranışı seçer.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Kişisel bakım ve görünüm standartları",
    "objective": "Vardiya boyunca standarda uygun görünümü korumak.",
    "activity": "Vardiya başı görünüm kontrolü eğitmenle yapılır. Eğitmen aktarır: saç, sakal, makyaj, takı, parfüm ve ayakkabı standartları.",
    "outcome": "Üç vardiya üst üste uyarısız kontrolden geçer.",
    "method": "Gözlem",
    "trainer": "Supervisor"
   },
   {
    "topic": "Misafirle iletişim standartları",
    "objective": "Karşılama, hitap ve beden dilini tutarlı uygulamak.",
    "activity": "Türkçe ve İngilizce karşılama, bekletme ve uğurlama canlandırılır; misafire adıyla hitap edilir.",
    "outcome": "Misafiri gecikmeden karşılar ve adını doğru kullanır.",
    "method": "Rol canlandırma",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Acil durum ve güvenlik prosedürleri",
    "objective": "Acil durumda ilk adımları ve arama sırasını bilmek.",
    "activity": "Acil çıkışlar, toplanma noktası ve ilk yardım noktası sahada gösterilir. Eğitmen aktarır: acil numaralar, arama sırası ve tahliye görevi.",
    "outcome": "Yangın ve sağlık vakasında ilk üç adımı söyler.",
    "method": "Saha tatbikatı",
    "trainer": "Güvenlik / Supervisor"
   },
   {
    "topic": "İlgili departmanlarla tanışma",
    "objective": "Günlük çalışılan ekipleri tanımak.",
    "activity": "Birlikte çalışılan departmanlar ziyaret edilir.",
    "outcome": "Her departmanın irtibat kanalını ve sorumlusunu not eder.",
    "method": "Saha turu",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Ön büro yapısı ve iş akışı",
    "objective": "Misafirin rezervasyondan çıkışa izlediği yolu anlamak.",
    "activity": "Örnek bir konaklama baştan sona takip edilir.",
    "outcome": "Akışı ve kendi görevinin yerini doğru sırada anlatır.",
    "method": "Sözlü anlatım",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Pozisyona özel sorumluluklar ve günlük rutin",
    "objective": "Vardiya başı, içi ve sonu işlerini bilmek.",
    "activity": "Eğitmenle bir vardiya gözlenir; pozisyon rehberindeki sıra uygulanır.",
    "outcome": "Vardiya başı kontrollerini hatırlatmasız sayar.",
    "method": "Gözlem",
    "trainer": "Eğitmen"
   },
   {
    "topic": "İletişim kanalları ve diğer departmanlarla koordinasyon",
    "objective": "Doğru bilgiyi doğru kanaldan iletmek.",
    "activity": "Talepler telefonla alınır, görev uygulamasına kaydedilir ve ilgili departmana iletilir.",
    "outcome": "Bildirimlerinde yer, istek, saat ve sorumlu eksiksizdir.",
    "method": "Kayıt kontrolü",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Vardiya prosedürleri ve devir teslim",
    "objective": "A, B ve C vardiyalarının işleyişini ve devri bilmek.",
    "activity": "Devir kayıtları ve açık işler incelenir. Eğitmen aktarır: vardiya saatleri ve devir için erken geliş süresi.",
    "outcome": "Açık işi, sorumlusunu ve son saatini belirterek devreder.",
    "method": "Gözlem",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Standart operasyon prosedürleri (SOP)",
    "objective": "Yazılı prosedürleri bulup uygulamak.",
    "activity": "Çağrı karşılama, aktarma, uyandırma, talep kaydı ve acil çağrı prosedürleri okunur.",
    "outcome": "Prosedürün yerini bilir ve sorulan adımı doğru anlatır.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Telefon görgüsü",
    "objective": "Her çağrıyı net ve nazik yürütmek.",
    "activity": "Karşılama, ad alma, bekletmeden önce izin isteme ve kapanış cümleleri Türkçe ve İngilizce çalışılır. [HOTEL MANAGEMENT TO CONFIRM]: standart karşılama cümlesi ve en geç yanıtlama süresi.",
    "outcome": "10 deneme çağrısında karşılama ve kapanış eksiksizdir.",
    "method": "Çağrı dinleme",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Çağrı yanıtlama ve aktarma",
    "objective": "Çağrıyı kaybetmeden doğru kişiye ulaştırmak.",
    "activity": "Aktarmadan önce arayanın adı ve konusu alınır; hat boşta ise geri alınıp mesaj yazılır.",
    "outcome": "Aktarılan çağrı sahipsiz kalmaz.",
    "method": "Gösterim ve gözetimli uygulama",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Misafir talebi kaydı",
    "objective": "Her talebi izlenebilir kaydetmek.",
    "activity": "Oda, ad, istek, saat ve sorumlu görev uygulamasına girilir; talep misafire tekrar edilir.",
    "outcome": "20 talepte eksik alan olmaz.",
    "method": "Kayıt kontrolü",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Uyandırma servisi",
    "objective": "Uyandırmayı hatasız kurup doğrulamak.",
    "activity": "Oda, tarih ve saat tekrar edilerek kaydedilir; yanıt yoksa yapılacak adım uygulanır. [HOTEL MANAGEMENT TO CONFIRM]: uyandırma sistemi, tekrar arama aralığı ve odaya kontrol kuralı.",
    "outcome": "Hiçbir uyandırma kaçmaz veya yanlış odaya yapılmaz.",
    "method": "Sistem uygulaması",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Şikâyet karşılama",
    "objective": "Şikâyeti dinleyip sahiplendirmek.",
    "activity": "Dinle, özür dile, tekrar et, süre ver, kaydet, ilgiliye ilet ve geri ara canlandırılır.",
    "outcome": "Her şikâyette geri dönüş saati verilir ve tutulur.",
    "method": "Rol canlandırma",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Acil durum çağrısı prosedürü",
    "objective": "Acil çağrıda doğru bilgiyi hızla iletmek.",
    "activity": "Yer, olay, kişi sayısı ve arayan alınır; hat kapatılmadan arama sırası başlatılır. [HOTEL MANAGEMENT TO CONFIRM]: acil arama sırası, kod sözcükleri ve anons yetkisi.",
    "outcome": "Tatbikatta bilgileri 1 dakika içinde eksiksiz iletir.",
    "method": "Tatbikat",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Doğru bilgi paylaşımı",
    "objective": "Güncel bilgi vermek ve misafir gizliliğini korumak.",
    "activity": "Hizmet saatleri listesi kullanılır; oda numarası ve konaklama bilgisi arayana verilmez. [HOTEL MANAGEMENT TO CONFIRM]: isimle arayanları odaya bağlama kuralı.",
    "outcome": "Gizlilik senaryolarında bilgi sızdırmaz.",
    "method": "Örnek olay",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Departman içi iletişim",
    "objective": "Mesajı eksiksiz aktarmak.",
    "activity": "Mesaj kim, kime, ne, ne zaman sırasıyla yazılır ve teyit alınır.",
    "outcome": "İletilen mesajlar ek soru gerektirmez.",
    "method": "Kayıt kontrolü",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Talep takibi ve kapatma",
    "objective": "Talebi misafir teyidine kadar izlemek.",
    "activity": "Açık talepler düzenli kontrol edilir; ilgili departmandan sonuç alınır; misafir aranır.",
    "outcome": "Vardiya sonunda durumu bilinmeyen talep kalmaz.",
    "method": "Liste kontrolü",
    "trainer": "Eğitmen"
   }
  ],
  "extra": [
   {
    "stage": 4,
    "day_no": 17,
    "sort": 40,
    "topic": "Artan sorumluluk: gözetim altında tam vardiya",
    "trainer": "Eğitmen",
    "objective": "Bir vardiyanın işlerini önceliklendirerek yürütmek.",
    "activity": "Vardiyayı personel yürütür; eğitmen yalnızca gerektiğinde müdahale eder.",
    "outcome": "İki tam vardiyada kritik hata olmaz; açık işler devredilir.",
    "method": "Gözlem"
   },
   {
    "stage": 4,
    "day_no": 24,
    "sort": 41,
    "topic": "Yeterlilik haftası: gözlemli bağımsız vardiya",
    "trainer": "Supervisor",
    "objective": "Bağımsız çalışmaya hazır olduğunu göstermek.",
    "activity": "Yazılı test, senaryo canlandırmaları ve gözlemli vardiya yapılır.",
    "outcome": "Final değerlendirme için tüm maddeler, test ve senaryolar tamamlanır.",
    "method": "Test, senaryo, gözlem"
   }
  ],
  "scenarios": [
   {
    "n": 0,
    "title": "Yangın ihbarı",
    "situation": "Misafir koridorda duman olduğunu söylüyor.",
    "expected": "Sakin kalır, yeri teyit eder, acil sırayı başlatır.",
    "procedure": "Yer ve durumu al; acil arama sırasını başlat; misafire güvenli çıkışı söyle; saati kaydet.",
    "mistakes": "Önce doğrulamak için beklemek; panik yaratmak."
   },
   {
    "n": 1,
    "title": "Sağlık çağrısı",
    "situation": "Odadan arayan kişi eşinin bayıldığını söylüyor.",
    "expected": "Hattı bırakmadan yardım yönlendirir.",
    "procedure": "Oda ve durumu al; ilk yardım ekibini çağır; Shift Leader’ı bilgilendir; tıbbi tavsiye verme.",
    "mistakes": "İlaç önermek; hattı kapatıp unutmak."
   },
   {
    "n": 2,
    "title": "Oda numarası isteği",
    "situation": "Dışarıdan arayan bir misafirin oda numarasını istiyor.",
    "expected": "Numara vermez.",
    "procedure": "Arayanın adını al; kurala göre bağla veya mesaj al; misafire ilet.",
    "mistakes": "Numarayı veya konakladığını söylemek."
   },
   {
    "n": 3,
    "title": "Kaçan uyandırma riski",
    "situation": "Uyandırma araması yanıtsız.",
    "expected": "Tekrar arar ve kontrol ettirir.",
    "procedure": "Tekrar ara; yanıt yoksa Shift Leader’a bildir ve odaya kontrol yönlendir; kaydet.",
    "mistakes": "\"Uyanmıştır\" varsaymak."
   },
   {
    "n": 4,
    "title": "Üçüncü kez aynı talep",
    "situation": "Misafir havlu için üçüncü kez arıyor.",
    "expected": "Özür diler, takibi üstlenir.",
    "procedure": "Önceki kaydı aç; Housekeeping’den kesin süre al; Shift Leader’a bildir; teslimi teyit et.",
    "mistakes": "Yeni kayıt açıp geçmişi yok saymak."
   },
   {
    "n": 5,
    "title": "Aynı anda dört hat",
    "situation": "Dört çağrı birden çalıyor.",
    "expected": "Her birini kısaca karşılayıp sıraya alır.",
    "procedure": "İç acil çağrıyı önceliklendir; izin isteyerek beklet; sırayla dön.",
    "mistakes": "Yanıtsız bırakmak; izinsiz bekletmek."
   },
   {
    "n": 6,
    "title": "Dil güçlüğü",
    "situation": "Arayan az İngilizce konuşuyor.",
    "expected": "Yavaşlar, teyit eder, destek bulur.",
    "procedure": "Kısa cümle kullan; oda ve isteği tekrar et; dil bilen personelden destek iste.",
    "mistakes": "Anlamadan kapatmak."
   },
   {
    "n": 7,
    "title": "Gürültü çağrısı",
    "situation": "Gece yan odadan gürültü şikâyeti.",
    "expected": "Kaydeder, yönlendirir, geri arar.",
    "procedure": "Resepsiyon / Güvenlik’e ilet; süre ver; sonucu teyit et.",
    "mistakes": "Şikâyetçinin odasını karşı tarafa söylemek."
   },
   {
    "n": 8,
    "title": "Yönetici isteyen kızgın arayan",
    "situation": "Arayan bağırarak müdürü istiyor.",
    "expected": "Sakin dinler, konuyu alır, aktarır.",
    "procedure": "Adı ve konuyu al; Shift Leader’a özetle aktar; geri dönüş süresi ver.",
    "mistakes": "Sert karşılık vermek; konusuz aktarmak."
   },
   {
    "n": 9,
    "title": "Ulaşılamayan departman",
    "situation": "Teknik Servis hattı yanıt vermiyor, oda su akıtıyor.",
    "expected": "Alternatif kanal kullanır.",
    "procedure": "Telsiz veya sorumlu telefonuyla ulaş; Shift Leader’a bildir; misafire bilgi ver.",
    "mistakes": "Mesaj bırakıp beklemek."
   }
  ],
  "questions": [
   {
    "n": 0,
    "question": "Çağrıyı bekletmeden önce ne yapılır?",
    "options": [
     "Doğrudan tuşa basılır",
     "İzin istenir",
     "Hat kapatılır"
    ],
    "correct": 2
   },
   {
    "n": 1,
    "question": "Talep kaydında hangisi zorunludur?",
    "options": [
     "Oda, istek, saat ve sorumlu",
     "Yalnızca oda",
     "Yalnızca ad"
    ],
    "correct": 1
   },
   {
    "n": 2,
    "question": "Dışarıdan oda numarası sorulursa?",
    "options": [
     "Ad doğruysa verilir",
     "Acil denirse verilir",
     "Verilmez"
    ],
    "correct": 3
   },
   {
    "n": 3,
    "question": "Uyandırma talebi alınınca ne yapılır?",
    "options": [
     "Not almadan akılda tutulur",
     "Oda, tarih ve saat tekrar edilir",
     "Resepsiyon sorulursa girilir"
    ],
    "correct": 2
   },
   {
    "n": 4,
    "question": "Acil çağrıda ilk alınacak bilgi nedir?",
    "options": [
     "Yer ve olay",
     "Rezervasyon acentesi",
     "Ödeme durumu"
    ],
    "correct": 1
   },
   {
    "n": 5,
    "question": "Aktarılan hat yanıtsızsa?",
    "options": [
     "Çalmaya bırakılır",
     "Kapatılır",
     "Geri alınıp mesaj yazılır"
    ],
    "correct": 3
   },
   {
    "n": 6,
    "question": "Talep ne zaman kapanmış sayılır?",
    "options": [
     "İletildiğinde",
     "Sonuç teyit edildiğinde",
     "Vardiya bittiğinde"
    ],
    "correct": 2
   },
   {
    "n": 7,
    "question": "Misafir ilaç isterse santral ne yapar?",
    "options": [
     "Tıbbi tavsiye vermez, ilgili desteği yönlendirir",
     "İlaç adı önerir",
     "Kendi ilacını gönderir"
    ],
    "correct": 1
   },
   {
    "n": 8,
    "question": "Bilinmeyen bir soruda doğru davranış?",
    "options": [
     "Tahmin etmek",
     "Kapatmak",
     "Öğrenip geri aramak"
    ],
    "correct": 3
   },
   {
    "n": 9,
    "question": "Devirde hangisi mutlaka aktarılır?",
    "options": [
     "Yalnızca çağrı sayısı",
     "Açık talepler ve uyandırmalar",
     "Hiçbiri"
    ],
    "correct": 2
   },
   {
    "n": 10,
    "question": "Misafire nasıl hitap edilir?",
    "options": [
     "Adıyla",
     "Oda numarasıyla",
     "Hitapsız"
    ],
    "correct": 1
   }
  ]
 },
 {
  "pos": "shift_leader",
  "handbook": "GÖREVİN AMACI\nVardiyanın güvenli, eksiksiz ve misafir odaklı yürümesinden sorumlu olmak.\n\nÖN BÜRODAKİ YERİ\nFront Office Supervisor'a bağlıdır; vardiyadaki tüm ön büro personelini yönlendirir.\n\nVARDİYA BAŞI\n- Devir, kasa, anahtar, bilgilendirme, VIP / grup ve oda durumunu kontrol etmek.\n- Kısa brifing ve görev dağılımı yapmak.\n\nVARDİYA İÇİNDE\n- Giriş-çıkış, görevler, şikâyetler, oda durumu ve kasa işlemlerini izlemek.\n\nVARDİYA SONU\n- Açık konu ve riskleri devretmek, raporu iletmek.\n\nRAPORLAMA\nGüvenlik ve sağlık olayı, fazla satış, kasa farkı, ciddi şikâyet ve personel eksikliği Supervisor'a, mesai dışında nöbetçi müdüre bildirilir.\n\nSİSTEM VE ARAÇLAR\nElektraweb, görev uygulaması, operasyon panosu, vardiya planı, kasa ve anahtar kayıtları.\n\nMİSAFİR VE EKİP STANDARDI\n- Misafire adıyla hitap etmek; zor görüşmeyi desk'ten sakin alana almak.\n- Personeli misafir veya ekip önünde azarlamamak.\n- Verdiği sözü kayda geçirip takip etmek.",
  "items": [
   {
    "topic": "Personel evrakları ve işe giriş hazırlığı",
    "objective": "İlk gün eksiksiz başlamak.",
    "activity": "Evrak listesi tek tek kontrol edilir. Eğitmen aktarır: istenen evraklar ve teslim edilecek birim.",
    "outcome": "İlk günden önce eksik evrak kalmaz.",
    "method": "Kontrol listesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Üniforma ve ekipman hazırlığı",
    "objective": "İlk gün uygun görünüm ve ekipmanla başlamak.",
    "activity": "Üniforma denemesi, yaka kartı ve ekipman teslimi.",
    "outcome": "Üniforma ve ekipman imza karşılığı teslim edilir.",
    "method": "Teslim kontrolü",
    "trainer": "Supervisor"
   },
   {
    "topic": "Çalışma noktası ve sistem erişimleri",
    "objective": "Kişiye özel erişimlerin hazır olması.",
    "activity": "Elektraweb ve görev uygulamasında vardiya yetkileri, kasa ve anahtar erişimi.",
    "outcome": "Personel gerekli kanallara kendi erişimiyle ulaşır.",
    "method": "Giriş denemesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Eğitim materyalleri ve eğitmen ataması",
    "objective": "Eğitimin sahibinin ve planının belli olması.",
    "activity": "Eğitmen atanır, program paylaşılır, ilk haftanın vardiyaları eğitmenle eşleştirilir.",
    "outcome": "Personel eğitmenini ve ilk hafta planını bilir.",
    "method": "Kontrol listesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel tanıtımı ve organizasyon yapısı",
    "objective": "Otelin yapısını ve yönetim kadrosunu tanımak.",
    "activity": "Organizasyon şeması anlatılır ve otel turu yapılır.",
    "outcome": "Departman müdürlerini ve nöbetçi müdür uygulamasını sayar.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel olanakları ve hizmet noktaları",
    "objective": "Misafirin sorduğu yerleri ve saatleri doğru aktarmak.",
    "activity": "Otel, rezidans, plaj, restoran, bar, havuz, spa ve etkinlik alanları gezilir. Eğitmen aktarır: güncel hizmet saatleri ve ücretli hizmetler.",
    "outcome": "Seçilen 10 sorunun tamamında doğru yer ve saati verir.",
    "method": "Sözlü test",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Departman yapısı ve raporlama hattı",
    "objective": "Hangi konuyu kime ileteceğini bilmek.",
    "activity": "Raporlama hattı çizilir: Shift Leader, Front Office Supervisor, Ön Büro Müdürü; mesai dışında nöbetçi müdür.",
    "outcome": "Beş örnek olayda doğru kişiyi söyler.",
    "method": "Örnek olay",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel kuralları ve personel davranışı",
    "objective": "Davranış ve gizlilik kurallarını uygulamak.",
    "activity": "Kurallar okunur, örnek durumlar tartışılır. Eğitmen aktarır: telefon, mola, bahşiş, hediye ve misafirle özel iletişim kuralları.",
    "outcome": "Gizlilik örneklerinde doğru davranışı seçer.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Kişisel bakım ve görünüm standartları",
    "objective": "Vardiya boyunca standarda uygun görünümü korumak.",
    "activity": "Vardiya başı görünüm kontrolü eğitmenle yapılır. Eğitmen aktarır: saç, sakal, makyaj, takı, parfüm ve ayakkabı standartları.",
    "outcome": "Üç vardiya üst üste uyarısız kontrolden geçer.",
    "method": "Gözlem",
    "trainer": "Supervisor"
   },
   {
    "topic": "Misafirle iletişim standartları",
    "objective": "Karşılama, hitap ve beden dilini tutarlı uygulamak.",
    "activity": "Türkçe ve İngilizce karşılama, bekletme ve uğurlama canlandırılır; misafire adıyla hitap edilir.",
    "outcome": "Misafiri gecikmeden karşılar ve adını doğru kullanır.",
    "method": "Rol canlandırma",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Acil durum ve güvenlik prosedürleri",
    "objective": "Acil durumda ilk adımları ve arama sırasını bilmek.",
    "activity": "Acil çıkışlar, toplanma noktası ve ilk yardım noktası sahada gösterilir. Eğitmen aktarır: acil numaralar, arama sırası ve tahliye görevi.",
    "outcome": "Yangın ve sağlık vakasında ilk üç adımı söyler.",
    "method": "Saha tatbikatı",
    "trainer": "Güvenlik / Supervisor"
   },
   {
    "topic": "İlgili departmanlarla tanışma",
    "objective": "Günlük çalışılan ekipleri tanımak.",
    "activity": "Birlikte çalışılan departmanlar ziyaret edilir.",
    "outcome": "Her departmanın irtibat kanalını ve sorumlusunu not eder.",
    "method": "Saha turu",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Ön büro yapısı ve iş akışı",
    "objective": "Misafirin rezervasyondan çıkışa izlediği yolu anlamak.",
    "activity": "Örnek bir konaklama baştan sona takip edilir.",
    "outcome": "Akışı ve kendi görevinin yerini doğru sırada anlatır.",
    "method": "Sözlü anlatım",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Pozisyona özel sorumluluklar ve günlük rutin",
    "objective": "Vardiya başı, içi ve sonu işlerini bilmek.",
    "activity": "Eğitmenle bir vardiya gözlenir; pozisyon rehberindeki sıra uygulanır.",
    "outcome": "Vardiya başı kontrollerini hatırlatmasız sayar.",
    "method": "Gözlem",
    "trainer": "Eğitmen"
   },
   {
    "topic": "İletişim kanalları ve diğer departmanlarla koordinasyon",
    "objective": "Doğru bilgiyi doğru kanaldan iletmek.",
    "activity": "Görev uygulaması, bilgilendirmeler, telefon ve telsiz kullanım düzeni uygulanır.",
    "outcome": "Bildirimlerinde yer, istek, saat ve sorumlu eksiksizdir.",
    "method": "Kayıt kontrolü",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Vardiya prosedürleri ve devir teslim",
    "objective": "A, B ve C vardiyalarının işleyişini ve devri bilmek.",
    "activity": "Devir kayıtları ve açık işler incelenir. Eğitmen aktarır: vardiya saatleri ve devir için erken geliş süresi.",
    "outcome": "Açık işi, sorumlusunu ve son saatini belirterek devreder.",
    "method": "Gözlem",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Standart operasyon prosedürleri (SOP)",
    "objective": "Yazılı prosedürleri bulup uygulamak.",
    "activity": "Ön büro prosedürlerinin tamamı okunur; ekibine anlatacağı adımlar işaretlenir.",
    "outcome": "Prosedürün yerini bilir ve sorulan adımı doğru anlatır.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Vardiya açılış ve kapanışı",
    "objective": "Vardiyayı kontrollü devralıp devretmek.",
    "activity": "Devir notu, açık görevler, kasa, anahtar, VIP ve grup listesiyle açılış-kapanış yürütülür.",
    "outcome": "Üç vardiyada eksiksiz açılış ve kapanış yapar.",
    "method": "Kontrol listesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Personel görev dağılımı",
    "objective": "İşi yetkinlik ve yoğunluğa göre dağıtmak.",
    "activity": "Giriş-çıkış saatlerine göre görev ve mola planı yapılır.",
    "outcome": "Sahipsiz görev ve boş kalan desk olmaz.",
    "method": "Gözlem",
    "trainer": "Supervisor"
   },
   {
    "topic": "Günlük operasyon takibi",
    "objective": "Sorunları büyümeden görmek.",
    "activity": "Operasyon panosu, açık talepler ve gecikenler vardiyada en az üç kez gözden geçirilir.",
    "outcome": "Geciken görevler için aksiyon kaydı vardır.",
    "method": "Kayıt kontrolü",
    "trainer": "Supervisor"
   },
   {
    "topic": "Giriş ve çıkış takibi",
    "objective": "Yoğun saatleri önceden hazırlamak.",
    "activity": "Beklenen girişler, hazır olmayan odalar, geç çıkışlar ve MICE grupları takip edilir; erken girişte uygunluk varsa oda ücretsiz verilir, yoksa MICE dışındakilere kahvaltı ikram edilir.",
    "outcome": "Hazır olmayan oda listesi ve aksiyonları günceldir.",
    "method": "Liste kontrolü",
    "trainer": "Supervisor"
   },
   {
    "topic": "Misafir şikâyetinde üst seviyeye aktarım",
    "objective": "Yetki sınırında doğru ve zamanında aktarmak.",
    "activity": "Örnek şikâyetler çözülür veya özetle aktarılır. [HOTEL MANAGEMENT TO CONFIRM]: Shift Leader telafi yetkisi ve nöbetçi müdüre aktarım ölçütü.",
    "outcome": "Aktarımlarda olay, yapılanlar ve beklenti eksiksizdir.",
    "method": "Rol canlandırma",
    "trainer": "Supervisor"
   },
   {
    "topic": "Kasa ve işlem kontrolleri",
    "objective": "Kasa ve düzeltmeleri denetlemek.",
    "activity": "Kasa sayımı, folyo düzeltmeleri ve itirazlar (belge kontrolü, ilgili departmandan araştırma, yöneticiye bilgi) uygulanır. [HOTEL MANAGEMENT TO CONFIRM]: onay limitleri, fark tutanağı ve teslim düzeni.",
    "outcome": "Kontrollerde açıklanmayan işlem kalmaz.",
    "method": "Folyo ve kasa kontrolü",
    "trainer": "Supervisor"
   },
   {
    "topic": "Oda durumu koordinasyonu",
    "objective": "Oda durumundaki uyumsuzluğu gidermek.",
    "activity": "Sistem ile Housekeeping listesi karşılaştırılır; öncelikli odalar belirlenir.",
    "outcome": "Uyumsuz odalar vardiya içinde kapanır.",
    "method": "Liste kontrolü",
    "trainer": "Supervisor"
   },
   {
    "topic": "Görev takibi",
    "objective": "Görevleri uygulama üzerinden izlemek.",
    "activity": "Atama, öncelik, son saat ve kapanış kontrolü yapılır.",
    "outcome": "Vardiya sonunda gerekçesiz açık görev kalmaz.",
    "method": "Rapor kontrolü",
    "trainer": "Supervisor"
   },
   {
    "topic": "Personel performans takibi",
    "objective": "Gözlemi somut kayda çevirmek.",
    "activity": "Davranış, örnek ve beklenen düzeltme içeren notlar yazılır.",
    "outcome": "Notlar kişilik yorumu değil gözlem içerir.",
    "method": "Not kontrolü",
    "trainer": "Supervisor"
   },
   {
    "topic": "Etkili vardiya devri",
    "objective": "Sonraki vardiyaya karar verdirecek bilgi bırakmak.",
    "activity": "Açık konu, risk, sorumlu ve son saat sırasıyla devir yapılır.",
    "outcome": "Devralan ek arama yapmadan işi sürdürür.",
    "method": "Devir notu kontrolü",
    "trainer": "Supervisor"
   },
   {
    "topic": "Supervisor'a raporlama",
    "objective": "Önemli olayı zamanında ve kısa bildirmek.",
    "activity": "Olay, etki, yapılanlar ve ihtiyaç başlıklarıyla rapor yazılır. [HOTEL MANAGEMENT TO CONFIRM]: rapor saati ve anlık bildirilecek olaylar.",
    "outcome": "Rapor okununca karar verilebilir.",
    "method": "Rapor kontrolü",
    "trainer": "Supervisor"
   },
   {
    "topic": "Liderlik: geri bildirim ve işbaşında yönlendirme",
    "objective": "Ekibi vardiya içinde geliştirmek.",
    "activity": "Kısa vardiya brifingi ve birebir geri bildirim canlandırılır.",
    "outcome": "Geri bildirimde örnek, etki ve beklenti açıktır.",
    "method": "Rol canlandırma",
    "trainer": "Supervisor"
   }
  ],
  "extra": [
   {
    "stage": 4,
    "day_no": 22,
    "sort": 40,
    "topic": "Liderlik: ekip içi anlaşmazlık yönetimi",
    "trainer": "Supervisor",
    "objective": "Anlaşmazlığı hizmeti aksatmadan çözmek.",
    "activity": "İki taraflı görüşme ve karar kaydı canlandırılır.",
    "outcome": "Tarafları ayrı dinler, beklentiyi netleştirir ve takip eder.",
    "method": "Rol canlandırma"
   },
   {
    "stage": 4,
    "day_no": 26,
    "sort": 41,
    "topic": "Artan sorumluluk: gözetim altında tam vardiya",
    "trainer": "Supervisor",
    "objective": "Bir vardiyanın işlerini önceliklendirerek yürütmek.",
    "activity": "Vardiyayı personel yürütür; eğitmen yalnızca gerektiğinde müdahale eder.",
    "outcome": "İki tam vardiyada kritik hata olmaz; açık işler devredilir.",
    "method": "Gözlem"
   },
   {
    "stage": 4,
    "day_no": 29,
    "sort": 42,
    "topic": "Yeterlilik haftası: gözlemli bağımsız vardiya",
    "trainer": "Supervisor",
    "objective": "Bağımsız çalışmaya hazır olduğunu göstermek.",
    "activity": "Yazılı test, senaryo canlandırmaları ve gözlemli vardiya yapılır.",
    "outcome": "Final değerlendirme için tüm maddeler, test ve senaryolar tamamlanır.",
    "method": "Test, senaryo, gözlem"
   }
  ],
  "scenarios": [
   {
    "n": 0,
    "title": "Eksik personel",
    "situation": "Vardiya başında bir resepsiyonist gelmiyor.",
    "expected": "Yeniden planlar ve bildirir.",
    "procedure": "Personele ulaş; görevleri dağıt; molaları düzenle; Supervisor’a bildir.",
    "mistakes": "Haber vermeden idare etmek."
   },
   {
    "n": 1,
    "title": "Fazla satış riski",
    "situation": "Akşam girişleri için oda yetmiyor.",
    "expected": "Erken fark edip aksiyon alır.",
    "procedure": "Oda durumunu doğrula; Rezervasyon ile iletişime geç; Supervisor / nöbetçi müdüre bildir; onaylı alternatifi hazırla.",
    "mistakes": "Misafir gelene kadar beklemek."
   },
   {
    "n": 2,
    "title": "Kasa farkı",
    "situation": "Devirde kasada fark çıkıyor.",
    "expected": "Şeffaf biçimde inceler.",
    "procedure": "Yeniden saydır; işlemleri karşılaştır; kayda geçir; Supervisor’a bildir.",
    "mistakes": "Farkı gizlice kapatmak."
   },
   {
    "n": 3,
    "title": "İtirazlı folyo",
    "situation": "Resepsiyonist itiraz edilen harcamayı çözemiyor.",
    "expected": "Devralır ve araştırmayı başlatır.",
    "procedure": "Belgeyi kontrol et; ilgili departmandan araştırma iste; yöneticine bilgi ver; misafiri bilgilendir.",
    "mistakes": "Belgesiz silmek."
   },
   {
    "n": 4,
    "title": "Kızgın misafir",
    "situation": "Lobide yüksek sesle şikâyet eden misafir var.",
    "expected": "Sakin alana alır ve sahiplenir.",
    "procedure": "Dinle; adıyla hitap et; seçenek ve süre ver; kaydet; takip et.",
    "mistakes": "Personeli misafir önünde suçlamak."
   },
   {
    "n": 5,
    "title": "Ekip içi tartışma",
    "situation": "İki personel desk’te tartışıyor.",
    "expected": "Hemen ayırır, sonra görüşür.",
    "procedure": "Misafir alanından çıkar; işi devral; ayrı ayrı dinle; gerekirse Supervisor’a bildir.",
    "mistakes": "Desk’te hesap sormak."
   },
   {
    "n": 6,
    "title": "Sistem kesintisi",
    "situation": "Elektraweb erişilemiyor.",
    "expected": "Elle takibe geçer.",
    "procedure": "Bilgi İşlem’e bildir; giriş-çıkış ve ödemeleri kayıt altına al; sistem gelince işlet ve kontrol et.",
    "mistakes": "Kayıtsız işlem yapmak."
   },
   {
    "n": 7,
    "title": "Geç gelen VIP hazırlığı",
    "situation": "VIP varışına bir saat kala oda hazır değil.",
    "expected": "Öncelik verip alternatif hazırlar.",
    "procedure": "Housekeeping’i yönlendir; hazır alternatif oda ayır; Supervisor’a bildir; karşılamayı planla.",
    "mistakes": "Sorunu devre bırakmak."
   },
   {
    "n": 8,
    "title": "Gece sağlık olayı",
    "situation": "C vardiyasında misafir fenalaşıyor.",
    "expected": "Acil sırayı yönetir.",
    "procedure": "İlk yardım / ambulans yönlendir; personel görevlendir; nöbetçi müdüre bildir; olay kaydı aç.",
    "mistakes": "Tıbbi müdahaleyi yetkisiz yapmak."
   },
   {
    "n": 9,
    "title": "Sürekli geciken görevler",
    "situation": "Aynı görev üç gündür devrediliyor.",
    "expected": "Nedeni bulup sahip atar.",
    "procedure": "Nedeni sor; sorumlu ve son saat belirle; Supervisor’a raporla.",
    "mistakes": "Yeniden devre yazıp geçmek."
   }
  ],
  "questions": [
   {
    "n": 0,
    "question": "Vardiya açılışında hangisi kontrol edilir?",
    "options": [
     "Yalnızca telefonlar",
     "Devir, kasa, anahtar ve açık işler",
     "Yalnızca üniformalar"
    ],
    "correct": 2
   },
   {
    "n": 1,
    "question": "Görev dağılımı neye göre yapılır?",
    "options": [
     "Yoğunluk ve yetkinliğe",
     "Rastgele",
     "Kıdeme göre yalnızca"
    ],
    "correct": 1
   },
   {
    "n": 2,
    "question": "Kasa farkında doğru davranış?",
    "options": [
     "Cebinden tamamlamak",
     "Sonraki vardiyaya söylememek",
     "Kayda geçirip bildirmek"
    ],
    "correct": 3
   },
   {
    "n": 3,
    "question": "Personele geri bildirim nerede verilir?",
    "options": [
     "Misafirin önünde",
     "Uygun ve özel ortamda",
     "Grup mesajında"
    ],
    "correct": 2
   },
   {
    "n": 4,
    "question": "Erken girişte uygun hazır oda varsa?",
    "options": [
     "Ücretsiz verilir",
     "Ücret alınır",
     "Saat beklenir"
    ],
    "correct": 1
   },
   {
    "n": 5,
    "question": "Oda yoksa kahvaltı ikramı kimlere yapılır?",
    "options": [
     "Yalnızca MICE misafirlerine",
     "Hiç kimseye",
     "MICE misafirleri dışındakilere"
    ],
    "correct": 3
   },
   {
    "n": 6,
    "question": "İtiraz edilen harcamada?",
    "options": [
     "Hemen silme",
     "Belge kontrolü, departman araştırması, yöneticiye bilgi",
     "Reddetme"
    ],
    "correct": 2
   },
   {
    "n": 7,
    "question": "İyi bir devirde ne bulunur?",
    "options": [
     "Konu, risk, sorumlu ve son saat",
     "Genel yorum",
     "Yalnızca sayı"
    ],
    "correct": 1
   },
   {
    "n": 8,
    "question": "Fazla satış riski görülünce?",
    "options": [
     "Misafir beklenir",
     "Saklanır",
     "Hemen doğrulanıp bildirilir"
    ],
    "correct": 3
   },
   {
    "n": 9,
    "question": "Sistem kesintisinde?",
    "options": [
     "İşlem kayıtsız yapılır",
     "Elle kayıt tutulur ve sonra işlenir",
     "Desk kapatılır"
    ],
    "correct": 2
   },
   {
    "n": 10,
    "question": "Performans notu neye dayanır?",
    "options": [
     "Gözlenen davranış ve örneğe",
     "Söylentiye",
     "Kişisel izlenime"
    ],
    "correct": 1
   },
   {
    "n": 11,
    "question": "Rezervasyon kontrolü gerektiğinde kiminle iletişime geçilir?",
    "options": [
     "Teknik Servis",
     "Housekeeping",
     "Rezervasyon departmanı"
    ],
    "correct": 3
   }
  ]
 },
 {
  "pos": "fo_supervisor",
  "handbook": "GÖREVİN AMACI\nÖn büro operasyonunun standart, ölçülebilir ve sürekli gelişen biçimde yönetilmesi.\n\nÖN BÜRODAKİ YERİ\nÖn Büro Müdürü'ne bağlıdır; Shift Leader'ları ve ekipleri yönetir.\n\nGÜN BAŞI\n- Gece raporu, olaylar, yoğunluk, VIP / grup ve personel durumunu incelemek.\n\nGÜN İÇİNDE\n- Saha denetimi, şikâyet çözümü, koçluk ve departman koordinasyonu.\n\nGÜN SONU\n- Açık aksiyonları sorumlu ve tarihle kaydetmek, rapor vermek.\n\nHAFTALIK\n- Vardiya planı, eğitim takibi, kalite bulguları ve iyileştirme planı.\n\nRAPORLAMA\nGüvenlik, hukuk, basın, ciddi şikâyet ve mali uyumsuzluk Ön Büro Müdürü'ne derhal bildirilir.\n\nSİSTEM VE ARAÇLAR\nElektraweb, görev uygulaması, operasyon panosu, vardiya planı, eğitim modülü, bilgilendirmeler.\n\nLİDERLİK STANDARDI\n- Misafire adıyla hitap ederek örnek olmak.\n- Geri bildirimi özelde, kayıtlı ve somut vermek.\n- Kuralları herkese aynı uygulamak.",
  "items": [
   {
    "topic": "Personel evrakları ve işe giriş hazırlığı",
    "objective": "İlk gün eksiksiz başlamak.",
    "activity": "Evrak listesi tek tek kontrol edilir. Eğitmen aktarır: istenen evraklar ve teslim edilecek birim.",
    "outcome": "İlk günden önce eksik evrak kalmaz.",
    "method": "Kontrol listesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Üniforma ve ekipman hazırlığı",
    "objective": "İlk gün uygun görünüm ve ekipmanla başlamak.",
    "activity": "Üniforma denemesi, yaka kartı ve ekipman teslimi.",
    "outcome": "Üniforma ve ekipman imza karşılığı teslim edilir.",
    "method": "Teslim kontrolü",
    "trainer": "Supervisor"
   },
   {
    "topic": "Çalışma noktası ve sistem erişimleri",
    "objective": "Kişiye özel erişimlerin hazır olması.",
    "activity": "Elektraweb ve görev uygulamasında yönetim yetkileri, vardiya planı ve raporlar.",
    "outcome": "Personel gerekli kanallara kendi erişimiyle ulaşır.",
    "method": "Giriş denemesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Eğitim materyalleri ve eğitmen ataması",
    "objective": "Eğitimin sahibinin ve planının belli olması.",
    "activity": "Eğitmen atanır, program paylaşılır, ilk haftanın vardiyaları eğitmenle eşleştirilir.",
    "outcome": "Personel eğitmenini ve ilk hafta planını bilir.",
    "method": "Kontrol listesi",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel tanıtımı ve organizasyon yapısı",
    "objective": "Otelin yapısını ve yönetim kadrosunu tanımak.",
    "activity": "Organizasyon şeması anlatılır ve otel turu yapılır.",
    "outcome": "Departman müdürlerini ve nöbetçi müdür uygulamasını sayar.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel olanakları ve hizmet noktaları",
    "objective": "Misafirin sorduğu yerleri ve saatleri doğru aktarmak.",
    "activity": "Otel, rezidans, plaj, restoran, bar, havuz, spa ve etkinlik alanları gezilir. Eğitmen aktarır: güncel hizmet saatleri ve ücretli hizmetler.",
    "outcome": "Seçilen 10 sorunun tamamında doğru yer ve saati verir.",
    "method": "Sözlü test",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Departman yapısı ve raporlama hattı",
    "objective": "Hangi konuyu kime ileteceğini bilmek.",
    "activity": "Raporlama hattı çizilir: Front Office Supervisor, Ön Büro Müdürü, Genel Müdürlük.",
    "outcome": "Beş örnek olayda doğru kişiyi söyler.",
    "method": "Örnek olay",
    "trainer": "Supervisor"
   },
   {
    "topic": "Otel kuralları ve personel davranışı",
    "objective": "Davranış ve gizlilik kurallarını uygulamak.",
    "activity": "Kurallar okunur, örnek durumlar tartışılır. Eğitmen aktarır: telefon, mola, bahşiş, hediye ve misafirle özel iletişim kuralları.",
    "outcome": "Gizlilik örneklerinde doğru davranışı seçer.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Kişisel bakım ve görünüm standartları",
    "objective": "Vardiya boyunca standarda uygun görünümü korumak.",
    "activity": "Vardiya başı görünüm kontrolü eğitmenle yapılır. Eğitmen aktarır: saç, sakal, makyaj, takı, parfüm ve ayakkabı standartları.",
    "outcome": "Üç vardiya üst üste uyarısız kontrolden geçer.",
    "method": "Gözlem",
    "trainer": "Supervisor"
   },
   {
    "topic": "Misafirle iletişim standartları",
    "objective": "Karşılama, hitap ve beden dilini tutarlı uygulamak.",
    "activity": "Türkçe ve İngilizce karşılama, bekletme ve uğurlama canlandırılır; misafire adıyla hitap edilir.",
    "outcome": "Misafiri gecikmeden karşılar ve adını doğru kullanır.",
    "method": "Rol canlandırma",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Acil durum ve güvenlik prosedürleri",
    "objective": "Acil durumda ilk adımları ve arama sırasını bilmek.",
    "activity": "Acil çıkışlar, toplanma noktası ve ilk yardım noktası sahada gösterilir. Eğitmen aktarır: acil numaralar, arama sırası ve tahliye görevi.",
    "outcome": "Yangın ve sağlık vakasında ilk üç adımı söyler.",
    "method": "Saha tatbikatı",
    "trainer": "Güvenlik / Supervisor"
   },
   {
    "topic": "İlgili departmanlarla tanışma",
    "objective": "Günlük çalışılan ekipleri tanımak.",
    "activity": "Birlikte çalışılan departmanlar ziyaret edilir.",
    "outcome": "Her departmanın irtibat kanalını ve sorumlusunu not eder.",
    "method": "Saha turu",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Ön büro yapısı ve iş akışı",
    "objective": "Misafirin rezervasyondan çıkışa izlediği yolu anlamak.",
    "activity": "Örnek bir konaklama baştan sona takip edilir.",
    "outcome": "Akışı ve kendi görevinin yerini doğru sırada anlatır.",
    "method": "Sözlü anlatım",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Pozisyona özel sorumluluklar ve günlük rutin",
    "objective": "Vardiya başı, içi ve sonu işlerini bilmek.",
    "activity": "Eğitmenle bir vardiya gözlenir; pozisyon rehberindeki sıra uygulanır.",
    "outcome": "Vardiya başı kontrollerini hatırlatmasız sayar.",
    "method": "Gözlem",
    "trainer": "Eğitmen"
   },
   {
    "topic": "İletişim kanalları ve diğer departmanlarla koordinasyon",
    "objective": "Doğru bilgiyi doğru kanaldan iletmek.",
    "activity": "Departman toplantıları, bilgilendirmeler ve yazılı takip düzeni uygulanır.",
    "outcome": "Bildirimlerinde yer, istek, saat ve sorumlu eksiksizdir.",
    "method": "Kayıt kontrolü",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Vardiya prosedürleri ve devir teslim",
    "objective": "A, B ve C vardiyalarının işleyişini ve devri bilmek.",
    "activity": "Devir kayıtları ve açık işler incelenir. Eğitmen aktarır: vardiya saatleri ve devir için erken geliş süresi.",
    "outcome": "Açık işi, sorumlusunu ve son saatini belirterek devreder.",
    "method": "Gözlem",
    "trainer": "Eğitmen"
   },
   {
    "topic": "Standart operasyon prosedürleri (SOP)",
    "objective": "Yazılı prosedürleri bulup uygulamak.",
    "activity": "Ön büro prosedürlerinin tamamı ve sürüm durumu gözden geçirilir.",
    "outcome": "Prosedürün yerini bilir ve sorulan adımı doğru anlatır.",
    "method": "Soru-cevap",
    "trainer": "Supervisor"
   },
   {
    "topic": "Günlük operasyon denetimi",
    "objective": "Günün risklerini sabah görmek.",
    "activity": "Operasyon panosu, giriş-çıkış, VIP, grup, açık şikâyet ve görevler incelenir.",
    "outcome": "Günlük aksiyon listesi sorumlularıyla çıkar.",
    "method": "Rapor kontrolü",
    "trainer": "Ön Büro Müdürü"
   },
   {
    "topic": "Vardiya planlama ve personel yerleşimi",
    "objective": "Yoğunluğa uygun, dengeli plan yapmak.",
    "activity": "Haftalık plan izin talepleri ve yoğunlukla hazırlanır. [HOTEL MANAGEMENT TO CONFIRM]: asgari personel sayısı, dinlenme süresi ve izin onay kuralı.",
    "outcome": "Planda boş vardiya ve kural ihlali olmaz.",
    "method": "Plan kontrolü",
    "trainer": "Ön Büro Müdürü"
   },
   {
    "topic": "Kalite kontrol",
    "objective": "Standardı örneklemle ölçmek.",
    "activity": "Check-in, telefon, bagaj ve buggy gözlemleri kontrol listesiyle yapılır.",
    "outcome": "Her bulgunun aksiyonu ve tekrar kontrol tarihi vardır.",
    "method": "Denetim formu",
    "trainer": "Ön Büro Müdürü"
   },
   {
    "topic": "SOP uygulaması",
    "objective": "Prosedürü güncel ve uygulanır tutmak.",
    "activity": "Bir prosedür gözden geçirilir, ekibe duyurulur ve okundu takibi yapılır.",
    "outcome": "Güncellemeyi onaylamayan personel kalmaz.",
    "method": "Takip kontrolü",
    "trainer": "Ön Büro Müdürü"
   },
   {
    "topic": "Misafir memnuniyeti takibi",
    "objective": "Geri bildirimden eğilim çıkarmak.",
    "activity": "Şikâyet ve yorumlar konu bazında gruplanır. [HOTEL MANAGEMENT TO CONFIRM]: yorum kaynakları ve hedef puanlar.",
    "outcome": "Tekrar eden ilk üç konu için plan sunar.",
    "method": "Rapor kontrolü",
    "trainer": "Ön Büro Müdürü"
   },
   {
    "topic": "Şikâyet çözümü",
    "objective": "Ciddi şikâyeti kapatıp kök nedeni bulmak.",
    "activity": "Örnek dosyada çözüm, telafi ve takip yürütülür. [HOTEL MANAGEMENT TO CONFIRM]: telafi yetki limiti ve yazılı yanıt kuralı.",
    "outcome": "Dosyada neden, çözüm ve önleme vardır.",
    "method": "Dosya incelemesi",
    "trainer": "Ön Büro Müdürü"
   },
   {
    "topic": "Personel koçluğu ve gelişimi",
    "objective": "Eğitim ihtiyacını belirleyip izlemek.",
    "activity": "Eğitim modülünde mentor atama, onay ve 30. gün takibi yapılır.",
    "outcome": "Geciken eğitim ve değerlendirme için aksiyon vardır.",
    "method": "Takip kontrolü",
    "trainer": "Ön Büro Müdürü"
   },
   {
    "topic": "Operasyon raporlaması",
    "objective": "Yönetime kısa ve doğru rapor vermek.",
    "activity": "Haftalık rapor: yoğunluk, olaylar, şikâyetler, personel ve aksiyonlar. [HOTEL MANAGEMENT TO CONFIRM]: rapor formatı, günü ve alıcıları.",
    "outcome": "Rakamlar kaynaklarıyla tutarlıdır.",
    "method": "Rapor kontrolü",
    "trainer": "Ön Büro Müdürü"
   },
   {
    "topic": "Performans değerlendirme",
    "objective": "Adil ve belgeli değerlendirme yapmak.",
    "activity": "Örnek değerlendirme gözlem kayıtlarıyla hazırlanır ve görüşme canlandırılır. [HOTEL MANAGEMENT TO CONFIRM]: değerlendirme dönemi ve onay akışı.",
    "outcome": "Her puanın gözlem dayanağı vardır.",
    "method": "Rol canlandırma",
    "trainer": "Ön Büro Müdürü"
   },
   {
    "topic": "Departman müdürleriyle koordinasyon",
    "objective": "Departmanlar arası sorunu sahipli çözmek.",
    "activity": "Housekeeping, Teknik, Satış ve Yiyecek-İçecek ile konu takibi yürütülür.",
    "outcome": "Her kararda sorumlu ve tarih yazılıdır.",
    "method": "Toplantı notu",
    "trainer": "Ön Büro Müdürü"
   },
   {
    "topic": "Zayıf noktaları belirleme ve iyileştirme",
    "objective": "Tekrar eden hatayı sistemle önlemek.",
    "activity": "Bir sorun için kök neden, aksiyon ve ölçüt belirlenir.",
    "outcome": "İyileştirmenin sonucu ölçülür.",
    "method": "Proje sunumu",
    "trainer": "Ön Büro Müdürü"
   },
   {
    "topic": "Yönetim: önceliklendirme ve ekip toplantısı",
    "objective": "Ekibi aynı önceliklerde buluşturmak.",
    "activity": "Gündemli, kısa toplantı yönetilir ve kararlar paylaşılır.",
    "outcome": "Kararlar sorumlu ve tarihle yayınlanır.",
    "method": "Gözlem",
    "trainer": "Ön Büro Müdürü"
   }
  ],
  "extra": [
   {
    "stage": 4,
    "day_no": 29,
    "sort": 40,
    "topic": "Yönetim: disiplin ve zor personel görüşmesi",
    "trainer": "Ön Büro Müdürü",
    "objective": "Zor görüşmeyi adil ve belgeli yürütmek.",
    "activity": "Hazırlık, görüşme ve kayıt canlandırılır. [HOTEL MANAGEMENT TO CONFIRM]: disiplin süreci ve İnsan Kaynakları katılımı.",
    "outcome": "Görüşmede olay, beklenti ve süre nettir.",
    "method": "Rol canlandırma"
   },
   {
    "stage": 4,
    "day_no": 33,
    "sort": 41,
    "topic": "Artan sorumluluk: gözetim altında departman günü",
    "trainer": "Ön Büro Müdürü",
    "objective": "Departmanın bir gününü yönetmek.",
    "activity": "Gün başı denetiminden rapora kadar süreç yürütülür.",
    "outcome": "Aksiyonlar sorumlu ve tarihle kapanır veya devredilir.",
    "method": "Gözlem"
   },
   {
    "stage": 4,
    "day_no": 36,
    "sort": 42,
    "topic": "Yeterlilik haftası: yönetim değerlendirmesi",
    "trainer": "Ön Büro Müdürü",
    "objective": "Bağımsız yöneticiliğe hazır olduğunu göstermek.",
    "activity": "Yazılı test, senaryolar, plan ve rapor sunumu yapılır.",
    "outcome": "Final değerlendirme için tüm maddeler, test ve senaryolar tamamlanır.",
    "method": "Test, senaryo, sunum"
   }
  ],
  "scenarios": [
   {
    "n": 0,
    "title": "Düşen memnuniyet",
    "situation": "Check-in bekleme şikâyetleri iki haftadır artıyor.",
    "expected": "Veriyle neden arar.",
    "procedure": "Saat bazında incele; personel yerleşimini karşılaştır; aksiyon ve ölçüt belirle; sonucu izle.",
    "mistakes": "Yalnızca ekibi uyarmak."
   },
   {
    "n": 1,
    "title": "Plan çakışması",
    "situation": "Yoğun hafta sonu için çok sayıda izin talebi var.",
    "expected": "Adil ve gerekçeli karar verir.",
    "procedure": "Yoğunluğu ve kuralı incele; alternatif öner; kararı yazılı bildir.",
    "mistakes": "Kişisel yakınlığa göre onaylamak."
   },
   {
    "n": 2,
    "title": "Tekrarlayan kasa farkı",
    "situation": "Aynı vardiyada üçüncü kez fark çıkıyor.",
    "expected": "Gizlilikle inceler ve yükseltir.",
    "procedure": "Kayıtları karşılaştır; Muhasebe ve Müdür’e bildir; kontrol adımı ekle.",
    "mistakes": "Kanıtsız suçlamak."
   },
   {
    "n": 3,
    "title": "Ciddi misafir şikâyeti",
    "situation": "Misafir yazılı şikâyet ve telafi istiyor.",
    "expected": "Dosyayı sahiplenir.",
    "procedure": "Olayı belgele; tarafları dinle; yetkini aşan telafiyi Müdür’e aktar; takip et.",
    "mistakes": "Yetkisiz söz vermek."
   },
   {
    "n": 4,
    "title": "Düşük performans",
    "situation": "Yeni personel aynı hatayı yineliyor.",
    "expected": "Koçluk planı kurar.",
    "procedure": "Örnekleri göster; beklenti ve süre belirle; mentor ata; tekrar değerlendir.",
    "mistakes": "Herkesin önünde uyarmak."
   },
   {
    "n": 5,
    "title": "Departman anlaşmazlığı",
    "situation": "Oda hazırlık gecikmeleri için Housekeeping ile karşılıklı suçlama var.",
    "expected": "Veriye dayalı çözüm yürütür.",
    "procedure": "Saatli kayıtları paylaş; ortak öncelik kuralı belirle; takip tarihi koy.",
    "mistakes": "Suçlamayı büyütmek."
   },
   {
    "n": 6,
    "title": "Prosedüre uymayan ekip",
    "situation": "Yeni prosedür duyuruldu ama uygulanmıyor.",
    "expected": "Anlaşılmayı ve takibi kontrol eder.",
    "procedure": "Okundu durumuna bak; sahada göster; engeli dinle; denetim planla.",
    "mistakes": "Yalnızca duyuruyu tekrar göndermek."
   },
   {
    "n": 7,
    "title": "Personel gizlilik ihlali",
    "situation": "Bir personelin misafir bilgisini paylaştığı bildiriliyor.",
    "expected": "Derhal ve usulüne göre ele alır.",
    "procedure": "Bilgiyi güvene al; kanıtı kaydet; Müdür ve İnsan Kaynakları’na bildir.",
    "mistakes": "Dedikodu olarak yayılmasına izin vermek."
   },
   {
    "n": 8,
    "title": "Büyük grup girişi",
    "situation": "Aynı saatte iki MICE grubu geliyor.",
    "expected": "Önceden planlar.",
    "procedure": "Satış ile bilgileri teyit et; ek personel, desk ve bagaj planla; sorumlu ata.",
    "mistakes": "Vardiyaya bırakmak."
   },
   {
    "n": 9,
    "title": "Buggy kazası bildirimi",
    "situation": "Shift Leader küçük bir buggy kazası bildiriyor.",
    "expected": "Prosedürü işletir.",
    "procedure": "Misafir güvenliğini teyit et; üst yönetime bildir; yönetici gözetiminde rapor; araç durumunu kontrol ettir.",
    "mistakes": "Küçük diye kayıtsız kapatmak."
   }
  ],
  "questions": [
   {
    "n": 0,
    "question": "Gün başında ilk incelenen nedir?",
    "options": [
     "Yalnızca e-posta imzaları",
     "Olaylar, yoğunluk ve personel durumu",
     "Hiçbiri"
    ],
    "correct": 2
   },
   {
    "n": 1,
    "question": "Şikâyet eğilimi nasıl ele alınır?",
    "options": [
     "Veriyle kök neden ve aksiyon",
     "Tek uyarıyla",
     "Beklenerek"
    ],
    "correct": 1
   },
   {
    "n": 2,
    "question": "Vardiya planında izin kararı neye dayanır?",
    "options": [
     "Yakınlık",
     "Rastgele",
     "Kural ve operasyon ihtiyacı"
    ],
    "correct": 3
   },
   {
    "n": 3,
    "question": "Yetkiyi aşan telafide?",
    "options": [
     "Onaylanır",
     "Müdüre aktarılır",
     "Reddedilip kapatılır"
    ],
    "correct": 2
   },
   {
    "n": 4,
    "question": "Koçluk planında ne bulunur?",
    "options": [
     "Beklenti, süre ve takip",
     "Yalnızca uyarı",
     "Hiçbiri"
    ],
    "correct": 1
   },
   {
    "n": 5,
    "question": "Kalite bulgusu ne zaman kapanır?",
    "options": [
     "Yazılınca",
     "Konuşulunca",
     "Aksiyon tekrar kontrolle doğrulanınca"
    ],
    "correct": 3
   },
   {
    "n": 6,
    "question": "Prosedür güncellenince?",
    "options": [
     "Dosyaya konur",
     "Duyurulur, okundu ve uygulama takip edilir",
     "Yalnızca Shift Leader bilir"
    ],
    "correct": 2
   },
   {
    "n": 7,
    "question": "Performans puanı neye dayanır?",
    "options": [
     "Gözlem kayıtlarına",
     "Genel kanıya",
     "Kıdeme"
    ],
    "correct": 1
   },
   {
    "n": 8,
    "question": "Gizlilik ihlali bildiriminde?",
    "options": [
     "Görmezden gelinir",
     "Ekipte tartışılır",
     "Kayda alınıp yetkililere bildirilir"
    ],
    "correct": 3
   },
   {
    "n": 9,
    "question": "Departman kararında ne yazılır?",
    "options": [
     "Yalnızca konu",
     "Sorumlu ve tarih",
     "Katılımcı sayısı"
    ],
    "correct": 2
   },
   {
    "n": 10,
    "question": "Küçük bir buggy kazası için?",
    "options": [
     "Derhal bildirilir ve raporlanır",
     "Kayıt gerekmez",
     "Gün sonunda sözlü söylenir"
    ],
    "correct": 1
   }
  ]
 }
]$j$::jsonb) loop
    select id into pid from training_programs where position = d->>'pos' and status = 'draft';
    if pid is null then raise exception '% taslağı yok. Programlar sekmesinden yeni sürüm açıp tekrar çalıştırın.', d->>'pos'; end if;

    update training_programs set handbook = coalesce(handbook, d->>'handbook') where id = pid;

    update training_items i set trainer = x.trainer, objective = x.objective, activity = x.activity, outcome = x.outcome, method = x.method,
      needs_confirm = position('[HOTEL MANAGEMENT TO CONFIRM]' in x.activity) > 0
    from jsonb_to_recordset(d->'items') as x(topic text, trainer text, objective text, activity text, outcome text, method text)
    where i.program_id = pid and i.topic = x.topic and i.objective is null and i.activity is null and i.outcome is null;

    insert into training_items (program_id, stage, day_no, sort, topic, trainer, objective, activity, outcome, method, needs_confirm)
    select pid, x.stage, x.day_no, x.sort, x.topic, x.trainer, x.objective, x.activity, x.outcome, x.method, position('[HOTEL MANAGEMENT TO CONFIRM]' in x.activity) > 0
    from jsonb_to_recordset(d->'extra') as x(stage int, day_no int, sort int, topic text, trainer text, objective text, activity text, outcome text, method text)
    where not exists (select 1 from training_items i where i.program_id = pid and i.topic = x.topic);

    if not exists (select 1 from training_scenarios where program_id = pid) then
      insert into training_scenarios (program_id, title, situation, expected, procedure, mistakes, created_at)
      select pid, x.title, x.situation, x.expected, x.procedure, x.mistakes, now() + x.n * interval '1 millisecond'
      from jsonb_to_recordset(d->'scenarios') as x(n int, title text, situation text, expected text, procedure text, mistakes text);
    end if;

    if not exists (select 1 from training_questions where program_id = pid) then
      insert into training_questions (program_id, question, options, correct, created_at)
      select pid, x.question, array(select jsonb_array_elements_text(x.options)), x.correct, now() + x.n * interval '1 millisecond'
      from jsonb_to_recordset(d->'questions') as x(n int, question text, options jsonb, correct int);
    end if;
  end loop;
end $mig$;

commit;
