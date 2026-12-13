# Deney: Android 16'yı QEMU içinde misafir olarak çalıştırmak

Google'ın Android 16 emülatör imajı (`system-images;android-36;default;arm64-v8a`,
AOSP tabanlı, ~810 MB zip, açılmış ~2 GB) **değiştirilmemiş upstream QEMU `virt`**
kartında açılıyor: `boot-android16.sh`.

## Çalışanlar (2026-12-13, x86 makinede TCG ile)

* Çekirdek (GKI 6.6) + ramdisk. Ramdisk iki birleşik cpio arşivi: ikincisi
  `virtio_mmio/virtio_blk/virtio_pci/virtio_console` modüllerini ve ilk aşama
  `fstab.ranchu`'yu taşıyor.
* Diskler virtio-mmio üzerinde: `system.img` (GPT: vbmeta + super; super içinde
  system, system_ext, product, vendor, system_dlkm) → `vda` (bus 0, boot device
  `a000000.virtio_mmio`); `/data` → `vdc` (bus 2); metadata → `encryptionkey.img`
  (GPT `metadata`) **mutlaka** `a003c00.virtio_mmio` (bus 30) adresinde.
* İlk açılışta APEX açma, servicemanager, zygote, HAL'ler ~2 dakikada.
* logcat ikinci virtio konsoldan (`/dev/hvc1`, `androidboot.logcat=*:I`).

## Engel: grafik

`SurfaceFlinger` → `no suitable EGLConfig found` → çöküp yeniden başlıyor.
Satıcı EGL'i (`libEGL_emulation`) resmi emülatörün host GPU kanalına (goldfish
pipe / gfxstream) bağlanmak istiyor: `Failed to establish connection with the host`.
Sistemde ANGLE var (`libEGL_angle.so`) ama yazılımsal Vulkan sürücüsü yok.
Sensör HAL'i de host kanalı istiyor (`sensors transport is not opened`), açılışı
engellemiyor.

## Ekran için gerekenler

1. Android arm64 için derlenmiş **SwiftShader** Vulkan (`vulkan.<ad>.so`) +
   `androidboot.hardwareegl=angle androidboot.hardware.vulkan=<ad>`.
2. `allocator-service.ranchu` ve `composer3-service.ranchu`'nun host olmadan
   (virtio-gpu / dmabuf ile) çalışıp çalışmadığını doğrulamak; gerekirse minigbm +
   drm_hwcomposer.
3. QEMU tarafında `virtio-gpu-device` (VNC'de görüntü), `virtio-input` (dokunma/klavye).
