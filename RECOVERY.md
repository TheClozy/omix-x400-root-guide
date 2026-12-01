# Omix X400 Kurtarma (Unbrick & Bootloop) Rehberi

Telefonunuz yanlış bir dosya yükleme sonrası **bootloop**'a (sürekli Omix logosunda açılıp kapanma) veya **siyah ekrana** (örneğin `splloader` silinmesi ya da `adb reboot autodloader` sonrası `VID_1782&PID_4D00` modunda kalma) düştüyse bu rehberle cihazınızı kurtarabilirsiniz.

> [!NOTE]
> USB kablosunu bilgisayara taktığınızda Windows'tan bağlantı sesi geliyorsa veya Aygıt Yöneticisi yenileniyorsa **anakartınız ve işlemciniz sağlamdır** — cihaz yalnızca yazılım kurtarma (BootROM / Download) modundadır.

---

## İçindekiler
- [1. Stok `.pac` Yazılımından Gerekli Dosyaları Çıkarma](#1-stok-pac-yazılımından-gerekli-dosyaları-çıkarma)
- [2. Senaryo A: Bootloop Kurtarma (`vbmeta_a` + `boot_a`)](#2-senaryo-a-bootloop-kurtarma-vbmeta_a--boot_a)
- [3. Senaryo B: Siyah Ekran / Silinmiş `splloader` Kurtarma](#3-senaryo-b-siyah-ekran--silinmiş-splloader-kurtarma)
- [4. Sık Karşılaşılan Hatalar ve Çözümleri](#4-sık-karşılaşılan-hatalar-ve-çözümleri)

---

## 1. Stok `.pac` Yazılımından Gerekli Dosyaları Çıkarma

Eğer önceden `./backup/` yedeği almadıysanız, kendi modelinize ait orijinal `.pac` dosyasından **tüm 5 GB arşivi açmadan** sadece gereken dosyaları [`unpac.exe`](https://github.com/ilyakurdyukov/spreadtrum_flash/releases) ile çıkarabilirsiniz:

```powershell
mkdir pac_extract
.\spd_dump64\unpac.exe -d .\pac_extract list .\stok_yazilim.pac
.\spd_dump64\unpac.exe -d .\pac_extract extract .\stok_yazilim.pac fdl1-sign.bin fdl2-sign.bin u-boot-spl-16k-sign.bin boot.img vbmeta-sign.img
```

> [!IMPORTANT]
> Cihazınız üzerinde çalıştıracağınız tüm `spd_dump` işlemlerinde **Omix X400'ün kendi `fdl1-sign.bin` (`0x5500`) ve `fdl2-sign.bin` (`0x9efffe00`)** dosyalarını kullanın. Başka bir cihazın (örneğin Realme C21Y) dosyalarını veya `unlock` script'lerini **kesinlikle çalıştırmayın**.

---

## 2. Senaryo A: Bootloop Kurtarma (`vbmeta_a` + `boot_a`)

Telefon sürekli logo gösterip yeniden başlıyorsa, önce kurtarma aracını dinlemeye alın, **ardından** tuşa basın (Unisoc BootROM bağlantıyı yalnızca birkaç saniye açık tutar):

1. Yardımcı script'i başlatın (120 saniye boyunca cihazı otomatik bekler):
   ```powershell
   .\scripts\recover.ps1
   ```
   *(Yedek yerine `.pac` dosyası kullanıyorsanız `-VbmetaImg .\pac_extract\vbmeta-sign.img -BootImg .\pac_extract\boot.img` parametrelerini verin.)*
2. Araç `Waiting for connection (120s)` beklerken, **USB kablosu takılı haldeyken yalnızca Ses Kısma (-) tuşuna BASILI TUTUN ve araç yazmaya başlayana kadar elinizi çekmeyin**.
   - Eğer logo döngüsü sırasında siyah ekrana geçmezse, **Ses Kısma (-)** basılıyken **Güç (Power)** tuşuna ~8–10 saniye basıp **yalnızca Güç tuşunu bırakın**, **Ses Kısma (-)** tuşunu tutmaya devam edin.
3. Araç yakaladığı anda `vbmeta_a` ve `boot_a` bölümlerini geri yazıp `reset` gönderecektir (~20 saniye sürer).

---

## 3. Senaryo B: Siyah Ekran / Silinmiş `splloader` Kurtarma

Eğer başka cihazlara ait script'ler nedeniyle `splloader` bölümü silindiyse (telefon hiç logo göstermeden siyah ekranda `USB\VID_1782&PID_4D00` olarak bağlanıyorsa), `-RestoreSpl` parametresini ekleyin:

```powershell
.\scripts\recover.ps1 -RestoreSpl -SplImg .\pac_extract\u-boot-spl-16k-sign.bin
```

> [!TIP]
> Eğer yalnızca `adb reboot autodloader` komutu sonrası siyah ekranda kaldıysanız `splloader` silinmemiştir; USB kablosunu çıkarıp **Güç (Power)** tuşuna ~15 saniye basılı tutmak cihazı normal şekilde açabilir.

---

## 4. Sık Karşılaşılan Hatalar ve Çözümleri

| Hata / Belirti | Nedeni | Çözüm |
|---|---|---|
| `USB\VID_0000&PID_0002` (*Bilinmeyen USB Aygıtı / Aygıt Tanımlayıcısı İsteği Başarısız Oldu*) | Uzun bootloop sonrası pil voltajı kritik seviyenin altına düşmüştür veya kablo temassızdır. | Telefonu USB'den çıkarıp **15–20 dakika duvar şarj adaptörüne** takın. Sonra mümkünse farklı bir veri kablosu ile tekrar deneyin. |
| `usb_recv failed : LIBUSB_ERROR_PIPE` | Windows, o USB portundaki `VID_1782&PID_4D00` aygıtına `libusbK` sürücüsü atamıştır. | [Zadig](https://zadig.akeo.ie/) ile sürücüyü **`libusb-win32`** olarak değiştirin (veya daha önce `libusb-win32` kurulmuş olan USB portunu kullanın). |
| `bad checksum` veya `ver expected` | FDL1/FDL2 yüklenirken kablo oynadı veya önceki oturum RAM'de takılı kaldı. | Kabloyu çıkarın, **Güç** tuşuna 15 sn basılı tutarak sıfırlayın ve `recover.ps1` açıkken **Ses Kısma (-)** ile yeniden bağlayın. |
| `fastboot flash` komutu `Fetching super (offset=0, size=100000)` satırında donuyor | Güncel `platform-tools` (v35–v37+) Unisoc bootloader'da `fetch:super` komutunda takılıyor. | Resmi **Google `platform-tools` r33.0.3** sürümünü kullanın. |
| `Writing 'vbmeta_a' FAILED (Status read failed (Too many links))` | Standart bootloader fastboot modu bazı bölümlere doğrudan yazmayı reddeder. | `adb reboot fastboot` ile **`fastbootd`** moduna geçin (zaten APatch için `vbmeta_a`'ya hiç dokunmamanız önerilir). |
| `fastbootd` modunda Aygıt Yöneticisi'nde sarı ünlemli `Unisoc Phone` | `VID_1782&PID_4EE0` için Windows sürücüsü atanmamıştır. | Aygıt Yöneticisi → Sağ tık → Sürücüyü güncelleştir → Bilgisayarımdaki listeden seç → **Android Bootloader&ADB Interface** seçin. |
