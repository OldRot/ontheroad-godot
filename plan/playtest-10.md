# Hedef 10 — Oyuncu Playtest Kontrol Listesi

Amaç: BRIEF'teki keep / kill / retune kararını, eğitilmemiş tek bir sürücü oturumundan çıkarmak.
Süre: 10–15 dakika. Yer: ana menü → **Araç Laboratuvarı**.
Kural: Test eden kişiye tuşları önceden anlatma; yardım menüsünü kendisi bulsun.

## Hazırlık

- [ ] Oyun `build/windows/OT.exe` ile açıldı (editör değil).
- [ ] Ses açık, kamera varsayılan takip kamerası.
- [ ] Test eden kişiye sadece şu söylenir: "Bu bir sürüş prototipi. 10 dakika dene, sonra ne hissettiğini anlat."

## Oturum adımları

1. Menü
   - [ ] Menü tek bakışta anlaşıldı; hangi seçeneğin ne yaptığı sorulmadan bulundu.
   - [ ] Arka plan akıcı; menüde takılma veya eksik yazı yok.
2. İlk sürüş
   - [ ] Araç gaz verince ağır ama tepkisiz değil.
   - [ ] Hızlanma, fren ve dönüş hissi ilk 1 dakikada öğrenildi.
3. Ağırlık ve süspansiyon
   - [ ] Sert frende öne yığılma takip kamerasından görülüyor.
   - [ ] Virajda gövde yatması okunuyor, araç kontrolsüz savrulmuyor.
4. Zemin farkı
   - [ ] Asfalt, çim, çamur ve kaya arasındaki tutuş farkı fark edildi (soru: "Nerede daha çok kaydı?").
   - [ ] Kayma her zaman zemin ve hızla açıklanabiliyor; sebepsiz savrulma yok.
5. Toparlanma
   - [ ] Takla veya sıkışma sonrası `R` ile toparlanma bulundu ve işe yaradı.
   - [ ] Yakıt/onarım servis noktası gerektiğinde bulundu (yardım menüsünden).
6. Tekrar isteği
   - [ ] Test eden kişi kendi isteğiyle ikinci tur attı.
   - [ ] İkinci turda süre veya çizgi iyileştirmeye çalıştı.

## Kayıt (doldurulacak)

| Alan | Değer |
|---|---|
| Tarih / kişi | |
| Önceki sürüş oyunu deneyimi | yok / az / çok |
| Menü anlaşıldı mı | evet / hayır |
| Ağırlık hissi (1–5) | |
| Zemin farkı okundu mu | evet / kısmen / hayır |
| Sebepsiz kararsızlık görüldü mü | hayır / yer: |
| Kendi isteğiyle tekrar sürdü mü | evet / hayır |
| En rahatsız eden tek şey | |

## Karar

- [ ] **KEEP** — Dört KEEP IF maddesi de işaretlendi; oynanış hissi test eden kişiyi tekrar sürmeye çekti.
- [ ] **RETUNE** — Bir veya iki madde zayıf; hangi parametre değişecek not edildi (tutuş, süspansiyon, direksiyon, hız).
- [ ] **KILL** — KILL IF maddelerinden biri gerçekleşti; neden yazıldı.

Sonucu `BRIEF.md` içindeki `RESULT` satırına yaz.
