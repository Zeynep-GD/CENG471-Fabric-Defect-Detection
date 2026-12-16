# Vaka defteri · Seed 42

[Resimli atlas](Atlas.html) · [Bileşen değerleri](components.csv) · [Her GT parçası](regions.csv) · [Kaynak ölçümler](trace.csv)

Koordinatlar MATLAB düzeninde x (sütun), y (satır), 1 tabanlı ve uçlar dahil. Birden fazla bölge varsa kutu hepsini kapsar. H, Z>1 ile başlayan hibrit dal. V, geniş DoG. Skorlar hedef üstündeki maksimumlardır, aynı pikselde olmayabilir. Normalde hedef yanlış alarmın kendisidir. Dizideki sayılar hedefle kesişen piksel sayısıdır, bileşenin tam alanı değildir. Tam alan ve ortak güçlü tohum için components.csv kullanılır. İlk eleme postprocessStep2.m:106–166, çekirdek local14.m:4–10, son eleme detect14.m:15–19. Tüm bu vakalarda ROI kaybı sıfırdır.

## 0005_002_01 · İlk eleme

GT 2238–2262 × 11–254 • GT 2566 px • Tahmin 0 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 1,172 / V 0,979 • H 16 → 0 → 0 • V 0 → 0 → 0 • Birleşim 0 → yerel 0 • Uzun aday 0 → şerit 0

Boydan boya soluk, kesintili düşey iz. Hibrit eşiğini aşan iki parça 7 ve 9 px. İkisi de asgari 10 px altında. Geniş tepe 0,979. Yatay tekrar kolu bu geometriyi kapsamıyor. Düşey yönde kanıt biriktirmek gerekiyor. 

![0005_002_01](panels/0005_002_01.png)

## 0006_000_05 · Yanlış alarm

Alarm 3184–3188 × 224–227 • GT 0 px • Tahmin 17 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 2,684 / V 0,925 • H 17 → 17 → 17 • V 0 → 0 → 0 • Birleşim 17 → yerel 17 • Uzun aday 0 → şerit 0

Sağlam etiketli kumaşta parlak beyaz nokta. Komşu halkaya göre +43,6 gri seviye. İlk 18 px tepe ve ortalama koşullarını geçiyor, 17 px kalıyor. V tek başına 1 altında, Z ile aynı noktada güçlü kabul ediliyor. Fiziksel kusur olduğu kanıtlanamaz. 

![0006_000_05](panels/0006_000_05.png)

## 0009_000_06 · Yanlış alarm

Alarm 3210–3214 × 35–40 • GT 0 px • Tahmin 23 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 2,121 / V 0,905 • H 23 → 23 → 23 • V 0 → 0 → 0 • Birleşim 23 → yerel 23 • Uzun aday 0 → şerit 0

Sağlam görüntüde küçük parlaklık artışı, komşularına göre +31,7 gri seviye. 23 px standart sınırı geçiyor. V 0,905 olmasına rağmen Z ile birlikte son güçlü tohum oluşuyor. İki yanlış alarmda da parlaklık yönü kaybedilmiş. 

![0009_000_06](panels/0009_000_06.png)

## 0030_019_02 · İlk eleme

GT 592–596 × 128–131 • GT 12 px • Tahmin 0 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 1,337 / V 0,905 • H 9 → 0 → 0 • V 0 → 0 → 0 • Birleşim 0 → yerel 0 • Uzun aday 0 → şerit 0

Küçük koyu nokta. 12 piksellik adayın tepesi 1,337 ve ortalaması 1,155. İki güven eşiğini de kıl payı kaçırıyor. Yerel ölçek ve güven kalibrasyonu gerekiyor. 

![0030_019_02](panels/0030_019_02.png)

## 0031_019_02 · Son eleme

GT 3362–3366 × 183–185 • GT 10 px • Tahmin 0 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 1,428 / V 1,009 • H 10 → 10 → 10 • V 1 → 9 → 9 • Birleşim 10 → yerel 0 • Uzun aday 0 → şerit 0

Koyu kısa nokta. 22 px aday GT’nin 10 pikselinin tamamına değiyor. Geniş ve dar tepkiler örtüşüyor. Güçlü ortak tohum yok, son 50 px kuralı siliyor. 

![0031_019_02](panels/0031_019_02.png)

## 0032_019_02 · Çekirdek

GT 3082–3085 × 8–11 • GT 10 px • Tahmin 0 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 1,370 / V 0,947 • H 8 → 8 → 0 • V 0 → 0 → 0 • Birleşim 0 → yerel 0 • Uzun aday 0 → şerit 0

Koyu, küçük ve üst sınıra yakın. 15 px bileşen ilk elemeden geçiyor. Bileşen tepe Z 1,482, V 0,947. Çekirdeğin 1,5 veya 1 koşulu ve 60 px alternatifi sağlanmıyor. 

