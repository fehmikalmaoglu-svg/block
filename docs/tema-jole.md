# Tema: Şeker Jöle (varsayılan tema)

## Kararlar
- Biçim: pahlı (kenarları eğimli kesilmiş) küp
- Yüzey: yarı saydam, parlak jöle, üstte ışık yansıması
- Animasyon karakteri: esnek ve zıplayan (squash & stretch)
- Renk sayısı: 7
- Arka plan: şeker dükkanı
- Tema sistemi: ileride başka temalar eklenecek. Aynı model iskeleti kullanılacak, yalnızca malzeme ve renk değişecek.

## Palet (meyve renkleri)
| Ad | Hex | Kullanım |
|---|---|---|
| Çilek | #E8334A | blok |
| Portakal | #FF8A1F | blok |
| Limon | #FFD23F | blok |
| Elma | #7ED957 | blok |
| Nane | #2EC4B6 | blok |
| Yaban mersini | #3A6FF2 | blok |
| Üzüm | #9B4DDB | blok |
| Ahşap tepsi | #8B5A3C | tahta çerçeve |
| Boş hücre | #F3E3D3 | ızgara hücresi |
| Krem | #FFF6EC | arayüz zemini |

## Teknik kurallar (her 3D prompta eklenir)
- Format: glTF binary (.glb), Godot 4.7'ye aktarılacak
- Boyut: dosya başına en fazla 200 KB
- Ölçü: blok 1×1×1 birim, orijin tam merkezde, Y ekseni yukarı
- Doku yok ya da en fazla 256×256. Renk malzemeden veya vertex color'dan gelir.
- Renk oyunda değiştirileceği için tek bir temel model yapılır, 7 kopya yapılmaz.

## Prompt sırası
1. Temel jöle blok + animasyonları (.glb)
2. Ahşap şeker tepsisi / oyun tahtası çerçevesi (.glb)
3. Boş hücre karosu (.glb)
4. Şeker dükkanı arka planı (2D, 1080×1920 PNG/WebP)
5. Arayüz: skor paneli, taç/rekor ikonu, ayarlar ikonu, düğmeler (SVG)
6. Efekt parçacıkları: şeker kırıntısı, parıltı, kombo yazısı (PNG sprite)
7. Oyun sonu paneli (SVG)

## Sahne yerleşimi (tüm modeller buna uyar)
- Tahta XZ düzleminde yatar, kamera üstten hafif eğik bakar.
- Tahtanın iç tabanı tam 8×8 birim, üst yüzü y = 0. Orijin, iç alanın merkezinde.
- Hücre (x, z) merkezi: (x − 3,5, z − 3,5).
- Boş hücre karosu (empty_cell.glb) 0,92×0,92, yüksekliği 0,04: y = 0 ile 0,04 arası.
- Bloklar karonun üstüne oturur: blok merkezi y = 0,54.

## Ekran düzeni (1080×1920 dikey)
| Bölge | Piksel (y) | İçerik |
|---|---|---|
| Üst güvenli alan | 0–120 | çentik/durum çubuğu; boş |
| HUD | 120–460 | sol üst rekor, sağ üst ayarlar, ortada büyük skor |
| Tahta | 460–1400 | 3D tepsi (yaklaşık 960 px genişlik) |
| Parça tezgahı | 1400–1800 | 3 parçanın durduğu ahşap tezgah |
| Alt güvenli alan | 1800–1920 | boş |

