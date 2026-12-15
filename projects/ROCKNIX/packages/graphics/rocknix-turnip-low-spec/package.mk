# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (C) 2026-present ROCKNIX (https://github.com/ROCKNIX)

PKG_NAME="rocknix-turnip-low-spec"
PKG_VERSION="26.3.2"
PKG_SHA256="a517285df253e605b5f5cb3ed600c2b2d44540e32ce46aa118d244bec89b103d"
PKG_LICENSE="MIT"
PKG_SITE="https://gitlab.freedesktop.org/mesa/mesa"
PKG_URL="https://archive.mesa3d.org/mesa-${PKG_VERSION}.tar.xz"
PKG_SOURCE_DIR="mesa-${PKG_VERSION}"
PKG_DEPENDS_TARGET="toolchain mesa:host expat libdrm libdisplay-info Mako:host pyyaml:host wayland wayland-protocols xorgproto libX11 libxcb libxshmfence libglvnd zlib zstd"
PKG_LONGDESC="Isolated ROCKNIX MSM/DRM Turnip for SM6115 / Adreno 610 R1"
PKG_TOOLCHAIN="meson"
PKG_BUILD_FLAGS="+speed"

# The packaged, numerically ordered R1 patch series is self-contained.

PKG_MESON_OPTS_TARGET="-Dc_link_args=-lgcc \
                       -Dcpp_link_args=-lgcc \
                       -Dvulkan-drivers=freedreno \
                       -Dfreedreno-kmds=msm \
                       -Dgallium-drivers= \
                       -Dplatforms=wayland,x11 \
                       -Dglx=disabled \
                       -Dglvnd=disabled \
                       -Dopengl=false \
                       -Dgbm=disabled \
                       -Degl=disabled \
                       -Dgles1=disabled \
                       -Dgles2=disabled \
                       -Dllvm=disabled \
                       -Dgallium-va=disabled \
                       -Dgallium-rusticl=false \
                       -Dshader-cache=enabled \
                       -Dvalgrind=disabled \
                       -Dlibunwind=disabled \
                       -Dbuild-tests=false \
                       -Dmicrosoft-clc=disabled"

makeinstall_target() {
  local source="${PKG_BUILD}/.${TARGET_NAME}/src/freedreno/vulkan"
  local target="${INSTALL}/usr/share/turnip/low-spec"
  local icd="${source}/freedreno_icd.aarch64.json"
  [ -s "${source}/libvulkan_freedreno.so" ] && [ -s "${icd}" ] || return 1
  install -Dm755 "${source}/libvulkan_freedreno.so" "${target}/libvulkan_freedreno.so"
  install -Dm644 "${PKG_DIR}/sources/emulators" "${target}/emulators"
  sed 's|"library_path": "[^"]*"|"library_path": "/usr/share/turnip/low-spec/libvulkan_freedreno.so"|' \
    "${icd}" > "${target}/freedreno_icd.aarch64.json"
}
