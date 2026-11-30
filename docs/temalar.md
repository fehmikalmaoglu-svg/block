# Temalar ve yüzlü küp sözleşmesi

## Kararlar (2026-11-29)
- Bütün temalarda küpler yüzlü ve karakterli.
- Seri 10'a ulaşınca (10, 20, 30...) tema oyun içinde anında bir sonrakine geçer. Bloklar, tahta renkleri ve arka plan değişir; temalar sırayla döner.
- Arayüz referans düzenine geçer:
  - sol üstte duraklat, ortada "EN İYİ" kapsülü, büyük skor ve altında renkli kombo rozeti,
  - tahtada uçan "+120 ×3" puan yazıları,
  - seviyeye göre renklenen "COMBO n!" yazıları,
  - Devam Et / Ana Menü düğmeleri.

## Tema sırası
| # | Tema | Dosya | Gövde |
|---|---|---|---|
| 1 | Jöle | cube_jelly.glb | yarı saydam parlak jöle |
| 2 | Kurabiye | cube_cookie.glb | bisküvi gövde, üstten akan renkli krema |
| 3 | Marshmallow | cube_marshmallow.glb | yumuşak pastel, pudra şekeri |
| 4 | Çikolata | cube_chocolate.glb | parlak çikolata kaplama, üstte süs |
| 5 | Gummy | cube_gummy.glb | şeker tozlu mat gummy |
| 6 | Dondurma | cube_icecream.glb | dondurma topu, üstte eriyen sos (tint_accent), serpinti |
| 7 | Makaron | cube_macaron.glb | iki renkli kabuk, ortada sabit krema katmanı |
| 8 | Donut | cube_donut.glb | sabit hamur gövde, üstte renkli sır (tint) ve serpinti |
| 9 | Akide | cube_hardcandy.glb | cam gibi yarı saydam sert şeker, içinde spiral şerit (tint_accent) |

Son temadan sonra döngü yine Jöle'den başlar. Modeli henüz gelmemiş tema döngüde atlanır.

## Küp sözleşmesi (her tema aynı)
Kamera neredeyse tepeden baktığı (83°) için **yüz küpün ÜST yüzünde** (+Y) olur. Yüzün "yukarısı" −Z yönüne, yani ekranın üstüne bakar.

**Dosya:** glTF binary (.glb), en fazla 150 KB, en fazla 1800 üçgen. Ölçü 1×1×1, orijin merkezde, Y yukarı. İskelet ve morph yok, yalnızca düğüm konum/dönme/ölçek animasyonu.

**Düğüm ağacı (adlar aynen):**
```
Cube                 (gövde hareketi: zıplama, esneme)
├─ Body              (mesh)
└─ Face              (üst yüzün hemen üstünde, y = 0.505)
   ├─ EyeL, EyeR             açık göz (beyaz + koyu göz bebeği)
   │  └─ PupilL, PupilR      göz bebeği (bakınma için kayar)
   ├─ EyeL_Happy, EyeR_Happy ^ ^ kapalı mutlu göz
   ├─ EyeL_Sleepy, EyeR_Sleepy  — — uykulu göz
   ├─ Mouth_Smile, Mouth_O, Mouth_Worried
   └─ Blush                  iki yanak
```
İfadeler parçaların ölçeği 0 ↔ 1 yapılarak değiştirilir. Başlangıçta görünür olanlar: EyeL, EyeR, Mouth_Smile, Blush.
Not: Ölçeği tam 0 olan düğümler Godot'ta içe aktarırken "Basis must be normalized" hatası verir. Gelen her modelde 0 ölçekler 0,001'e çevrilir (yeniden üretmeye gerek yok).

**Malzemeler:**
- `tint`: oyunda 7 renge boyanır.
- `face_dark` (#3B2530), `face_white`, `blush` (pembe).
- `tint_accent` (isteğe bağlı): süs; oyunda kaplama rengine göre otomatik açık ya da koyu boyanır.
- Temaya özel sabit malzemeler serbesttir (ör. `biscuit`, `powder`).

**Animasyonlar (adlar aynen, 30 fps):**
| Ad | Süre | Döngü | Ne zaman | İfade |
|---|---|---|---|---|
| idle | 2.0 | evet | tahtada | hafif nefes, gülümseme |
| idle_look | 3.0 | evet | arada bir | göz bebekleri sağa-sola bakar |
| idle_sleepy | 3.0 | evet | uzun süre hamle yoksa | uykulu göz, yavaş nefes |
| blink | 0.25 | hayır | rastgele | göz kırpma |
| spawn | 0.35 | hayır | tezgaha gelince | 0'dan pop, gülümser |
| pickup | 0.25 | hayır | tutulunca | şaşırır (Mouth_O), yukarı esner |
| held | 1.0 | evet | sürüklenirken | heyecanlı kıpırdanma, mutlu göz |
| place | 0.4 | hayır | yere konunca | squash & stretch, gülümser |
| invalid | 0.35 | hayır | geçersiz bırakma | sağa sola titrer, endişeli |
| happy | 0.6 | hayır | yakındaki satır silinince | zıplar, ^ ^ gözler |
| clear | 0.45 | hayır | silinirken | şişer, ^ ^ gözler, 0'a küçülür |
| sad | 0.8 | hayır | oyun sonu | çöker, endişeli, öyle kalır |

`clear` ve `sad` dışındaki her animasyon, bittiğinde yüzü başlangıç durumuna döndürür.

## Renk paletleri (tint, kodda)
| Tema | 7 renk |
|---|---|
| Jöle | #E8334A #FF8A1F #FFD23F #7ED957 #2EC4B6 #3A6FF2 #9B4DDB |
| Kurabiye | krema: limon #FFE27A, çilek #FF9BB0, yaban mersini #8FA8FF, matcha #A8D98A, portakal #FFB26B, üzüm #C9A2FF, nane #8FE3D4 |
| Marshmallow | #FF8FB1 #FFB27A #FFE066 #9EE08A #7FD3EA #9AA4FF #D99BF0 (modelin pudra kenarı beyaz olduğu için ilk pastel tonlardan koyu) |
| Çikolata | kaplama: sütlü #8B5A3C, beyaz #F3E3C8, çilek #E87A90, fıstık #9CC070, karamel #D8913A, böğürtlen #8E5BA8, nane #6FC4A8 (bitter çıkarıldı: yüzün koyu rengiyle karışıyordu). Üstteki süs çizgisi "tint_accent": açık kaplamada koyu, koyu kaplamada açık |
| Gummy | #FF5A6E #FF9A3C #FFD84A #7EDB6A #4ED4C8 #5A8CFF #B06AE8 |
| Dondurma | çilek #FF9EB5, vanilya #FFE9B0, nane #A8E6CF, çikolata #B07A58, yaban mersini #A9B8FF, mango #FFC266, lavanta #D2B0F0 |
| Makaron | gül #F7A1C4, limon #FFD27F, fıstık #B8E0A8, mavi #A7D3F2, lavanta #D4B5F2, şeftali #FFB38A, latte #C9A27E (vanilya krem hücrelerde kayboluyordu) |
| Donut (sır) | çilek #FF7FAE, çikolata #A8705A, portakal #FFA552 (vanilya krem hücrelerde ve beyaz serpintiyle kayboluyordu), limon #FFE36E, nane #8FE3C4, böğürtlen #B07CE0, mavi #7FB8FF |
| Akide | #FF3B5C #FF8C1A #FFD000 #3CCB5A #1FB8E0 #4D5BFF #C04DFF (yarı saydam, alpha 0.85) |
