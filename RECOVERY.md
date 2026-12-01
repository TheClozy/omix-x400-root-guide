# Omix X400 Kurtarma (Unbrick & Bootloop) Rehberi

Telefonunuz yanlış bir dosya yüklemesi sonrası **bootloop**'a (sürekli Omix logosunda açılıp kapanma) veya **siyah ekrana** (örneğin `splloader` silinmesi ya da `adb reboot autodloader` sonrası `VID_1782&PID_4D00` modunda kalma) düştüyse bu rehberi kullanabilirsiniz.

> [!NOTE]
> USB kablosunu taktığınızda Windows bağlantı sesi çıkarıyor veya Aygıt Yöneticisi'nde `VID_1782&PID_4D00` görünüyorsa, işlemci büyük olasılıkla çalışıyordur ve cihaz yalnızca Download/BROM modundadır; bu durumda yazılımla kurtarma çoğunlukla mümkündür. Bu bir garanti değildir.

> [!WARNING]
> Kurtarma işlemleri bölüm yazar. Yanlış veya başka cihaza ait dosya yazmak durumu kötüleştirebilir. Yalnızca **kendi cihazınızdan aldığınız yedekleri** veya **kendi modelinizin stok ROM'undan** çıkan dosyaları kullanın.

---

## İçindekiler
- [1. Stok .pac Yazılımından Gerekli Dosyaları Çıkarma](#1-stok-pac-yazılımından-gerekli-dosyaları-çıkarma)
- [2. Senaryo A: Bootloop Kurtarma](#2-senaryo-a-bootloop-kurtarma)
- [3. Senaryo B: Siyah Ekran / Silinmiş splloader Kurtarma](#3-senaryo-b-siyah-ekran--silinmiş-splloader-kurtarma)
- [4. Sık Karşılaşılan Hatalar ve Çözümleri](#4-sık-karşılaşılan-hatalar-ve-çözümleri)

---

## 1. Stok .pac Yazılımından Gerekli Dosyaları Çıkarma

`./backup/` yedeğiniz yoksa kendi modelinizin orijinal `.pac` dosyasından, tamamını açmadan yalnızca gereken dosyaları `spd_dump64.zip` içindeki `unpac.exe` ile çıkarabilirsiniz ([spreadtrum_flash Releases](https://github.com/ilyakurdyukov/spreadtrum_flash/releases)):

```powershell
mkdir pac_extract
.\spd_dump64\unpac.exe -d .\pac_extract list .\stok_yazilim.pac
.\spd_dump64\unpac.exe -d .\pac_extract extract .\stok_yazilim.pac fdl1-sign.bin fdl2-sign.bin u-boot-spl-16k-sign.bin boot.img vbmeta-sign.img
```

> [!NOTE]
> Dosya adları ROM sürümüne göre farklı olabilir; `list` çıktısına göre adları düzeltin. `unpac.exe` parametreleri sürümler arasında değişirse argümansız çalıştırıp kullanım metnine bakın.

> [!IMPORTANT]
> Tüm `spd_dump` işlemlerinde **Omix X400'ün kendi** `fdl1-sign.bin` (taban `0x5500`) ve `fdl2-sign.bin` (taban `0x9efffe00`) dosyalarını kullanın. Başka bir modelin FDL dosyalarını veya o modele ait script'leri çalıştırmayın; pin ayarı farklı olabilir ve cihaza zarar verme riski vardır.

---

## 2. Senaryo A: Bootloop Kurtarma

Telefon sürekli logo gösterip yeniden başlıyorsa, **önce** aracı dinlemeye alın, **sonra** tuşa basın (BootROM, bağlantıyı yalnızca birkaç saniye açık tutar).

1. Script'i başlatın (varsayılan olarak 120 saniye bekler):
   ```powershell
   .\scripts\recover.ps1
   ```
   Yedek yerine `.pac` dosyasından çıkan imajları kullanacaksanız:
   ```powershell
   .\scripts\recover.ps1 -VbmetaImg .\pac_extract\vbmeta-sign.img -BootImg .\pac_extract\boot.img
   ```
2. Araç `Waiting for connection` mesajını verirken:
   1. Telefonun USB kablosunu **çıkarın**.
   2. **Ses Kısma (-)** tuşuna basılı tutarken kabloyu takın.
   3. Araç yazı yazmaya başlayana kadar tuşu **bırakmayın**.
3. Logo döngüsü nedeniyle yakalayamıyorsanız: kabloyu çıkarın, **Güç** tuşuna 15 saniye basılı tutarak cihazı tamamen kapatın, ardından 2. adımı yeniden deneyin.
4. Araç cihazı yakalayınca `vbmeta_a` ve `boot_a` bölümlerini geri yazar ve `reset` gönderir (yaklaşık 20 saniye).

> [!NOTE]
> `recover.ps1` varsayılan olarak `vbmeta_a` ve `boot_a`'yı birlikte yazar. Yalnızca `boot_a` yazmak isterseniz script'te buna karşılık gelen bir seçenek yoktur; script'i düzenlemeniz gerekir. `-SkipBoot` ise tersini yapar (yalnızca `vbmeta_a` yazar).

---

## 3. Senaryo B: Siyah Ekran / Silinmiş splloader Kurtarma

Telefon hiç logo göstermeden siyah ekranda `USB\VID_1782&PID_4D00` olarak bağlanıyor ve `splloader` bölümünün silindiğinden şüpheleniyorsanız `-RestoreSpl` ekleyin:

```powershell
.\scripts\recover.ps1 -RestoreSpl -SplImg .\pac_extract\u-boot-spl-16k-sign.bin
```

> [!TIP]
> Yalnızca `adb reboot autodloader` sonrası siyah ekranda kaldıysanız `splloader` büyük olasılıkla silinmemiştir. USB kablosunu çıkarıp **Güç** tuşuna yaklaşık 15 saniye basılı tutmak cihazı normal şekilde açabilir.

---

## 4. Sık Karşılaşılan Hatalar ve Çözümleri

| Hata / Belirti | Olası neden | Çözüm |
|---|---|---|
| `USB\VID_0000&PID_0002` (*Bilinmeyen USB Aygıtı / Aygıt Tanımlayıcısı İsteği Başarısız Oldu*) | Uzun bootloop sonrası pil voltajının çok düşmesi veya kablo/port sorunu. | Telefonu USB'den çıkarıp **15–20 dakika duvar şarjına** takın, sonra farklı bir veri kablosu / USB portu ile deneyin. |
| `usb_recv failed : LIBUSB_ERROR_PIPE` | O USB portundaki `VID_1782&PID_4D00` aygıtına `libusbK` sürücüsü atanmış olması. | [Zadig](https://zadig.akeo.ie/) ile sürücüyü **`libusb-win32`** yapın veya daha önce `libusb-win32` kurduğunuz USB portunu kullanın. |
| `bad checksum` veya `ver expected` | FDL1/FDL2 yüklenirken kablo oynaması veya önceki oturumun RAM'de takılı kalması. | Kabloyu çıkarın, **Güç** tuşuna 15 sn basarak sıfırlayın, `recover.ps1` açıkken **Ses Kısma (-)** ile yeniden bağlayın. |
| `operation is not confirmed` | `spd_dump`, `write_part` için `yes` onayı bekler; onay satırı alınamadı. | Script'i PowerShell'den (ISE değil) çalıştırın. Komutu elle çalıştırıyorsanız istendiğinde `yes` yazıp Enter'a basın. |
| `FDL2: incompatible partition` | FDL2'nin sabit döndürdüğü hata kodu (spreadtrum_flash belgelerine göre). Resmi araçlar bu durumda repartition ister. | Bölüm adı ve boyutlarını `partitions.xml` ile karşılaştırın. Emin değilseniz devam etmeyin. |
| `fastboot flash` komutu `Fetching super (offset=0, size=100000)` aşamasında donuyor | Yeni `platform-tools` (v35 ve üstü) bu cihazda takılıyor (gözlem). | **Google `platform-tools` r33.0.3** kullanın. |
| `Writing 'vbmeta_a' FAILED (Status read failed (Too many links))` | Bootloader fastboot modu bazı bölümlere doğrudan yazmayı reddediyor (gözlem). | `adb reboot fastboot` ile **`fastbootd`** moduna geçin. (APatch için zaten `vbmeta_a`'ya dokunmamanız önerilir.) |
| `fastbootd` modunda sarı ünlemli `Unisoc Phone` (`VID_1782&PID_4EE0`) | Windows sürücüsü atanmamış. | Aygıt Yöneticisi → sağ tık → Sürücüyü güncelleştir → Bilgisayarımdaki listeden seç → **Android Bootloader&ADB Interface**. |
| `fastboot getvar` satırında script hata verip duruyor (PowerShell 5.1) | Eski `flash_apatch.ps1`, `2>&1` yönlendirmesini `$ErrorActionPreference = "Stop"` ile birlikte kullanıyordu. | Güncel `flash_apatch.ps1` sürümünü kullanın veya PowerShell 7 ile çalıştırın. |

---

## Son Çare

Yukarıdaki adımlar işe yaramazsa cihaz modeline özel Unisoc forumlarında veya `spreadtrum_flash` projesinin GitHub sayfasında arama yapın. Mümkünse yardım isterken `spd_dump` çıktısını ve Aygıt Yöneticisi'ndeki `VID/PID` bilgisini paylaşın.
