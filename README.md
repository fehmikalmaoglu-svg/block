# Jöle Blok

8×8 ızgaralı blok bulmaca oyunu. Godot 4.7, dikey ekran (1080×1920), mobil renderer.
Parçaları tezgahtan tahtaya sürükle; dolan satır ve sütunlar silinir. Hiçbir parça sığmazsa oyun biter.

Bloklar yüzlü, karakterli şeker küplerdir. Seri her 10'a ulaşınca tema oyun içinde değişir:
Jöle → Kurabiye → Marshmallow → Çikolata → Gummy → Dondurma → Makaron → Donut → Akide → (baştan).

## Çalıştırma
Godot 4.7 ile `project.godot` dosyasını aç ve F5'e bas. Fare dokunmayı taklit eder.
Geliştirme sürümünde **T** tuşu sıradaki temaya geçer.

## Bilgisayara kurma (Windows)
```
powershell -ExecutionPolicy Bypass -File tests/tools/install_windows.ps1
```
Oyunu `build/windows/JoleBlok.exe` olarak dışa aktarır (tek dosya), `%LOCALAPPDATA%\Programs\Jole Blok`
altına kopyalar, Masaüstü ve Başlat menüsüne "Jöle Blok" kısayolu ekler. Yönetici izni gerekmez.
Oyunu güncellemek için aynı komutu yeniden çalıştırın; kaldırmak için `-Uninstall` ekleyin.
Godot 4.7.2 Windows dışa aktarma şablonları kurulu olmalı.

Başkalarına verilecek kurulum programı (`build/JoleBlok-Kurulum.exe`, ~39 MB):
```
powershell -ExecutionPolicy Bypass -File tests/tools/installer/build_installer.ps1
```
Oyunu dışa aktarır, sıkıştırıp `tests/tools/installer/Kurulum.cs` ile tek exe'ye gömer (Windows'taki .NET
derleyicisi yeterli). Kurulum yönetici izni istemez, kısayolları ekler ve Ayarlar > Uygulamalar'dan kaldırılabilir.
Hazır kurulum dosyası GitHub'da **Releases** sayfasındadır.

## Testler
```
godot --headless --path . -s tests/run_tests.gd     # mantık: tahta, silme, puan, şekiller, dağıtım kuralları
godot --headless --path . -s tests/smoke_test.gd    # oyunun tamamı: sürükle-bırak, otomatik oyun, menüler, sesler
godot --path . -s tests/screenshot.gd -- <klasör>   # pencerede açıp her temanın ekran görüntüsünü alır
```
Testler kayıt dosyasına dokunmaz (`SaveData.enabled = false`).

Araçlar (`tests/tools/`):
| Araç | Ne yapar |
|---|---|
| `sim.gd -- [oyun] [iyi\|sıradan] [yeni\|eski]` | Otomatik oyuncuyla yüzlerce oyun oynatıp dağıtım dengesini ölçer |
| `cube_render.gd -- <tema_id> <png>` | Bir temanın küpünü 7 renkte ve 7 ifadede çizer |
| `text_center.gd -- <png>` | Yazıların kutularında ortalı olup olmadığını ölçer |
| `make_audio.py <klasör>` | Bütün ses efektlerini ve müziği sentezler (numpy, scipy, ffmpeg) |
| `cube_glb.py check <glb>` | Gelen küp modelini sözleşmeye göre denetler (düğüm, malzeme, boyut, animasyon) |
| `make_icon.gd -- <png>` + `make_ico.py <png> <ico> [png]` | Uygulama simgesini jöle küpünden çizer |
| `install_windows.ps1` | Windows'a kurar (yukarıya bakın) |
| `cube_glb.py fix <gelen> <hedef>` | Sıfır ölçekleri 0.001 yapar (Godot "Basis must be normalized" hatası vermesin) |

Proje notları ve çalışma düzeni: [beyin.md](beyin.md).

## Yapı
| Dosya | Görev |
|---|---|
| `scripts/board_model.gd` | Tahta mantığı ve puanlama (görselden bağımsız) |
| `scripts/piece_shapes.gd` | 37 parça varyasyonu ve tahtaya göre adil dağıtım |
| `scripts/main.gd` | 3D dünya, kamera, sürükle-bırak, yerleştirme, silme, tema geçişi, oyun sonu |
| `scripts/cube.gd` | Tek küp: renk, önizleme, yüz ifadeleri ve animasyonlar |
| `scripts/themes.gd` | 9 temanın modeli, paleti, tahta renkleri ve arka planı |
| `scripts/game_ui.gd` | HUD, kombo rozeti, uçan yazılar, ana menü, duraklat ve oyun sonu |
| `scripts/game_fx.gd` | Parçacıklar, şok halkası, serpinti |
| `scripts/sound.gd` | Ses efektleri ve müzik, Müzik / SFX kanalları |
| `scripts/save_data.gd` | Rekor ve ayarlar (`user://save.cfg`) |
| `docs/temalar.md` | Küp sözleşmesi (düğüm, malzeme, animasyon adları) ve tema paletleri |

## Parça dağıtımı
- Her parça geldiği anda tahtaya tek başına sığar; elin üç parçası da bir sırayla konabilir.
- Satır tamamlayan ya da boşluğa tam oturan şekiller daha sık gelir.
- Tahta doldukça ve uzun süre silme yapılmadıkça "kurtarıcı" parça olasılığı artar.
- İlk iki elde dev parça gelmez; elde aynı şekil iki kez olmaz.

## Puanlama
- Yerleştirilen her hücre: +1
- Silinen çizgiler: 1 → 10, 2 → 30, 3 → 60 (10 × n(n+1)/2)
- Seri: art arda silmelerde çizgi başına +10 × (seri − 1). Silmeden 3 hamle geçerse seri sıfırlanır.
- Tahta tamamen boşalırsa: +300

## Henüz yok
Yarım kalan oyunu kaydetme, Android dışa aktarımı.