![0032_019_02](panels/0032_019_02.png)

## 0049_030_03 · Son eleme

GT 2745–2756 × 25–31 • GT 61 px • Tahmin 0 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 1,540 / V 1,076 • H 17 → 17 → 17 • V 10 → 35 → 35 • Birleşim 17 → yerel 0 • Uzun aday 0 → şerit 0

Koyu, yatay oval leke. Geniş destek 35 GT pikselini tutuyor, çekirdekle kesiştiği için yalnızca 17 kalıyor. Son güç koşulu geçilemiyor. Birleşim ve son eleme birlikte etkili. 

![0049_030_03](panels/0049_030_03.png)

## 0052_019_03 · Son eleme

GT 1681–1687 × 173–180 • GT 33 px • Tahmin 0 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 2,131 / V 0,897 • H 19 → 19 → 19 • V 0 → 0 → 0 • Birleşim 19 → yerel 0 • Uzun aday 0 → şerit 0

Düzenli ızgarada koyu küçük leke. 21 px bileşen, Z 2,13 olsa da V en çok 0,897. Son eşik olan 0,90’a ulaşmadığından düşüyor. Tek güçlü kanalın güveni yeniden incelenmeli. 

![0052_019_03](panels/0052_019_03.png)

## 0062_022_00 · Son eleme

GT 1257–1290 × 184–194 • GT 166 px • Tahmin 29 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 1,604 / V 0,900 • H 41 → 28 → 28 • V 0 → 0 → 0 • Birleşim 28 → yerel 0 • Uzun aday 166 → şerit 0

Kumaş başlangıcının içinde koyu eğik çizgi. Yerel aday 38 px. Z ve V tepeleri aynı pikselde gerekli gücü sağlamıyor. Gecikme adayının 28.653 px’lik geniş bir banda bağlanması, ikinci destek 0 ve |r|=0,245 nedeniyle reddediliyor. Alarm sağ tarafta. Yanlış alarm kutusu 3257–3263 × 219–223.

![0062_022_00](panels/0062_022_00.png)

[Alarm odağı](panels/0062_022_00_fp.png)

## 0065_022_00 · Eşik

GT 1284–1434 × 24–33 • GT 473 px • Tahmin 10 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 0,512 / V 0,340 • H 0 → 0 → 0 • V 0 → 0 → 0 • Birleşim 0 → yerel 0 • Uzun aday 441 → şerit 0

İnce, çok düşük kontrastlı yatay iz. Yerel kanallar eşik altında. Gecikme adayı 441 GT pikseline değiyor ancak yatay açıklığı 174 px, gerekli 350 px altında. Üst kenarda ilgisiz alarm var. Kısa çizgi modeli gerekli. Yanlış alarm kutusu 3436–3439 × 1–3.

![0065_022_00](panels/0065_022_00.png)

[Alarm odağı](panels/0065_022_00_fp.png)

## 0068_023_02 · İlk eleme

GT 3683–3704 × 3–256 • GT 1517 px • Tahmin 0 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 1,147 / V 0,872 • H 13 → 0 → 0 • V 0 → 0 → 0 • Birleşim 0 → yerel 0 • Uzun aday 0 → şerit 0

Sağ tarafta ince, düşey kırışıklık. GT’ye değen hibrit parçalar en çok 5 px. Düşey birikim pilotu yerini buluyor fakat kalınlığı abartıyor. 

![0068_023_02](panels/0068_023_02.png)

## 0069_023_02 · İlk eleme

GT 3684–3701 × 1–256 • GT 1050 px • Tahmin 0 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 1,256 / V 0,960 • H 53 → 0 → 0 • V 0 → 0 → 0 • Birleşim 0 → yerel 0 • Uzun aday 129 → şerit 0

Düşey açık-koyu çizgi. 53 eşik üstü GT pikseli farklı bileşenlerde, en büyüğü 9 px. Uzun kolun değen parçaları da 350 sütun altında. Düşey pilot yerini kısmen buluyor. 

![0069_023_02](panels/0069_023_02.png)

## 0071_030_03 · İlk eleme

GT 2762–2768 × 79–85 • GT 43 px • Tahmin 0 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 1,366 / V 0,849 • H 11 → 0 → 0 • V 0 → 0 → 0 • Birleşim 0 → yerel 0 • Uzun aday 0 → şerit 0

Izgara içinde koyu kısa iz. 11 px bileşen tepe 1,366 ile sınırı geçiyor, ortalaması 1,171 ile 1,18 altında kalıyor. 

![0071_030_03](panels/0071_030_03.png)

## 0082_030_04 · Eşik

