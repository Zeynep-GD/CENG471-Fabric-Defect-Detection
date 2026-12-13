# Denetimi başka bilgisayarda çalıştırma

[Devir belgesi](../docs/HANDOVER_ZEYNEP.md) · [Denetim](DENETIM.md) · [Ajan başlangıcı](../AI_HANDOVER.md)

## Veri olmadan doğrulama

MATLAB R2026b, Image Processing Toolbox ve varsayılan Java desteğiyle yeni oturum açın. Current Folder depo kökü olsun. Çıktılar göreli yollar kullanır.

```matlab
addpath('audit')
verifyEvidence
checkHandover(false)
```

İlk komut grubu Git'teki CSV'lerden altı sonucu ve 56/91 ayrımını kontrol eder. İkinci kontrol geçici bir klasöre yalnız MATLAB kodunu kopyalar, sentetik örneklerle 10 çekirdek/deney testi ve görünmeyen GUI testini çalıştırır, CSV kontrolünü tekrarlar. Masaüstü etkileşimleri için yeni oturumda `addpath('audit'); checkHandover(true)` kullanın. Pencere açılır, test bitene kadar elle müdahale etmeyin. Bazı negatif testler bilerek bozuk sentetik veri ve hata satırları üretir. Son PASS satırlarına ve MATLAB çıkış durumuna bakın. testEvaluateFinal sadece geçici örnekte korumaları ve sentetik dev çıktısını denetler. Gerçek final çalıştırılmaz.

**Gerçek veri klasöründe doğrudan testGui veya testGuiInteraction çalıştırmayın.** İlki test yolundaki dosyayı kopyalar. guiResolveImage aynı uzunlukta dosyaların baytlarını karşılaştırabilir. Yukarıdaki çalıştırıcı bu nedenle izole edilmiştir.

## Yalnız dev verisini hazırlama

1. [AITEX AFID](https://www.aitex.es/afid/) arşivlerini yerel edinin. Adları ve klasörleri [veri notlarıyla](../dataset/README.md) karşılaştırın. Depodaki manifest ve exclusions dosyalarını koruyun. Tam hazırlık komutları tüm arşivi okur, bu aşamada kullanmayın.
2. En güvenli kurulum ayrı bir temiz klonda yalnız [cal.csv](cal.csv) ve [eval.csv](eval.csv) içindeki image_path dosyalarını aynı yollarla yerleştirmektir. 84 normal için dataset/non_defective, 63 kusurlu için dataset/defective. Ham anotasyonları mask_images.zip içinden yalnız bu 63 kimlik için dataset/ground_truth altına alın. Adı ID_mask.png olur. 0044_019_04 ve 0097_030_03 için ID_mask1.png ve ID_mask2.png birlikte gerekir. Toplam 65 kaynak maske. PNG'ler dizinlerin doğrudan altında olmalı. Harici veya yeniden adlandırılmış test kopyaları açmayın.
3. Aşağıdaki prepareDevMasks, mevcut pozitif gri kuralıyla yalnız dev maskelerini üretir. Mevcut dosyaları değiştirmez. Biçim, alan veya eşleşme hatası olursa arşiv sürümünü kontrol edin. Teste geçmeyin.

## Ölçüm ve görselleri yeniden üretme

Ayrı temiz bir çalışma kopyası kullanın. Yeniden çalıştırma audit dizinindeki takip edilen ölçüm CSV'lerini yeniler. Referans karşılaştırması için originalDev.csv sabit kalır.

```matlab
addpath('audit')
prepareDevMasks
auditDev
strips
repeat
robustness
controlROI
controlSummary
verifyEvidence
```

- [auditDev](auditDev.m) referans ve değerlendirme listelerini, dört yöntemin piksel ve aşama kayıtlarını, yerel MAT referanslarını üretir. [auditSummary](auditSummary.m) eski dev koşusunun [seçilmiş sütunlarıyla](originalDev.csv) karşılaştırır. Kod değiştirilirse geçmiş eşitliği bilerek bozulabilir. Yeni deneyleri ayrı adlarla saklayın.
- [strips](strips.m) → strips.png ve edges.png. [repeat](repeat.m) sırasıyla pilotB, pilot, auditSummary ve panels çağırır. [panels](panels.m) için hem auditDev hem pilot MAT dosyaları gerekir. Çıktı adları 0002_000_02, 0013_000_05, 0005_002_01, 0016_006_02, 0002_002_00 ve 0102_010_03 kimliklerinin sonuna .png eklenerek oluşur. Okuma anahtarı [denetim §5](DENETIM.md). PNG, MAT ve log dosyalarını yüklemeyin.
- [pilot.csv](pilot.csv), [pilotB.csv](pilotB.csv) satırları k ve t ile seçilir. k=2 geniş DoG, k=3 enerji, k=4 birleşim. t eşik çarpanı. A ve B için maxima dosyaları cal sırasındaki üç kanal tepe değerleridir. [summary.csv](summary.csv) dört mevcut yöntemi ve pilot ayarlarını içerir. **ROI kontrolü ayrı olarak [control.csv](control.csv)** içinde. Eşikler [thresholds.csv](thresholds.csv), kumaş ve etiketler [groups.csv](groups.csv), beş ayrım [robustness.csv](robustness.csv). Kimlikleri ve grup kodlarını metin olarak okuyun, baştaki sıfırları koruyun.
- Son kontrolde sırasıyla 50/28, 18/28, 0/16, 20/4, 42/1 ve 40/3 temas ve alarm sayıları beklenir. Bu kontrol arşivlenmiş deneyin tekrarını ölçer. Yeni bir yöntemin bu sayılara eşit olması gerekmez.
