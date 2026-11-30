# Jöle Blok — proje beyni (son güncelleme: 2026-11-30)

## Ne
Godot 4.7.2 ile yapılan özgün 8×8 blok bulmaca oyunu. Proje D:\block, depo
https://github.com/fehmikalmaoglu-svg/block (dal: main).
Dikey 1080×1920, Mobile renderer, Rubik font, arayüz dili Türkçe.
Referans ekran görüntüsü yalnızca türü göstermek içindi; görünüm bize ait.

## Çalışma düzeni
- Bütün görseller ve 3D modeller Claude Design'da üretilir; promptları asistan yazar.
- Döngü: asistan prompt verir → kullanıcı üretip dosyayı İndirilenler'e ya da
  assets/ altına koyar → "kontrol" der → asistan ölçer, düzeltir, oyuna takar ve test eder
  → "devam" ya da "sıradaki" ile bir sonraki prompt gelir.
- Modeller hafif olmalı: tek model en fazla yaklaşık 150 KB.
- Kararlar çoktan seçmeli sorularla alınır.
- Commit ve push yalnızca kullanıcı isteyince yapılır. gh CLI'da oturum açık değil;
  push, Windows'un kayıtlı GitHub şifresiyle (Git Credential Manager) çalışıyor.

## Oyun
- **Sürükle-bırak:** Parça parmağın üstünde taşınır, tahtada gölgesi görünür ve
  silinecek çizgiler önceden parlar.
- **Kamera:** Ortografik, 83° (neredeyse tepeden). Tahtada kendi animasyonu yok;
  ekran sallanması da yok.
- **Küpler:** Yüzlü karakterler. Duruma göre nefes alır, göz kırpar, etrafa bakar,
  uyuklar (12 sn hamle yoksa), tutulunca şaşırır, sevinir ve oyun sonunda üzülür.
- **Puan:**
  - her hücre +1;
  - silinen çizgiler: 1 → 10, 2 → 30, 3 → 60;
  - seri bonusu: çizgi başına +10 × (seri − 1); silmeden 3 hamle geçerse seri sıfırlanır;
  - tahta tamamen boşalırsa +300.
- **Tema geçişi:** Seri her 10'a ulaşınca tema anında değişir; son temadan sonra
  baştan başlar. Sıra: Jöle → Kurabiye → Marshmallow → Çikolata → Gummy →
  Dondurma → Makaron → Donut → Akide.
  - Küpler dalga halinde yeni temaya dönüşür.
  - Tahta ve hücre renkleri değişir; arka plan 0,8 sn'de yumuşakça geçer.
  - Marshmallow, gummy, dondurma ve makaronda çerçeve pastel boyalıdır (`frame_painted`);
    diğerlerinde ahşap.
- **Arayüz:**
  - Ana menü: zıplayan harflerle başlık, kıpırdanan küpler, Oyna düğmesi,
    ses / müzik / titreşim düğmeleri.
  - Oyun ekranı: sol üstte duraklat, ortada "EN İYİ" kapsülü, büyük skor ve altında
    COMBO ×n rozeti (yanında kalan hamle hakkını gösteren 3 nokta).
  - Uçan yazılar: "+120 ×3" puanı; Süper / Harika / Muhteşem / Efsane / Tertemiz +300
    övgüleri; seviyesine göre renklenen "COMBO n!".
  - Duraklat menüsü: Devam Et, Tekrar Oyna, Ana Menü ve ses düğmeleri.
  - Oyun sonu kartı: 3D küpler, sayarak yükselen skor, rekor rozeti,
    Tekrar Oyna ve Ana Menü düğmeleri.
- **Sesler:** Hepsi tests/tools/make_audio.py ile sentezlenir (özgün, toplam yaklaşık
  240 KB). Efektler ve 20 sn'lik marimba müzik döngüsü; Music ve SFX kanalları ayrı.
  Silme sesi kombo arttıkça tizleşir; oyun sonunda skor sayılırken tık sesi çalar.
- **T tuşu:** Yalnızca geliştirme sürümünde sıradaki temaya geçer.

## Parça dağıtımı (scripts/piece_shapes.gd)
Kullanıcı "oyun çabuk bitiyor, uygun parça gelmiyor" dedi. Dağıtım bu kurallarla yeniden yazıldı:
1. Her parça geldiği anda tahtaya tek başına sığar.
2. Elin üç parçası da bir sırayla konabilir; aradaki silmeler hesaba katılır.
   Arama 64 bitlik maskelerle yapılır; bir el en kötü durumda yaklaşık 2,5 ms'de hazırlanır.
3. Tahtaya uyum puanı: satır tamamlayan ya da boşluğa tam oturan şekiller daha sık gelir.
4. Kurtarıcı parça olasılığı tahta dolulukla %15'ten %70'e çıkar; uzun süre silme
   yapılmazsa artar (üst sınır %85). Tahta yarıdan doluysa elde bir kurtarıcı garanti.
