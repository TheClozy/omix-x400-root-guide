# Omix X400 (Unisoc T610 / Android 11) Resmi Bootloader Kilidi & APatch Root Rehberi

Omix X400 akıllı telefon için doğrulanmış, güvenli **Bootloader Kilit Açma**, **Yedekleme**, **APatch (KernelPatch) ile Root** ve **Bootloop / Siyah Ekran Kurtarma** rehberidir.

> [!WARNING]
> **Yasal Uyarı ve Sorumluluk Reddi**
> - Bu rehber yalnızca eğitim ve kişisel cihaz yönetimi amaçlıdır. Tüm işlemlerin sorumluluğu kullanıcıya aittir.
> - Bootloader kilidini açmak cihazınızı **fabrika ayarlarına sıfırlar** (tüm veriler silinir). Başlamadan önce kişisel verilerinizi yedekleyin.
> - Bu depoda **telif hakkına tabi hiçbir OEM yazılımı (`.pac`, `boot.img`, `fdl`, `vbmeta`, APK veya harici `.exe` aracı) bulunmaz**. Tüm araçlar için resmi geliştirici/kaynak bağlantıları verilmiştir.
> - Bu rehber **hiçbir donanım güvenlik açığı (exploit) kullanmaz**; yalnızca cihazın resmi `fastboot flashing unlock` mekanizması ve açık kaynak **APatch** ile çalışır.

---

