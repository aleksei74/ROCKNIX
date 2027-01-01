# AYN Odin 3 Portal (SM8750) experimental port

The Portal has its own board DTB (cq8725s-ayn-odin3portal.dtb), not the
ICNA3520 DTB for the original Odin 3. The SM8750 image lists both. The
Portal uses the VTDR6130 COG profile at 60/120 Hz and its two separate
panel supplies (vddio/tvdd). The common AYN DTS is left untouched.

## First boot

Use a spare microSD with a matching SM8750 kernel and DTB. Do not try the
Portal DTB with an old kernel that lacks the panel driver. For a first
test use an already-installed Portal-compatible OpenABL and select
AYN Odin 3 Portal under Device model. The stock ROCKNIX BLS entry does
not pin a DTB; if a custom BLS entry sets devicetree, it takes precedence.
Once booted, verify the Linux device-tree model before checking the display.

Use the spare microSD for the first test, not an in-place update.
The SM8750 image contains OpenABL 1.4. The Portal update path preserves
the installed OpenABL: it skips both copying the SD OpenABL files and
calling updateabl when the running board is identified as the Portal
or the compatible file is missing. This does not verify a 1.4 upgrade
on the Portal. Verify backups and recovery before any separate
bootloader change.

## Firmware and scope

ADSP uses the Portal-specific pair under
qcom/sm8750/ayn/odin3portal/ (adsp.mbn and adsp_dtb.mbn).
Upstream reference: https://github.com/armada-os/armada/pull/976
The earlier pair is known to report the wrong battery profile. Do not
substitute Odin 3 ADSP or infer charge safety from a boot. This patch
does not distribute either proprietary blob; a local test image needs
an authorized matching pair for audio and PMIC/battery validation.
Existing Odin 3 speaker amp tuning is reused, following the donor.
cDSP is disabled; SoCCP support from the donor is not brought into this
kernel. Gyro, sleep, charging and USB-C display are not validated.

Validation order: SD boot and model; internal panel 60/120 Hz, touch and
brightness; pad/paddles; then check fans and temperatures, storage and
Wi-Fi. With the correct ADSP pair, verify reported battery and charging
state, then audio and short sleep/wake. Do not leave the device charging
unattended during first validation.

## Source references

- Batocera panel driver and Portal panel profile:
  https://github.com/batocera-linux/batocera.linux/commit/a68e96772c01d4ddc9473de1237db4be5c6a6151
- Kettle Linux Portal board wiring and real SD-boot report:
  https://github.com/kettlelinux/kettlelinux/commit/dbb52e5e04ec9adb7c85666668ebb875e4ecb179
- Armada Portal integration and firmware correction:
  https://github.com/armada-os/armada/pull/857
  https://github.com/armada-os/armada/pull/976

## Reproduce the 2027-01-01 local image

The verified local image used Linux 7.4 and an externally provided Portal
ADSP firmware pair. The source snapshot does not include the proprietary
firmware. Obtain the authorized matching files separately and place them in
`projects/ROCKNIX/devices/SM8750/filesystem/usr/lib/kernel-overlays/base/lib/firmware/qcom/sm8750/ayn/odin3portal/`
before building. The local image used these SHA-256 values:

```
e75d3cf59e5f7ad8eef49faf77c038ceeecc76da906d12aca3fab1226cc20740  adsp.mbn
36d3df5b5aa308afc7032fecf3d8eb0ac134999916f92bca2612ff517a07fc09  adsp_dtb.mbn
```

Build with `PROJECT=ROCKNIX DEVICE=SM8750 ARCH=aarch64 CUSTOM_VERSION=20270101-portal make image`.
All 769 local package installation steps and the image generation completed.
The new image has not yet been boot-tested on the Portal.
