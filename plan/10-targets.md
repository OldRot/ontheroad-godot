# OT Prototype — 10 Hedef

Kural: Oyuncuya dönük yüzey (menü, HUD) olabildiğince sade ve temizdir.
Motor, lastik, telemetri gibi **derin detaylar yalnızca laboratuvara / admin görünümüne** aittir.

| # | Hedef | Kapsam | Durum |
|---|-------|--------|-------|
| 1 | Ana menü: el yapımı, animasyonlu 2B arka plan (gün batımı, paralaks dağlar, toz, kuşlar) — oyun sahnesi kullanılmaz | Menü / Grafik | Bu tur |
| 2 | Grafik: boya fresnel + metal parıltı shader iyileştirmesi | Grafik | Bu tur |
| 3 | Grafik: sinematik laboratuvar ışığı (filmic ton, sis, yumuşak gölge) | Grafik | Bu tur |
| 4 | Grafik: zeminde çim tutamları ve doğal dağılım (lab + açık dünya) | Grafik | Bu tur |
| 5 | Mekanik: Sabit hız (cruise control, K) — detay HUD'da yalnızca göstergede | Mekanik | Bu tur |
| 6 | Mekanik: Farlar (J) — gerçek spot ışıklar, gece/tünel kullanımı | Mekanik | Bu tur |
| 7 | 1. şahıs kokpit kamerası + dönen direksiyon (önceki tur; bu tur kamera geçişi yumuşatıldı) | Mekanik / Kamera | ✅ |
| 8 | Servis noktaları: kamp + istasyonda yakıt/onarım (önceki tur) | Mekanik | ✅ |
| 9 | Dokunmatik sürüş kontrolleri (önceki tur) | Kontrol | ✅ |
| 10 | Oyuncu testi ile keep/kill kararı (BRIEF) + export preset'leri | Doğrulama / Yayın | Kısmen: Windows preset + build doğrulandı (OT.exe 104 MB + OT.pck 2,8 MB, 2026-12-14); playtest kontrol listesi hazır (`plan/playtest-10.md`), oturum insan bekliyor; Android preset'i hazır, APK için Gradle indirmesi gerekir (>10 MB sınırı) |

## Bu turun teslimleri (1–6)

- Menü arka planı artık sahne değil, kodla çizilen animasyonlu bir sahne resmi
- Oyuncu menüsü 5 basit seçenekten ibaret; telemetri derinliği laboratuvarda kalır
- Sabit hız ve farlar HUD'da tek göstergede görünür, oyuncuyu boğmaz