## İçindekiler
- [Test Edilen Cihaz Bilgileri](#test-edilen-cihaz-bilgileri)
- [Neden Standart Magisk Rehberleri Bu Cihazda Çalışmıyor?](#neden-standart-magisk-rehberleri-bu-cihazda-çalışmıyor)
- [Gereksinimler ve Resmi İndirme Bağlantıları](#gereksinimler-ve-resmi-indirme-bağlantıları)
- [Adım 1: Geliştirici Seçeneklerini Açma](#adım-1-geliştirici-seçeneklerini-açma)
- [Adım 2: Tam Güvenlik Yedeği Alma (Çok Önemli)](#adım-2-tam-güvenlik-yedeği-alma-çok-önemli)
- [Adım 3: Bootloader Kilidini Açma](#adım-3-bootloader-kilidini-açma)
- [Adım 4: APatch ile Boot İmajını Yamalama](#adım-4-apatch-ile-boot-imajını-yamalama)
- [Adım 5: Yamalı Boot İmajını Fastbootd ile Yükleme](#adım-5-yamalı-boot-imajını-fastbootd-ile-yükleme)
- [Adım 6: AndroidPatch Kurulumu ve Doğrulama](#adım-6-androidpatch-kurulumu-ve-doğrulama)
- [Sorun Yaşarsanız (Bootloop / Siyah Ekran)](#sorun-yaşarsanız-bootloop--siyah-ekran)

---

## Test Edilen Cihaz Bilgileri

| Özellik | Değer |
|---|---|
| **Model** | OMIX X400 |
| **Yonga Seti (SoC)** | Unisoc Tiger T610 (`ums512` / `ums512_1h10`) |
| **Android Sürümü** | Android 11 (API 30) |
| **Çekirdek (Kernel)** | Linux `4.14.193-ab364` (`aarch64`, `CONFIG_KALLSYMS=y`, `CONFIG_KALLSYMS_ALL=y`) |
| **Bölüm Yapısı** | A/B (Dual-Slot, aktif slot genellikle `_a`) |
| **Root Yöntemi** | APatch (`KernelPatch 0.13.9` / `11289`) |

---

## Neden Standart Magisk Rehberleri Bu Cihazda Çalışmıyor?

Bu cihazda saatlerce deneme yanılma yapmadan doğrudan sonuca ulaşmanızı sağlayacak **4 kritik teknik bulgu**:

1. **Magisk Bootloop Sorunu → Çözüm: APatch:**
   Omix X400'ün Android 11 + `4.14.193` çekirdekli `first_stage_ramdisk` / `init` yapısı, Magisk (hem v25.2 hem v31.x) tarafından yamalandığında çekirdek açılışından hemen sonra donanım watchdog sıfırlamasıyla bootloop'a düşmektedir. **APatch** ise `ramdisk` ve `init`'e hiç dokunmadan doğrudan çekirdeği (`CONFIG_KALLSYMS_ALL=y` sayesinde) yamaladığı için sorunsuz açılır.
2. **`vbmeta_a` Bölümüne Dokunmayın:**
   Bootloader kilidi açıldıktan sonra Omix X400 bootloader'ı (`UBoot2015.07 SHARKL5PRO`) açılış günlüğünde `allow_verification_error is 1` bayrağıyla çalışır. Yani **orijinal `vbmeta_a` korunduğunda** yamalı `boot_a` doğrudan kabul edilir. Buna karşın `vbmeta_a` üzerinde flags=`3` yapmak veya custom `vbmeta_a` imzalamak bootloop'a yol açmaktadır.
3. **Google `platform-tools` Sürüm Sorunu:**
   Güncel `platform-tools` (v35–v37+) sürümleri `fastboot flash boot_a` sırasında `Fetching super (offset=0, size=100000)` aşamasında donup kalır. Resmi **Google `platform-tools` r33.0.3** bu sorunu yaşamaz.
4. **Windows `fastbootd` Sürücüsü (`VID_1782&PID_4EE0`):**
   `adb reboot fastboot` ile `fastbootd` moduna geçildiğinde cihaz Windows'ta **Unisoc Phone** (`USB\VID_1782&PID_4EE0`) olarak görünür ve sarı ünlem verebilir. Aygıt Yöneticisi'nden sürücü olarak **Android Bootloader&ADB Interface** seçilmelidir.

---

## Gereksinimler ve Resmi İndirme Bağlantıları

1. **Google `platform-tools` r33.0.3 (Zorunlu):**
   - [platform-tools_r33.0.3-windows.zip (Google Resmi)](https://dl.google.com/android/repository/platform-tools_r33.0.3-windows.zip)
   - Klasör içine `./platform-tools-r33/` olarak açın.
2. **`spreadtrum_flash` (`spd_dump64` ve `unpac.exe`):**
   - [ilyakurdyukov/spreadtrum_flash Releases](https://github.com/ilyakurdyukov/spreadtrum_flash/releases) (`spd_dump64.zip`)
   - `./spd_dump64/` klasörüne çıkarın.
3. **Zadig (Download/BROM Modu `libusb-win32` Sürücüsü için):**
   - [Zadig Resmi Sitesi](https://zadig.akeo.ie/)
   - Cihaz Download modundayken (`USB\VID_1782&PID_4D00` / `Gadget Serial`) sürücüyü **`libusb-win32`** yapın (`libusbK` kullanmayın, `LIBUSB_ERROR_PIPE` verebilir).
4. **APatch APK (Resmi):**
   - [bmax121/APatch Releases](https://github.com/bmax121/APatch/releases)
5. **Kendi Cihazınıza Ait Orijinal Stock ROM (`.pac`) Dosyası:**
   - Yalnızca cihazınızın kendi stok yazılımından `fdl1-sign.bin`, `fdl2-sign.bin` ve kurtarma için `u-boot-spl-16k-sign.bin` çıkarmak amacıyla gereklidir ([RECOVERY.md](./RECOVERY.md) içinde anlatılmıştır).

---

## Adım 1: Geliştirici Seçeneklerini Açma

1. Telefonda **Ayarlar → Telefon Hakkında → Derleme Numarası** üzerine 7 kez dokunun.
2. **Ayarlar → Sistem → Geliştirici Seçenekleri** menüsüne girin.
3. **OEM Kilit Açma** ve **USB Hata Ayıklama** seçeneklerini açın.
4. Bilgisayara bağlayıp `adb devices` komutunu çalıştırdığınızda ekranda çıkan USB hata ayıklama onayına *"Her zaman izin ver"* deyip onaylayın.

---

## Adım 2: Tam Güvenlik Yedeği Alma (Çok Önemli)

Hiçbir değişiklik yapmadan önce cihazınızın kendi `splloader`, `uboot_a`, `uboot_b`, `vbmeta_a`, `miscdata` ve `boot_a` bölümlerini yedekleyin.

1. Kendi `.pac` dosyanızdan `fdl1-sign.bin` ve `fdl2-sign.bin` dosyalarını çıkarın (`unpac.exe` kullanımı için [RECOVERY.md](./RECOVERY.md) dosyasına bakın).
2. Yedekleme script'ini çalıştırın:
   ```powershell
   .\scripts\backup.ps1 -ResetAfterBackup
   ```
3. Script dinlemeye başladığında telefonu kapatın (veya `adb reboot autodloader` kullanın), USB kablosunu takarken **sadece Ses Kısma (-) tuşuna** basılı tutun.
4. Yedekler `./backup/` klasörüne kaydedilecek ve telefon otomatik olarak Android'e yeniden başlayacaktır.

---

## Adım 3: Bootloader Kilidini Açma

> [!CAUTION]
> Bu adım cihazdaki tüm kullanıcı verilerini sıfırlar!

1. Telefonu Fastboot moduna alın:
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
4. Telefon ekranında onay sorusu çıktığında **Ses Kısma (-)** tuşuna basarak onaylayın.
5. Ekranda `begin to erase user data...` ve ardından `Info: Unlock bootloader success` yazacaktır. Cihaz kendiliğinden yeniden başlamazsa **Güç (Power)** tuşuna 5–10 saniye basılı tutup başlatın.
6. Kurulum ekranını geçip **Geliştirici Seçenekleri → USB Hata Ayıklama**'yı tekrar açın.

---

## Adım 4: APatch ile Boot İmajını Yamalama

1. İndirdiğiniz resmi APatch APK'sını kurun ve yedeğini aldığınız `boot_a.bin` dosyasını telefona atın:
   ```powershell
   .\platform-tools-r33\platform-tools\adb.exe install APatch.apk
   .\platform-tools-r33\platform-tools\adb.exe push .\backup\boot_a.bin /sdcard/Download/boot_a.img
   ```
2. Telefonda **APatch** uygulamasını açın.
3. Sağ üstteki **yama simgesine (Patch)** dokunun.
4. Harf ve rakam içeren en az 8 karakterlik bir **SuperKey** belirleyin *(bu şifreyi unutmayın)*.
5. **Select a boot image to patch** → **Download → `boot_a.img`** dosyasını seçip **Start** deyin.
6. İşlem bittiğinde yamalanmış dosyayı bilgisayara çekin:
   ```powershell
   .\platform-tools-r33\platform-tools\adb.exe shell "ls /sdcard/Download/apatch_patched*"
   # Çıkan dosya adıyla bilgisayara çekin:
   .\platform-tools-r33\platform-tools\adb.exe pull /sdcard/Download/apatch_patched_XXXXX.img .\apatch_patched.img
   ```

---

## Adım 5: Yamalı Boot İmajını Fastbootd ile Yükleme

1. Telefonu **`fastbootd`** (userspace fastboot) moduna alın:
   ```powershell
   .\platform-tools-r33\platform-tools\adb.exe reboot fastboot
   ```
2. *(İlk kez geçiyorsanız)* Aygıt Yöneticisi'nde sarı ünlemli **Unisoc Phone** görünürse:
   - Sağ tıklayın → **Sürücüyü güncelleştir** → **Bilgisayarımdaki kullanılabilir sürücülerin bir listesinden seçmeme izin ver** → **Android Device / AndroidUsbDeviceClass** → **Android Bootloader&ADB Interface** seçip onaylayın.
3. Yardımcı script ile **yalnızca `boot_a`** bölümünü yükleyip yeniden başlatın (`vbmeta_a` orijinal bırakılır):
   ```powershell
   .\scripts\flash_apatch.ps1 -PatchedBootImg .\apatch_patched.img
   ```

---

## Adım 6: AndroidPatch Kurulumu ve Doğrulama

1. Telefon açıldığında **APatch** uygulamasını açın.
2. Belirlediğiniz **SuperKey**'i girin — üstte **KernelPatch Çalışıyor** yeşil kartını görmelisiniz.
3. Hemen altındaki **AndroidPatch** satırında mavi **`Kur`** butonuna dokunun (gerekirse bir kez yeniden başlatın).
4. Alt menüdeki **Kalkan (SuperUser)** sekmesinden uygulamalara root izni verebilirsiniz.
5. *(İsteğe bağlı)* ADB üzerinden doğrulamak isterseniz:
   ```powershell
   .\platform-tools-r33\platform-tools\adb.exe shell "su -c id"
   # Beklenen çıktı: uid=0(root) gid=0(root) ...
   ```

---

## Sorun Yaşarsanız (Bootloop / Siyah Ekran)

Herhangi bir aşamada bootloop veya siyah ekran yaşarsanız cihazınız kalıcı olarak bozulmamıştır. Tüm senaryolar için adım adım kurtarma adımları **[RECOVERY.md](./RECOVERY.md)** dosyasında yer almaktadır.