## Arayüz dosyaları (assets/ui, SVG)
Yazılar SVG'ye gömülmez; Godot'ta yazı tipiyle yazılır (çeviri ve skor için).
Yazı tipi: Rubik (Google Fonts, OFL lisansı), `assets/fonts/Rubik-Variable.ttf`, değişken ağırlık 300–900. Latin + Türkçe karakterlere küçültüldü (118 KB). Skor 800, düğmeler 700, metin 600 ağırlıkta; beyaz yazı + kakao (#4A2C20) kontur.
Not: Fredoka'da ğ/Ş/İ olmadığı için elendi.
| Dosya | Boyut | 9-slice kenar | Kullanım |
|---|---|---|---|
| score_badge.svg | 640×220 | — | büyük skorun arkası |
| best_pill.svg | 320×88 | 44 | rekor kapsülü |
| icon_best.svg | 96×96 | — | rekor ikonu (altın lolipop kupa) |
| icon_settings.svg | 96×96 | — | ayarlar (kurabiye çark) |
| icon_pause / restart / home / close.svg | 96×96 | — | menü ikonları |
| icon_sound_on / sound_off / music_on / music_off / vibration.svg | 96×96 | — | ayar ikonları |
| button_primary.svg / _pressed.svg | 480×140 | 56 | ana düğme (çilek) |
| button_secondary.svg / _pressed.svg | 480×140 | 56 | ikincil düğme (nane) |
| button_round.svg / _pressed.svg | 128×128 | — | ikonların yuvarlak zemini |
| panel.svg | 900×1000 | 104 (sol alttaki serpinti 96 sınırına değiyor) | ayarlar ve diğer paneller |

## Efekt dosyaları (assets/fx, PNG)
Beyaz/gri olanlar oyunda blok rengine boyanır. Kombo yazısı görsel değildir; Rubik ile yazılır ve animasyonu kodda yapılır.
| Dosya | Boyut | Kare | Boyanır mı | Kullanım |
|---|---|---|---|---|
| fx_jelly_chunk.png | 256×64 | 4 × 64 | evet | silinen bloktan saçılan jöle parçaları |
| fx_droplet.png | 128×32 | 4 × 32 | evet | küçük jöle damlacıkları |
| fx_sparkle.png | 64×64 | 1 | evet | parıltı yıldızı |
| fx_ring.png | 256×256 | 1 | evet | silmede yayılan şok halkası |
| fx_sprinkles.png | 256×64 | 4 × 64 | hayır | renkli şeker serpintisi (kombo, rekor) |
| fx_combo_burst.png | 512×512 | 1 | hayır | kombo yazısının arkasındaki patlama |
| fx_soft_glow | — | — | — | kodda üretilir (GradientTexture2D), dosya yok |

## Oyun sonu ekranı (assets/ui, SVG)
Gövde olarak panel.svg, düğme olarak button_primary/secondary + ikonlar kullanılır. Arka plan karartması ve panelin düşüp sekmesi kodda yapılır.
| Dosya | Boyut | 9-slice kenar | Kullanım |
|---|---|---|---|
| gameover_ribbon.svg | 800×200 | — | panelin tepesindeki başlık kurdelesi ("Oyun Bitti") |
| score_slot.svg | 640×140 | 48 | panelde skorun yazıldığı gömme yuva |
| new_record_badge.svg | 360×140 | — | rekor kırılınca çıkan rozet ("Yeni Rekor!") |
| gameover_jar.svg | 420×320 | — | devrilmiş şeker kavanozu, saçılmış jöle küpler |

## Boş hücre animasyonları (empty_cell.glb)
Renk değişimi (önizleme, silinecek satır vurgusu) kodda malzemeyle yapılır; animasyonlar yalnızca hareket içindir.
| Ad | Süre | Döngü | Ne zaman |
|---|---|---|---|
| idle | 1.0 sn | evet | durağan |
| highlight | 0.8 sn | evet | parça bu hücrenin üstünde sürüklenirken nabız atar |
| flash | 0.3 sn | hayır | satır/sütun silinirken hücre "pıt" diye sekip yerine oturur |

## Tahta animasyonları (candy_tray.glb)
Not: Animasyonlar "CandyTray" mesh düğümünü hareket ettirir. Blokların tahtayla birlikte zıplaması için bloklar bu düğümün altına eklenir. idle döngüsü kodda açılır (glTF döngü bilgisi taşımıyor).

| Ad | Süre | Döngü | Ne zaman |
|---|---|---|---|
| idle | 4.0 sn | evet | neredeyse durağan; çok hafif parıltı/nefes |
| combo | 0.4 sn | hayır | çoklu silmede tahta hafifçe zıplar |
| game_over | 0.6 sn | hayır | oyun bitince tahta sarsılıp hafif çöker |

## Blok animasyon adları (kodda bu isimlerle çağrılır)
| Ad | Süre | Döngü | Ne zaman |
|---|---|---|---|
| idle | 2.0 sn | evet | tahtada dururken hafif jöle salınımı |
| spawn | 0.3 sn | hayır | tepsiye yeni parça gelince "pop" ile belirir |
| pickup | 0.2 sn | hayır | parmakla tutulunca hafif büyür ve esner |
| place | 0.35 sn | hayır | tahtaya bırakılınca squash & stretch zıplama |
| invalid | 0.3 sn | hayır | geçersiz yere bırakılınca sağa sola titrer |
| clear | 0.4 sn | hayır | satır silinince şişer ve patlayıp kaybolur |
