# Omix X400 (Unisoc T610 / Android 11) Bootloader Kilidi Açma & APatch Root Rehberi

Omix X400 için **bootloader kilidi açma**, **yedekleme**, **APatch (KernelPatch) ile root** ve **bootloop / siyah ekran kurtarma** rehberidir. Aşağıdaki bulgular belirtilen cihaz ve yazılım sürümünde yapılan denemelere dayanır; farklı bir donanım revizyonunda veya yazılım sürümünde sonuç değişebilir.

> [!WARNING]
> **Yasal Uyarı ve Sorumluluk Reddi**
> - Bu rehber yalnızca eğitim ve kendi cihazınızı yönetme amaçlıdır. Tüm işlemlerin sorumluluğu size aittir; hiçbir başarı veya "cihaz bozulmaz" garantisi verilmez.
> - Bootloader kilidini açmak cihazı **fabrika ayarlarına sıfırlar** (tüm kullanıcı verileri silinir) ve garantiyi etkileyebilir.
> - Bootloader kilidi açık ve root'lu cihazlarda bazı bankacılık / ödeme / DRM uygulamaları ve Play Integrity doğrulaması çalışmayabilir.
> - Bu depoda **telif hakkına tabi hiçbir OEM dosyası (`.pac`, `boot.img`, `fdl`, `vbmeta`, APK, harici `.exe`) bulunmaz.** Araçlar için resmi kaynak bağlantıları verilmiştir.
> - Rehber bir donanım/yazılım güvenlik açığı (exploit) kullanmaz; cihazın kendi `fastboot flashing unlock` mekanizmasını, Unisoc'un standart indirme (Download/BROM) protokolünü ve açık kaynak **APatch**'i kullanır.

---

