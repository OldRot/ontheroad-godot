# OT — Off-Road Driving Prototype

![Godot 4.7](https://img.shields.io/badge/Godot-4.7-blue) ![GDScript](https://img.shields.io/badge/GDScript-typed-478cbf) ![Status](https://img.shields.io/badge/status-prototype-orange) ![License](https://img.shields.io/badge/license-MIT-green)

Ağır, hafifçe kayan bir SUV'un; inanılır süspansiyon, çekiş kaybı ve arazi farklarıyla keşif odaklı sürüşte tatmin edici olup olmadığını ölçmek için geliştirilmiş bir Godot sürüş prototipi.

> **Prototip sorusu:** "Ağır ve hafifçe kayan bir SUV; süspansiyon, çekiş ve arazi farkları okunaklı olduğunda keşif hissini taşır mı?"
> Karar (keep/kill/retune) oyuncu testinden verilecektir — bkz. [`BRIEF.md`](BRIEF.md).

![Ana menü](docs/main-menu.jpg)

## Öne çıkanlar

- **Araç fiziği laboratuvarı** — Kontrollü test parkuru ve canlı telemetri: hız, vites, RPM, yüzey, dört tekerleğin temas/grip/kayma değerleri, yük transferi, viraj maliyeti ve tur süresi
- **Sahne bağımsız araç modeli** — 6 ileri otomatik/manuel şanzıman (RPM eşikli, histerezisli), motor tork eğrisi, çekiş kontrolü, ABS, diferansiyel kilidi, 4WD/2WD, yakıt tüketimi, hasar ve motor sıcaklığı
- **Lastik simülasyonu** — Yüzeye göre grip, basınç, kat edilen mesafeye göre aşınma, kayma oranı, sıcaklık, çamur birikimi ve bağımsız patlaklar
- **Islak ve karlı tutuş** — Yağmur asfaltta tutuşu en çok düşürür, kar her yüzeyde tutuşu daha da azaltır; ıslaklık ve kar lastik modeline anlık yansır
- **Motor ısısı ve yakıt** — Motor yüke göre ısınır; aşırı ısıda güç düşer ve motor hasarı artar. Yakıt biterse motor durur, yakıt eklenince çalışır
- **Yokuş desteği ve motor freni** — Gaz bırakılınca araç yokuşta kaymadan durur; hareketliyken motor freni hafif yavaşlatır
- **Sürüş uyarıları** — HUD; yakıt azaldığında, motor aşırı ısındığında, hasar arttığında, lastik patladığında ve servis noktasına yaklaşınca uyarı gösterir
- **Dört yüzey:** asfalt / çim / çamur / kaya — her biri farklı tutuş, yuvarlanma direnci ve çamur oranıyla
- **Açık dünya** — 10 km x 10 km (100 km²) kesintisiz arazi: sık ormanlar, patikalar, dağ sıraları, yollar, gölet ve kamp/istasyon servis noktaları; görev/hedef sistemi yok, serbest sürüş
- **Dinamik hava ve gün döngüsü** — Güneş, yağmur, kar, fırtına, sis ve şimşek; yağmurda çalışan ön cam silecekleri, gece/gündüz geçişi zemin ıslaklığını ve tutuşu etkiler
- **Tekerlek tozu ve spreyi** — Her tekerleğin arkasında yüzeye ve kaymaya bağlı toz/çamur püskürtmesi; ıslak zeminde su spreyine dönüşür
- **1. şahıs kokpit kamerası (C)** — Dönen direksiyon simidi, torpido ve dikiz aynasıyla sürücü gözünden bakış
- **Canlı kapılar** — İki yan kapı + üstten açılır bagaj; yedek lastik bagaj kapağıyla birlikte hareket eder
- **Dokuz ağaç türü** — Çam, ladin, köknar, huş, meşe, söğüt, servi, palmiye ve kuru ağaç; her tür kodla üretilen ayrı bir silüet, gövdelerde kabuk / yapraklarda renk geçişi
- **Sık ormanlar** — Dokuz tür, tür başına tek `MultiMesh` ile çizilir (tüm orman 9 çizim çağrısı). Ağaçlar sürücüyü izler: 500 m yarıçap içinde yeniden kurulur, yakındaki gövdeler çarpışma alır
- **Grafik geçişi** — Gradyan gökyüzü shader'ı (gün doğumu/batımı bandı, sürüklenen bulutlar, gece yıldızları), yüzeye göre kabartma (_bump_) üreten zemin shader'ı, hareketli gölet suyu, ACES ton eşleme, bloom ve ekran renk derecelendirmesi
- **Güneş ve ışık hüzmeleri** — Güneş gün döngüsünde gökyüzünde geziyor (düşük sabah/akşam güneşi, uzun gölgeler); ekran shader'ı güneşe doğru ışık hüzmeleri (god rays) çiziyor
- **Prosedürel sesler** — Kodda üretilen motor, zemin, kayma ve çarpma sesleri (ses dosyası yok)
- **Ana menü** — Animasyonlu gün batımı arka planı, dikey oyun menüsü, yardım ve ayarlar (ses + kamera uzaklığı kalıcı kaydedilir)

## Ekran görüntüleri

| Laboratuvar telemetrisi | Kokpit (1. şahıs) |
|---|---|
| ![Laboratuvar](docs/vehicle-lab.jpg) | ![Kokpit](docs/cockpit.jpg) |

| Açık dünya | Kapılar açık |
|---|---|
| ![Açık dünya](docs/open-world.jpg) | ![Kapılar](docs/doors-open.jpg) |

| Bagaj açık | Vitrin / ana menü |
|---|---|
| ![Bagaj](docs/trunk-open.jpg) | ![Ana menü](docs/main-menu.jpg) |

## Kontroller

| Tuş | İşlev |
|---|---|
| `W / ↑` `S / ↓` | İleri / Fren-Geri |
| `A / D` | Direksiyon |
| `Fare` | Kamera (sürüşte bakış, yaya modunda etraf) |
| `C` | Kokpit (1. şahıs) kamerası aç/kapat |
| `Space` | El freni |
| `E` | Araca bin/in, kapı aç/kapat |
| `X` | 4WD / 2WD |
| `L` | Diferansiyel kilidi |
| `T` | Çekiş kontrolü |
| `B` | ABS |
| `K` | Sabit hız (cruise) |
| `J` | Farlar |
| `G` | Otomatik / Manuel vites |
| `Q / Z` | Vites küçült / büyüt |
| `V` | Hava durumu (açık dünyada) |
| `H` | Onarım |
| `F` | Yakıt ekle |
| `R` | Aracı sıfırla |

## Başlarken

Gereksinim: **Godot 4.7.x** (bu proje 4.7.2 ile geliştirildi, GL Compatibility renderer).

1. Bu repoyu klonlayın
2. Godot editöründe `project.godot` dosyasını açın
3. Projeyi çalıştırın — varsayılan sahne ana menüdür; menüden laboratuvara veya açık dünyaya geçebilirsiniz

Komut satırından (headless) smoke test:

```powershell
& "Godot_v4.7.2-stable_win64_console.exe" --headless --path . --quit-after 600
```

## Dışa aktarma (Export)

`export_presets.cfg` Windows Desktop ve Android preset'lerini içerir; test/araç script'leri pakete dahil edilmez.

```powershell
# Windows (şablonlar kuruluysa)
& "Godot_v4.7.2-stable_win64_console.exe" --headless --path . --export-release "Windows Desktop" "build/windows/OT.exe"
```

Doğrulanmış Windows çıktısı (2026-12-14): `OT.exe` (~104 MB) + `OT.pck` (~2,8 MB). Android preset'i arm64 hedefler; APK derlemesi ayrıca Gradle gerektirir (ilk kurulumda iner).

## Testler

Üç bağımsız headless koşucu, toplam **345 assertion** (exit code 0):

```powershell
& "Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/test_vehicle_dynamics.gd
& "Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/test_open_world.gd
& "Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/test_runner.gd
```

Sonuçlar: VehicleDynamics 54/54 • OpenWorld 29/29 • Entegrasyon 262/262.

## Mimari

```
scenes/            main_menu (varsayılan), vehicle_lab, rock
scripts/
  vehicle_dynamics.gd   Sahne bağımsız çekiş/şanzıman/hasar modeli
  wheel_state.gd        Lastik durumu (basınç, aşınma, ısı, çamur, patlak)
  surface_profile.gd    Yüzey profilleri (grip, direnç, çamur, fizik sürtmesi)
  suv.gd                VehicleBody3D adaptörü + kokpit kamerası + prosedürel ses
  chase_camera.gd       Takip kamerası (hızla açılan FOV + mesafe)
  player_character.gd   Yaya modu, araca binme/inme, 1. şahıs yaya kamerası
  open_world_*.gd       Açık dünya arazisi, harita, denetleyici
  tree_species.gd       Dokuz ağaç türünün prosedürel mesh'leri
  forest_stream.gd      Sürücüyü izleyen sık orman (tür başına MultiMesh)
  screen_grade.gd       Ekran renk derecelendirmesi ve güneş hüzmeleri
  exploration_system.gd (kütüphane modeli; oyunda hedef sistemi yok)
  weather_system.gd     Hava durumu, şimşek, yağış, sis, gün döngüsü
  vehicle_doors.gd      Kapı menteşe/animasyon sistemi (5 panel)
  vehicle_asset_visual.gd  GLB gövde/teker görselleri + kir/çamur shader'ları
  speedometer.gd        Modern gösterge paneli (hız halkası + RPM yayı)
  hud.gd / vehicle_lab_hud.gd / minimap.gd / ui_theme.gd   Arayüz
  game_settings.gd      Kalıcı ayarlar (ses, grafik, kamera; user://ot_settings.cfg)
shaders/           terrain_weather, sky_weather, water_weather, tree_weather,
                   vehicle_dirty, tire_mud, post_grade (ekran derecelendirmesi)
assets/vehicle/    Blender ile üretilmiş GLB gövde (yüksek + LOD) ve teker
tools/             Blender üretim script'i (build_offroad_vehicle.py)
tests/             Headless testler ve görsel capture script'leri
```

Tasarım ilkesi: Godot'un `VehicleBody3D` çözücüsü otoritedir; özel lastik modeli yoktur. Araç modeli sahneden bağımsız, deterministik ve birim testlerle doğrulanabilir şekilde yazılmıştır. Yüzey tutuşu, yük transferi ve viraj talebine göre teker sürtmesi fizik adımında şekillendirilir.

## Asset üretimi

Araç, Blender 5.3 üzerinde prosedürel olarak üretilir (kaynak: `tools/source_art/offroad_suv.blend`):

```powershell
& "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --python tools/build_offroad_vehicle.py -- --out assets/vehicle --mode pbr --skip-render
```

`--skip-render` olmadan aynı komut `tools/renders/` altına 4 açıdan PBR render da üretir.

## Yol haritası

- [ ] Oyuncu playtest'i ile keep/kill/retune kararı (`BRIEF.md`) — kontrol listesi: [`plan/playtest-10.md`](plan/playtest-10.md)
- [ ] Kokpit iç mekân detayları (gösterge paneli, iç ayna yansıması)
- [x] Export preset'leri (Windows doğrulandı, Android hazır) ve mobil dokunmatik kontroller
- [ ] Açık dünyaya ek içerik (rotalar, hava çeşitliliği)

## Lisans

Kod ve üretilen asset'ler [MIT Lisansı](LICENSE) ile lisanslanmıştır.
