# CENG471 ID17 · İlk oturum

**Proje devam ediyor.** Amaç kontrollü endüstriyel kumaş taramasında kusuru bulmak, aynı koordinatlarda maske ve kutu üretmek, alanı piksel olarak doğrulamak. GUI ve taslak belgeler var. Tespit ve alan yeterli değil. **Nihai yöntem seçilmedi. Final test yapılmadı. Held-out kapalı.**

## Önce durum ve kaynaklar

Devir hedefi main. Birleşim öncesi main ve zeynep 6fc91f4, duhan üzerindeki uygulama ve taslaklar 9e063f0, tekrarlanabilir denetim 4cc45c4. Devir birleşim commit'ini ve bulunduğun sürümü aşağıdaki komutlarla doğrula. Başkasının yerel çalışmasını silme.

```sh
git status -sb
git branch -avv
git rev-parse HEAD
git log -1 --merges --grep="Merge ID17 handover" main
git log -1 --oneline -- AI_HANDOVER.md
```

1. [Zeynep için devir](docs/HANDOVER_ZEYNEP.md) A–H bölümlerini ve [bağımsız denetimi](audit/DENETIM.md) oku.
2. [Dev kurulumu ve testler](audit/README.md), [veri istisnaları](dataset/README.md) ve [ölçümler](audit/summary.csv) ile [ayrı ROI kontrolünü](audit/control.csv) kontrol et. Eski plan, sunum ve rapor tarihsel taslaklardır.
3. [Ayarlar](config/defaultConfig.m), [ortak akış](src/runDetection.m), [v2 sınırı](src/detectFabricROIv2.m), [skor](src/improvedScore.m), [referans](experiments/calibrateImproved.m), [son filtre](src/postprocessMask.m), [dev değerlendirme](experiments/evaluateDev.m) ve ilgili testleri kaynaktan incele. Ardından [ROI kontrolü](audit/controlROI.m) ve [Pilot A](audit/pilot.m) ile farkları çıkar. Üretim kodunda pilot yok.

## Güvenli başlangıç

MATLAB R2026b + Image Processing Toolbox, Java açık, yeni oturum, çalışma dizini depo kökü. Gerçek görüntü gerekmez.

```matlab
addpath('audit')
verifyEvidence
checkHandover(false)
```

Masaüstü etkileşimleri için ayrı yeni oturumda `addpath('audit'); checkHandover(true)`. Geçici sentetik projede test edilir. Gerçek dosya ağacında testGui engellenmiş bir dosyayı kopyalar. testGuiInteraction ve guiResolveImage da dosya denetimleri yapar. Testleri izole çalıştır. Dev görselleri ve yeniden üretim için yalnız [audit/README.md](audit/README.md) akışını kullan.

**Sınırlar** — MATLAB ve klasik yöntemler. CNN, YOLO ve hazır derin öğrenme yok. Manifesti koru. Veri yollarına erişmeden önce split=dev filtresi uygula. 97 held-out örneğin dosyasını açma, kopyalama, hashleme veya önizleme. Tam arşivi tarayan prepareDataset'i ve gerçek evaluateFinal'i çalıştırma. Kör test yalnız iki ekip üyesinin ileride vereceği ayrı ortak onayla ve ayarlar dondurulduktan sonra yapılabilir. Ham görüntü, maske, türetilmiş PNG, MAT ve kişisel dosyaları Git'e ekleme.

## İlk teknik karar

- Tohum 42, 56 normal referans ve 63 kusurlu + 28 normal değerlendirme. Improved 20/63 temas, 4/28 alarm, mikro F1 0,0844. Temas tek pikselle sayılıyor. IoU ≥0,50 yalnız 2/63. İlk 512 sütunda yanlış piksellerin %97,7'si var. Önceki sayaç v2'nin 1.971 GT pikselini kestiğini atlıyor.
- Aynı Improved + ROI A yeniden kalibrasyonu 42/63, 1/28 ve 0,1535. Pilot A 40/63, 3/28 ve 0,2169. İkisi de beş gerçek kusuru tamamen kesiyor. Sabit kırpma veya koşulsuz kanal maksimumunu çözüm varsayma. GLCM eşik öncesi skorları ve Gabor'un geniş yanlış alarmlarını ayrıca incele. Minimum 20 px on küçük GT'yi silebilir.
- Kod değiştirmeden önce bulguları bağımsız doğrula. İlk önerinde etkin ROI kaybı ve normal referans kirlenmesini ayrı ölç. 0094_027_05 ve 0102_010_03 gibi zor örnekleri dahil et. Tüm dev grubunda IoU, alan hatası, normal alarm ve kusur türü dökümü ver. Tespit ve sınır çıkarımını ayrı değerlendir. Seçimi kanıta göre yap. Yeni çalışmaları ayrı dal ve deney dizininde tut.