## İçindekiler
- [Test Edilen Cihaz Bilgileri](#test-edilen-cihaz-bilgileri)
- [Neden Standart Magisk Rehberleri Bu Cihazda Çalışmıyor?](#neden-standart-magisk-rehberleri-bu-cihazda-çalışmıyor)
- [Gereksinimler ve Bağlantılar](#gereksinimler-ve-bağlantılar)
- [Adım 0: Hazırlık (Stok ROM'dan FDL Dosyalarını Çıkarma)](#adım-0-hazırlık-stok-romdan-fdl-dosyalarını-çıkarma)
- [Adım 1: Geliştirici Seçeneklerini Açma](#adım-1-geliştirici-seçeneklerini-açma)
- [Adım 2: Yedek Alma (Çok Önemli)](#adım-2-yedek-alma-çok-önemli)
- [Adım 3: Bootloader Kilidini Açma](#adım-3-bootloader-kilidini-açma)
- [Adım 4: APatch ile Boot İmajını Yamalama](#adım-4-apatch-ile-boot-imajını-yamalama)
- [Adım 5: Yamalı Boot İmajını Fastbootd ile Yükleme](#adım-5-yamalı-boot-imajını-fastbootd-ile-yükleme)
- [Adım 6: AndroidPatch Kurulumu ve Doğrulama](#adım-6-androidpatch-kurulumu-ve-doğrulama)
- [Bilinen Sınırlamalar](#bilinen-sınırlamalar)
- [Sorun Yaşarsanız (Bootloop / Siyah Ekran)](#sorun-yaşarsanız-bootloop--siyah-ekran)

---

## Test Edilen Cihaz Bilgileri

| Özellik | Değer |
|---|---|
| **Model** | OMIX X400 |
| **Yonga Seti (SoC)** | Unisoc Tiger T610 (`ums512` / `ums512_1h10`) |
| **Android Sürümü** | Android 11 (API 30) |
| **Çekirdek (Kernel)** | Linux `4.14.193-ab364` (`aarch64`, `CONFIG_KALLSYMS=y`, `CONFIG_KALLSYMS_ALL=y`) |
| **Bölüm Yapısı** | A/B (aktif slot genellikle `_a`; kontrol için bkz. Adım 5) |
| **Root Yöntemi** | APatch (APatch uygulama sürümü `11289`) |

> [!NOTE]
> Kendi cihazınızın kernel sürümünü `adb shell uname -a`, aktif slotu `adb shell getprop ro.boot.slot_suffix` ile doğrulayın.

---

## Neden Standart Magisk Rehberleri Bu Cihazda Çalışmıyor?

Bu cihazda yapılan denemelerden çıkan **4 pratik bulgu**:

1. **Magisk ile bootloop → APatch kullanın:**
   Bu cihazda Magisk ile yamalanan boot imajı (v25.2 ve v31.x denendi) açılışın hemen ardından yeniden başlatma döngüsüne giriyor. Kesin nedeni doğrulanmadı (watchdog sıfırlaması şüphesi var). APatch ise `ramdisk` ve `init`'e dokunmadan doğrudan çekirdeği yamaladığı için bu cihazda sorunsuz açıldı. APatch'in çalışması için çekirdekte `CONFIG_KALLSYMS_ALL=y` gerekir; bu cihazda mevcut.
2. **`vbmeta_a` bölümüne dokunmayın:**
   Kilit açıldıktan sonra bootloader (`UBoot2015.07 SHARKL5PRO`) açılış günlüğünde `allow_verification_error is 1` bayrağıyla çalışıyor; yani **orijinal `vbmeta_a` korunduğunda** yamalı `boot_a` kabul ediliyor. `vbmeta_a` üzerinde flags=`3` yapmak veya özel imzalı `vbmeta_a` yazmak bu cihazda bootloop'a yol açtı.
3. **Google `platform-tools` sürümü:**
   Yeni `platform-tools` sürümlerinde (v35 ve üstü denendi) `fastboot flash boot_a` komutu `Fetching super (offset=0, size=100000)` aşamasında takılıyor. **`platform-tools` r33.0.3** bu cihazda sorunsuz çalıştı.
4. **Windows `fastbootd` sürücüsü (`VID_1782&PID_4EE0`):**
   `adb reboot fastboot` ile `fastbootd` moduna geçildiğinde cihaz Windows'ta sarı ünlemli **Unisoc Phone** olarak görünebilir. Sürücü olarak **Android Bootloader&ADB Interface** seçilmelidir (Adım 5).

---

## Gereksinimler ve Bağlantılar

1. **Google `platform-tools` r33.0.3 (Önerilen):**
   - [platform-tools_r33.0.3-windows.zip (Google)](https://dl.google.com/android/repository/platform-tools_r33.0.3-windows.zip)
   - Proje klasöründe `.\platform-tools-r33\` içine açın. Zip kendi içinde `platform-tools` klasörü barındırdığı için yollar `.\platform-tools-r33\platform-tools\fastboot.exe` biçiminde olur.
2. **`spreadtrum_flash` (`spd_dump64.zip`):**
   - [ilyakurdyukov/spreadtrum_flash Releases](https://github.com/ilyakurdyukov/spreadtrum_flash/releases)
   - Zip içinden `spd_dump.exe`, `unpac.exe` ve `libusb-1.0.dll` çıkar. Hepsini `.\spd_dump64\` klasörüne açın (script'lerin varsayılan yolu `.\spd_dump64\spd_dump.exe`).
3. **Zadig (Download/BROM modu `libusb` sürücüsü):**
   - [Zadig](https://zadig.akeo.ie/)
   - Cihaz Download modundayken (`USB\VID_1782&PID_4D00`) sürücüyü **`libusb-win32`** yapın. Bu cihazda `libusbK` ile `LIBUSB_ERROR_PIPE` hatası alındı.
4. **APatch APK (resmi):**
   - [bmax121/APatch Releases](https://github.com/bmax121/APatch/releases)
5. **Kendi cihazınızın stok ROM'u (`.pac`):**
   - Yalnızca `fdl1-sign.bin`, `fdl2-sign.bin` ve kurtarma için `u-boot-spl-16k-sign.bin` dosyalarını çıkarmak için gerekir.
6. **Windows + PowerShell 5.1 veya 7.x**, USB veri kablosu (şarj-only kablo çalışmaz).

> [!IMPORTANT]
> `spd_dump` için **yalnızca kendi Omix X400 stok ROM'unuzdan** çıkan FDL dosyalarını kullanın. Başka bir modelin FDL dosyaları, o modelin pin ayarlarına (pinmap) göre hazırlanmış olabilir ve cihaza zarar verme riski taşır. Bu risk `spreadtrum_flash` projesinin kendi belgelerinde de belirtilir.

---

## Adım 0: Hazırlık (Stok ROM'dan FDL Dosyalarını Çıkarma)

Yedekleme script'i FDL dosyalarına ihtiyaç duyduğu için bu adım yedekten **önce** yapılmalıdır.

```powershell
mkdir pac_extract
.\spd_dump64\unpac.exe -d .\pac_extract list .\stok_yazilim.pac
.\spd_dump64\unpac.exe -d .\pac_extract extract .\stok_yazilim.pac fdl1-sign.bin fdl2-sign.bin u-boot-spl-16k-sign.bin
```

> [!NOTE]
> `unpac.exe` parametreleri sürümler arasında değişebilir. Takılırsanız `.\spd_dump64\unpac.exe` komutunu argümansız çalıştırıp kullanım metnine bakın.

FDL taban adreslerinin (`0x5500` ve `0x9efffe00`) kendi cihazınızda da aynı olduğunu `.pac` içindeki `.xml` dosyasından doğrulayın. Script'ler bu adresleri sabit olarak kullanır.

---

## Adım 1: Geliştirici Seçeneklerini Açma

1. **Ayarlar → Telefon Hakkında → Derleme Numarası** üzerine 7 kez dokunun.
2. **Ayarlar → Sistem → Geliştirici Seçenekleri** menüsüne girin.
3. **OEM Kilit Açma** ve **USB Hata Ayıklama** seçeneklerini açın.
4. Bilgisayara bağlayıp `adb devices` çalıştırın ve telefondaki USB hata ayıklama onayını *"Her zaman izin ver"* ile kabul edin.

---

## Adım 2: Yedek Alma (Çok Önemli)

`backup.ps1` varsayılan olarak şu bölümleri yedekler: `splloader`, `uboot_a`, `uboot_b`, `vbmeta_a`, `miscdata`, `boot_a` ve bölüm tablosu (`partitions.xml`).

> [!WARNING]
> Bu **tam bir yedek değildir.** Özellikle IMEI / kalibrasyon verilerini tutan bölümler (Unisoc cihazlarda genellikle `l_fixnv1`, `l_fixnv2`, `l_runtimenv1`, `l_runtimenv2`, `prodnv`, `persist` gibi adlarla görülür) bu script'in kapsamında **değildir**. Kendi cihazınızdaki gerçek adları `backup\partitions.xml` içinde kontrol edin ve bu bölümleri ayrıca yedekleyin. Bu dosyalar cihaza özeldir; kaybolursa başka bir cihazdan alınamaz.

1. Kapsama ek bölüm eklemek isterseniz `scripts\backup.ps1` içindeki `read_part` satırlarının biçimini örnek alın: `read_part <bölüm_adı> 0 <boyut> <dosya.bin>`. Boyutları `partitions.xml` içinden alın. Varsayılan `boot_a` boyutu `64M` olarak sabittir; cihazınızdaki gerçek boyut farklıysa script'i buna göre düzenleyin.
2. Yedekleme script'ini çalıştırın:
   ```powershell
   .\scripts\backup.ps1 -ResetAfterBackup
   ```
3. Script dinlemeye başladığında telefonu **tamamen kapatın**. USB kablosunu takarken **yalnızca Ses Kısma (-)** tuşuna basılı tutun. (Alternatif: `adb reboot autodloader`.)
4. Yedekler `.\backup\` klasörüne yazılır; `-ResetAfterBackup` ile telefon Android'e yeniden başlar.
5. **`backup` klasörünü bilgisayar dışında bir yere de kopyalayın.** Bu dosyalar kurtarma için tek kaynağınız olabilir.

---

## Adım 3: Bootloader Kilidini Açma

> [!CAUTION]
> Bu adım cihazdaki tüm kullanıcı verilerini siler!

1. Fastboot moduna alın:
   ```powershell
   .\platform-tools-r33\platform-tools\adb.exe reboot bootloader
   ```
2. Bağlantıyı doğrulayın:
   ```powershell
   .\platform-tools-r33\platform-tools\fastboot.exe devices
   ```
3. Kilidi açma komutunu gönderin:
   ```powershell
   .\platform-tools-r33\platform-tools\fastboot.exe flashing unlock
   ```
4. Telefon ekranındaki onay sorusuna **Ses Kısma (-)** ile onay verin.
5. Ekranda `begin to erase user data...` ve ardından `Info: Unlock bootloader success` görünmelidir. Cihaz kendiliğinden başlamazsa **Güç** tuşuna 5–10 saniye basılı tutun.
6. Kurulum sihirbazını geçin, **Geliştirici Seçenekleri → USB Hata Ayıklama**'yı yeniden açın.

---

## Adım 4: APatch ile Boot İmajını Yamalama

1. APatch APK'sını kurun ve yedeklediğiniz `boot_a.bin` dosyasını telefona gönderin:
   ```powershell
   .\platform-tools-r33\platform-tools\adb.exe install APatch.apk
   .\platform-tools-r33\platform-tools\adb.exe push .\backup\boot_a.bin /sdcard/Download/boot_a.img
   ```
2. Telefonda **APatch** uygulamasını açın.
3. Sağ üstteki **yama (Patch)** simgesine dokunun.
4. Harf ve rakam içeren, en az 8 karakterlik bir **SuperKey** belirleyin. **Bu anahtarı kaydedin;** unutursanız APatch'e erişemezsiniz.
5. **Select a boot image to patch** → **Download → `boot_a.img`** dosyasını seçip **Start**'a dokunun.
6. İşlem bitince yamalı dosyayı bilgisayara çekin:
   ```powershell
   .\platform-tools-r33\platform-tools\adb.exe shell "ls /sdcard/Download/apatch_patched*"
   # Çıkan dosya adıyla:
   .\platform-tools-r33\platform-tools\adb.exe pull /sdcard/Download/apatch_patched_XXXXX.img .\apatch_patched.img
   ```

> [!NOTE]
> Yamalanacak `boot_a.bin` mutlaka **şu an telefonda yüklü olan sistemle aynı sürümden** alınmış olmalıdır. Sistem güncellendikten sonra eski boot yedeğini yamalayıp yüklemeyin.

---

## Adım 5: Yamalı Boot İmajını Fastbootd ile Yükleme

1. Aktif slotu doğrulayın (cihaz Android'deyken):
   ```powershell
   .\platform-tools-r33\platform-tools\adb.exe shell getprop ro.boot.slot_suffix
   ```
   Çıktı `_a` değilse `flash_apatch.ps1` komutuna `-Slot b` ekleyin ve `boot_b` yedeğinden yamalı imaj üretin.
2. Telefonu **`fastbootd`** (userspace fastboot) moduna alın:
   ```powershell
   .\platform-tools-r33\platform-tools\adb.exe reboot fastboot
   ```
3. Aygıt Yöneticisi'nde sarı ünlemli **Unisoc Phone** görünüyorsa: sağ tık → **Sürücüyü güncelleştir** → **Bilgisayarımdaki kullanılabilir sürücülerin bir listesinden seçmeme izin ver** → **Android Device / AndroidUsbDeviceClass** → **Android Bootloader&ADB Interface**.
4. Yalnızca `boot_a` bölümünü yükleyin (`vbmeta_a` orijinal kalır):
   ```powershell
   .\scripts\flash_apatch.ps1 -PatchedBootImg .\apatch_patched.img
   ```

---

## Adım 6: AndroidPatch Kurulumu ve Doğrulama

1. Telefon açılınca **APatch** uygulamasını açın.
2. **SuperKey**'i girin; üstte **KernelPatch Çalışıyor** durumunu görmelisiniz.
3. **AndroidPatch** satırındaki **Kur** düğmesine dokunun (gerekirse bir kez yeniden başlatın).
4. **SuperUser** sekmesinden uygulamalara root izni verin.
5. *(İsteğe bağlı)* ADB ile doğrulama:
   ```powershell
   .\platform-tools-r33\platform-tools\adb.exe shell "su -c id"
   # Beklenen: uid=0(root) gid=0(root) ...
   ```

---

## Bilinen Sınırlamalar

- **OTA güncellemeleri** boot bölümünü değiştirir ve root'u kaldırabilir veya cihazı açılmaz hale getirebilir. OTA'yı kurmadan önce kurtarma yedeğinizin hazır olduğundan emin olun.
- Rehber yalnızca belirtilen cihaz/kernel sürümünde denenmiştir.
- Magisk'in bu cihazdaki başarısızlığının kök nedeni doğrulanmamıştır.

---

## Sorun Yaşarsanız (Bootloop / Siyah Ekran)

Adım adım kurtarma yöntemleri **[RECOVERY.md](./RECOVERY.md)** dosyasındadır. Düzgün alınmış bir yedek ve kendi cihazınıza ait FDL dosyaları varsa çoğu yazılım kaynaklı sorun geri alınabilir; ancak bu bir garanti değildir.
