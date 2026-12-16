# CENG471 ID17 · Ajan başlangıcı

## R08 resmî held-out sonucu (16 Aralık 2026)

Algoritma geliştirme kapandı. Resmî değerlendirme `cfb5230` üzerinde bir kez çalıştı: 388/388, 0 hata. Improved: görüntü doğruluğu %92,78, GT teması 35/41, IoU ≥ 0,50 13/41, micro F1 0,238, macro F1 0,453. **Held-out testini tekrar çalıştırmayın; algoritma, eşik ve kalibrasyonu değiştirmeyin.** Tüm sonuçlar ve örnekler: [Zeynep devri](docs/HANDOVER_ZEYNEP.md). Aşağıdaki bölümler tarihseldir.

## R07-B integration (tarihsel)

Production now selects baseline_cal20, gabor_cal6, glcm_smallWindow and improved_marginAB. At that time team freeze approval was pending. See [the current protocol](docs/FINAL_PROTOCOL.md). Earlier handovers below describe the pre-integration state.

## 16 Aralık devir güncellemesi

Dört yöntemin geliştirme deneyleri ve iki bağımsız denetim tamamlandı. Sunum ve canlı demo 18 Aralık Cuma, kod ve rapor teslimi gelecek hafta. Zeynep'in entegrasyon ve doğrulama sırası için [güncel devir bölümünü](docs/HANDOVER_ZEYNEP.md#16-aralık-entegrasyon-ve-teslim-devri) okuyun. Aşağıdaki 14 Aralık açıklamaları mevcut üretim sürümünün geçmişidir.

Çalışmalar: [Codex denetimi](audit/independent16/DENETIM_TR.md), [Claude denetimi](audit/indep16/DENETIM_RAPORU_TR.md), [marginAB](audit/target16_codex/SONUCLAR.md) ve [dört yöntem deneyi](audit/fair16_codex/SONUCLAR.md). Bunlar development sonuçlarıdır; adaylar henüz üretime entegre edilmemiştir. Held-out testi için Zeynep ve Duhan'ın ortak açık onayı gerekir.

## 14 Aralık tarihsel kayıt

14 Aralık 2026. Duhan, **Improved = DualStrict** seçimini onayladı. Uygulama ve protokol donduruldu. Zeynep'in incelemesi ve onayı bekleniyor. Gerçek held-out koşusunu bu devirde başlatma.

1. [Zeynep'e devir](docs/HANDOVER_ZEYNEP.md) ve [dondurulan protokolü](docs/FINAL_PROTOCOL.md) oku.
2. [Türkçe yöntem rehberi](docs/DEV_CANDIDATES_TR.md), [dev sonuç arşivi](audit/dev14/README.md) ve gerekiyorsa [13 Aralık deney geçmişini](CENG471_ID17_2026-12-13_HANDOVER.md) incele.
3. `git status -sb` ve `git rev-parse HEAD` ile hangi sürümü incelediğini kaydet. Algoritma dondurma commit'i `df2f615`. Güncel ana sürüm için `git log -1 main` kullan.

MATLAB R2026b ve Image Processing Toolbox ile proje kökünde `addpath('app'); app = fabricDefectApp();` çalıştır. Arayüzde dört yöntem var. **Improved** DualStrict'i, **Compare all** üç akademik karşılaştırmayı da çalıştırır. Dev örnekleri arasında `0102_010_03` geniş atkı kusuru, `0069_023_02` atlanan kırışıklık ve `0009_000_06` normal alarmı var.

DualStrict, kumaş ROI'sinde normal Fourier tepelerini bastırır, dar ve geniş DoG ile yerel izleri arar ve örgü tekrarının bozulduğu uzun izleri ayrı bir maskede toplar. İki maske mantıksal VEYA ile birleşir. Seed 42 development ölçümleri F1 0,6387, IoU ≥ 0,50 için 16/63, 2/28 normal alarm ve 419 px ortalama mutlak alan hatasıdır. 18 kusurlu karede GT teması yok. Az sayıdaki büyük atkı kusuru mikro F1'i güçlü biçimde etkiliyor.

Yalıtılmış kontrol için yeni MATLAB oturumunda `addpath('audit'); checkHandover(true)` kullan. Gerçek dev regresyonunu yalnız gerekirse `addpath('tests'); testGuiDevCandidates` ile çalıştır. `testGui` ve `testGuiInteraction` işlevlerini gerçek veri ağacında doğrudan çalıştırma. İzole test paketi bunlara sentetik dosyalar verir.

Zeynep'in sonraki işi geliştirme görüntüleriyle son arayüzü ve protokolü inceleyip onaylamak. **Zeynep ve Duhan açık onay vermeden 97 held-out girdiyi açma, kopyalama, hashleme veya puanlama.** Onaydan sonra protokolü tek sefer uygulayıp çıktıları sakla. Rapor ve sunumdaki bekleyen alanları gerçek held-out sonuçlarıyla ayrı bir aşamada doldur. MATLAB ve klasik görüntü işleme kısıtları geçerli. Balanced, Simple, eski DoG ve ara aşamalar arşivde durur. Dondurulan ayarlar olduğu gibi kullanılacak.