GT 3219–3232 × 165–176 • GT 136 px • Tahmin 32 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 0,772 / V 0,974 • H 0 → 0 → 0 • V 0 → 0 → 0 • Birleşim 0 → yerel 0 • Uzun aday 0 → şerit 0

Düşük kontrastlı koyu yama. Z 0,772 ve V 0,974. Gerçek yerde güçlü tohum yok. Sağ üstteki başka 32 px bölge daha baskın. Dokuya göre yerel kontrast karşılaştırılmalı. Yanlış alarm kutusu 3483–3489 × 120–125.

![0082_030_04](panels/0082_030_04.png)

[Alarm odağı](panels/0082_030_04_fp.png)

## 0089_002_01 · Son eleme

GT 1276–1296 × 126–256 • GT 718 px • Tahmin 0 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 1,078 / V 1,005 • H 4 → 0 → 0 • V 2 → 40 → 40 • Birleşim 40 → yerel 0 • Uzun aday 0 → şerit 0

Koyu başlı, aşağıya doğru incelen düşey iz. Hibritin 4 px parçası kalmıyor. Geniş kanal 40 doğru piksel üretiyor, fakat güçlü tohum veya 50 px olmadığından son adım siliyor. 

![0089_002_01](panels/0089_002_01.png)

## 0092_030_01 · Eşik

GT 868–877 × 120–231 • GT 293 px • Tahmin 0 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 0,944 / V 0,901 • H 0 → 0 → 0 • V 0 → 0 → 0 • Birleşim 0 → yerel 0 • Uzun aday 0 → şerit 0

İnce koyu düşey kesikler. Dar DoG tek başına 1,162 iken Fourier 0,745. Birleşik Z 0,944’e düşüyor. V de eşik altında. Tek kanallı ve yönlü kanıt kayboluyor. 

![0092_030_01](panels/0092_030_01.png)

## 0094_027_05 · Çekirdek

GT 398–408 × 74–121 • GT 265 px • Tahmin 0 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 1,391 / V 0,869 • H 20 → 11 → 0 • V 0 → 0 → 0 • Birleşim 0 → yerel 0 • Uzun aday 0 → şerit 0

Sol bölgede iki düşey koyu odak. 11 px’lik ilk aday geçiyor, çekirdek tohumu yok. Geniş kanalın yüksek noktası bu bileşenin üzerinde değil. Boyutu farklı olan karede de koordinat ve maske boyutları doğru. 

![0094_027_05](panels/0094_027_05.png)

## 0097_030_03 · Son eleme

GT 2757–2767 × 35–208 • GT 86 px • Tahmin 0 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 1,176 / V 1,008 • H 13 → 0 → 0 • V 1 → 31 → 31 • Birleşim 31 → yerel 0 • Uzun aday 0 → şerit 0

İki uzak küçük odak. Hibrit 9 ve 4 px olarak bölünüyor. Üstteki geniş tepki 31 doğru piksele büyüyor, son güç ve alan koşullarında siliniyor. İki ayrı anotasyon doğru birleşmiş. 

![0097_030_03](panels/0097_030_03.png)

## 0107_025_03 · Son eleme

GT 1429–1434 × 69–73 • GT 28 px • Tahmin 0 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 1,673 / V 0,799 • H 14 → 14 → 14 • V 0 → 0 → 0 • Birleşim 14 → yerel 0 • Uzun aday 0 → şerit 0

Izgarada küçük koyu leke. 14 px güçlü hibrit destek var, V 0,799. Son koşul tek kanalın güçlü yanıtını reddediyor. 

![0107_025_03](panels/0107_025_03.png)

## 0109_025_03 · Çekirdek

GT 1287–1289 × 166–169 • GT 12 px • Tahmin 0 px • TP 0 px • IoU 0,000 • ROI kaybı 0 px

Z 1,409 / V 0,835 • H 6 → 6 → 0 • V 0 → 0 → 0 • Birleşim 0 → yerel 0 • Uzun aday 0 → şerit 0

Çok küçük koyu nokta. 12 px adayın tepesi 1,438, V 0,835. İlk güven elemesinden geçiyor fakat çekirdek için yetersiz. 

![0109_025_03](panels/0109_025_03.png)

## 0070_023_02 · Zayıf temas

GT 3668–3681 × 7–251 • GT 682 px • Tahmin 280 px • TP 12 px • IoU 0,013 • ROI kaybı 0 px

Z 1,557 / V 0,991 • H 37 → 5 → 4 • V 0 → 18 → 18 • Birleşim 16 → yerel 12 • Uzun aday 5 → şerit 0

Kavisli düşey kırışıklık. Sadece bir uçta 12 piksel tutuyor. 280 px tahminin 268’i GT dışında. Beş ayrı tahmin parçası var. Düşey süreklilik ve sınır düzeltmesi gerekli. 

![0070_023_02](panels/0070_023_02.png)


