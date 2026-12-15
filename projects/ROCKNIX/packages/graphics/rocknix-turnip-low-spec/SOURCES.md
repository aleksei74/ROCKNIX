# Provenance

- Mesa 26.3.2: https://archive.mesa3d.org/mesa-26.3.2.tar.xz
  SHA256 a517285df253e605b5f5cb3ed600c2b2d44540e32ce46aa118d244bec89b103d
- ROCKNIX baseline: https://github.com/aleksei74/ROCKNIX/tree/ba29385239658ac1d0548bbf504aa8c9fe564264/projects/ROCKNIX/packages/graphics/mesa/patches
  Vulkan-only WSI patches 0002-0006, 0012, 0015 plus SM6115 register patch.
- ARMSX2 A610 default: https://github.com/bmdhacks/armsx2-turnip/commit/597f770660da30512c097691926eec4e4d830afa
- ARMSX2 dynamic state: https://github.com/bmdhacks/armsx2-turnip/commit/bc093ad202009517e97e6ec4117b1998f7ad2da4
- Turnip Duo: https://github.com/chendo24/turnip-adreno722-duo/tree/50cfe486240a8ab7fd06c7c9e023a46b960fddfc/patches
  Patches 22 and 61; MIT copyright notice retained.

## Deferred / not imported
- Turnip Duo 23,25,27,28,35,36,38,42,47,49,50 failed strict application
  against clean 26.3.2; require dependency-aware rebasing. No fuzzy applies.
- Turnip Duo 24,44,45 apply individually, but require memory/cache lifetime,
  concurrency, correctness, and pressure testing before enabling on low RAM.
- ARMSX2 command-stream BO retention (5f28b1d723b0) applies, but low-memory
  impact is not known. A6xx coherent feedback optimization (8e986ff446e5)
  applies but deliberately weakens a coherency guarantee; not enabled.
- BonesTurnipDriver 6330272fe8c27b43dbdba943b2a25414280cd345:
  UBWC and IR3 workaround apply individually, but UBWC may conflict with A610
  format quirks; shader workaround requires evidence on this base.
- Turnip-A6xx-Drivers b6fe5f30162e7ac869903ee32be2ad27a665b7dc:
  inspected, Android/KGSL build; no reusable patch source in checked-out tree.
  No GPLv3 patch code or binary imported.
