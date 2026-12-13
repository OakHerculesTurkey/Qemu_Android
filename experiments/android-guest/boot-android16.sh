#!/bin/bash
# Boots Google's Android 16 emulator image (AOSP "default", arm64) on
# upstream QEMU's "virt" board. Run from the unpacked image directory:
#
#   unzip arm64-v8a-36_r02.zip && cd arm64-v8a
#   gzip -dc kernel-ranchu > Image
#   truncate -s 6G userdata.img && mke2fs -t ext4 -O encrypt,quota,verity,project userdata.img
#   truncate -s 64M dummy.img
#   QEMU=/path/to/qemu-system-aarch64 /path/to/boot-android16.sh
#
# Serial console (kernel, init) -> serial.log, logcat -> logcat.txt
: "${QEMU:=qemu-system-aarch64}"
EXTRA_APPEND="androidboot.logcat=*:I $EXTRA_APPEND"
exec "$QEMU" \
  -M virt,gic-version=3 -cpu max,pauth-impdef=on -smp 4 -m 4096 \
  -accel tcg,thread=multi,tb-size=512 \
  -kernel Image -initrd ramdisk.img \
  -append "console=ttyAMA0 earlycon androidboot.console=ttyAMA0 androidboot.hardware=ranchu androidboot.boot_devices=a000000.virtio_mmio androidboot.selinux=permissive androidboot.verifiedbootstate=orange androidboot.qemu=1 androidboot.serialno=QEMUANDROID16 printk.devkmsg=on loop.max_part=7 $EXTRA_APPEND" \
  -drive file=system.img,if=none,id=super,format=raw,readonly=off -device virtio-blk-device,drive=super,bus=virtio-mmio-bus.0 \
  -drive file=dummy.img,if=none,id=d1,format=raw -device virtio-blk-device,drive=d1,bus=virtio-mmio-bus.1 \
  -drive file=userdata.img,if=none,id=data,format=raw -device virtio-blk-device,drive=data,bus=virtio-mmio-bus.2 \
  -drive file=encryptionkey.img,if=none,id=meta,format=raw -device virtio-blk-device,drive=meta,bus=virtio-mmio-bus.30 \
  -device virtio-serial-device,bus=virtio-mmio-bus.5 \
  -chardev null,id=c0 -device virtconsole,chardev=c0 \
  -chardev file,id=lc,path=logcat.txt -device virtconsole,chardev=lc \
  -display none -serial file:serial.log -monitor none -nodefaults $EXTRA_ARGS
