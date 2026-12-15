# Mekanik Geliştirme Uygulama Planı

Bu liste prototipte uygulanmış geliştirme maddelerini tek kaynakta gösterir.

## 10 Teker Geliştirmesi

1. [x] Zemin tipini her teker için bağımsız algılama.
2. [x] Asfalt, çim, çamur ve kaya yüzeylerine göre tutuş hesaplama.
3. [x] Basınç değerini tutuş ve patlak durumuna bağlama.
4. [x] Kat edilen mesafeye göre lastik aşınması.
5. [x] Kayma oranını RPM ve skid bilgisiyle hesaplama.
6. [x] Lastik sıcaklığı üretme ve soğutma.
7. [x] Çamur birikimi ve çamur kaynaklı tutuş kaybı.
8. [x] Bağımsız lastik patlaması ve basınç kaybı.
9. [x] Yüzeye göre yuvarlanma direnci.
10. [x] Lastik onarımı, temizliği ve görsel çamur kaplaması.
11. [x] Islak zemin ve kar tutuş kaybı (yüzeye göre katsayı).

## 20 Araba Geliştirmesi

1. [x] 4×4 ve 2WD çekiş modu.
2. [x] Açık/kilitli diferansiyel modu.
3. [x] Çekiş kontrol sistemi.
4. [x] Hıza bağlı direksiyon azalması.
5. [x] Direksiyon yumuşatma ve dönüş hızı.
6. [x] ABS modu ve kilitlenmeyi azaltma.
7. [x] Ön/arka fren kuvveti dağılımı.
8. [x] Arka aksa kademeli el freni.
9. [x] Yüzeye göre süspansiyon sertliği.
10. [x] Motor tork eğrisi ve hasar kaybı.
11. [x] Altı ileri vitesli otomatik şanzıman.
12. [x] Manuel şanzıman ve Q/Z vites değişimi.
13. [x] Geri vites ve ileri/geri hız koruması.
14. [x] Yakıt sistemi ve tüketim.
15. [x] Yakıt ikmali.
16. [x] Çarpma hasarı ve motor hasarı.
17. [x] Araç onarımı.
18. [x] Kilometre sayacı ve tur mesafesi.
19. [x] HUD telemetri göstergeleri.
20. [x] Prosedürel motor, zemin, kayma ve çarpma sesleri.
21. [x] Motor ısı modeli: yüke bağlı ısınma, aşırı ısıda güç kaybı ve motor hasarı.
22. [x] Yakıt bitince motor durması; yakıt eklenince yeniden çalışması.
23. [x] Yokuş desteği: gaz yokken aracın kaymadan durması.
24. [x] Motor freni: gaz bırakılınca hıza bağlı hafif yavaşlama.
25. [x] Sürüş uyarıları: yakıt, motor ısısı, hasar, patlak lastik ve servis noktası.

## Kontroller

- `W / ↑`: İleri
- `S / ↓`: Fren / Geri
- `A / D`: Direksiyon
- `Space`: El freni
- `X`: 4WD / 2WD
- `L`: Diferansiyel kilidi
- `T`: Çekiş kontrolü
- `B`: ABS
- `K`: Sabit hız (cruise)
- `J`: Farlar
- `G`: Otomatik / manuel şanzıman
- `Q / Z`: Vites küçült / büyüt
- `H`: Onar
- `F`: Yakıt ekle
- `R`: Araç sıfırla (tam toparlanma)

## Mimari

- `vehicle_dynamics.gd`: Sahne ağacından bağımsız motor, vites, yakıt, hasar ve çekiş modeli.
- `surface_profile.gd`: Yol, çim, çamur ve kaya yüzeylerinin tek profil kaynağı.
- `suv.gd`: Godot fizik düğümlerine model komutlarını uygulayan adaptör.
- `main.tscn`: Çalışma zamanında düğüm kurmak yerine açık sahne ağacı.