5. İlk 2 elde 5 ve daha fazla hücreli parça gelmez; elde aynı şekil iki kez olmaz;
   dev parça iki el üst üste gelmez.

Ölçüm (tests/tools/sim.gd), medyan hamle:
- sıradan oyuncu: 17 → 50;
- iyi oyuncu: 107 → ~600 (neredeyse hiç bitmiyor).

Gerekirse skora bağlı bir zorluk eğrisi eklenebilir.

## Küp sözleşmesi (docs/temalar.md, her tema aynı)
- **Dosya:** glb, 1×1×1, orijin merkezde, en fazla 150 KB ve yaklaşık 1800 üçgen.
  İskelet ve morph yok; yalnızca düğümlerin konum, dönme ve ölçek animasyonu.
- **Yüz:** Üst yüzde (+Y), "yukarısı" −Z yönünde.
- **Düğümler:** Cube / Body / Face. Face altında: EyeL, EyeR (çocukları PupilL, PupilR),
  EyeL_Happy, EyeR_Happy, EyeL_Sleepy, EyeR_Sleepy, Mouth_Smile, Mouth_O,
  Mouth_Worried, Blush. İfadeler parçaların ölçeği 0 ↔ 1 yapılarak değiştirilir.
- **Malzemeler:**
  - `tint`: oyunda 7 renge boyanır.
  - `tint_accent` (isteğe bağlı): süs; kodda otomatik renklenir. Açık renkte aynı ton,
    daha doygun ve koyu; koyu renkte açık.
  - `face_dark`, `face_white`, `blush`.
  - Sabit renkli serbest malzemeler (`biscuit`, `powder`, `deco`, `dough`, `filling`, `sugar`).
- **12 animasyon:** idle, idle_look, idle_sleepy, blink, spawn, pickup, held, place,
  invalid, happy, clear, sad.
- **Gelen her modelde yapılan:**
  - `cube_glb.py check` ile denetlenir, `cube_glb.py fix` ile sıfır ölçekler 0,001'e çevrilir; yoksa Godot "Basis must be normalized" hatası verir.
  - Dosya sözleşmedeki adla kaydedilir: cube_<tema_id>.glb.
  - Orijinal dosya assets'ten silinir; yoksa ikinci kez içe aktarılıp hata verir.
  - Küp tests/tools/cube_render.gd ile çizilir, ekran görüntüsü testiyle her tema kontrol edilir.
- **Renk dersleri:** Yüzün koyu rengine yakın tonlar (bitter çikolata) ve krem hücrelerde
  kaybolan tonlar (vanilya) paletten çıkarıldı. Pastel temalarda boş hücreler koyulaştırıldı.

## Dosyalar
- **scripts:**
  - main.gd: akış, tema geçişi, arka plan
  - board_model.gd: tahta mantığı ve puan
  - piece_shapes.gd: şekiller ve dağıtım
  - cube.gd: tek küp, renk ve ifadeler
  - themes.gd: 9 tema
  - game_ui.gd: arayüz
  - game_fx.gd: efektler
  - sound.gd: ses ve müzik
  - save_data.gd: rekor ve ayarlar
- **tests:**
  - run_tests.gd: 1185 mantık kontrolü
  - smoke_test.gd: gerçek dokunuşla uçtan uca oyun
  - screenshot.gd: pencerede ekran görüntüleri
- **tests/tools:** sim.gd, cube_render.gd, text_center.gd, make_audio.py, cube_glb.py
- **Testler gerçek kayda dokunmaz** (`SaveData.enabled = false`). Smoke test ana menüyü
  atlar (`start_with_menu = false`) ve kapanmadan önce `main.queue_free()` yapar
  (ses sızıntısı uyarısı çıkmasın diye).
- **Godot konsol exe:**
  %LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe
- **glb aracı:** tests/tools/cube_glb.py — `check <glb>` sözleşmeyi denetler (düğüm, malzeme,
  boyut, 1×1×1 sınırı, 12 animasyon, ifade durumları; çıkış kodu = sorun sayısı),
  `fix <gelen.glb> assets/models/cube_<id>.glb` sıfır ölçekleri 0,001 yapar.

## Durum
- Tamam: 9 küp, 5 arka plan (jöle, kurabiye, marshmallow, çikolata, gummy),
  arayüz, sesler, dağıtım, GitHub'a ilk yükleme.
- Bekleyen:
  - 4 arka plan: bg_icecream, bg_macaron, bg_donut, bg_hardcandy (.webp, assets/ui).
    Promptları verildi; gelene kadar bu temalar varsayılan dükkân arka planını kullanır.
- Yapılmadı: oyun ortasında kayıt, Android dışa aktarımı, zorluk eğrisi (isteğe bağlı).
- Açık sorular:
  - Oyunun adı "Jöle Blok" kalacak mı?
  - Kullanılmayan jelly_block.glb ve assets/models içindeki 3 zip silinsin mi?
