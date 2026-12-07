# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (C) 2026-present ROCKNIX (https://github.com/ROCKNIX)

PKG_NAME="rocknix-turnip-bones"
PKG_VERSION="26.3.1"
PKG_SHA256="4e4e438eac7b840a9383988cbb7c08dad8041da544b9319fc26d319fa7348961"
PKG_LICENSE="MIT"
PKG_SITE="https://gitlab.freedesktop.org/mesa/mesa"
PKG_URL="https://archive.mesa3d.org/mesa-${PKG_VERSION}.tar.xz"
PKG_SOURCE_DIR="mesa-${PKG_VERSION}"
PKG_DEPENDS_TARGET="toolchain mesa:host expat libdrm libdisplay-info Mako:host pyyaml:host wayland wayland-protocols xorgproto libX11 libxcb libxshmfence libglvnd zlib zstd"
PKG_LONGDESC="Isolated ROCKNIX MSM/DRM Turnip with experimental Bones UBWC optimization"
PKG_TOOLCHAIN="meson"
PKG_BUILD_FLAGS="+speed"

MESA_PATCH_DIR="${PKG_DIR}/../mesa/patches"
PKG_NEED_UNPACK+=" ${PKG_DIR}/../mesa"
for patch in "${MESA_PATCH_DIR}"/26.3.0-common/000[2-6]-*.patch "${MESA_PATCH_DIR}"/26.3.0-common/001{2,5}-*.patch; do
  PKG_PATCH_DIRS+=" ${patch}"
done
PKG_PATCH_DIRS+=" ${MESA_PATCH_DIR}/${DEVICE}"
case "${DEVICE}" in
  SM8250|SM8550|SM8650|SM8750)
    PKG_PATCH_DIRS+=" ${MESA_PATCH_DIR}/xenia"
    ;;
esac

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
  local target="${INSTALL}/usr/share/turnip/rocknix-bones"
  local icd="${source}/freedreno_icd.aarch64.json"
  [ -s "${source}/libvulkan_freedreno.so" ] && [ -s "${icd}" ] || return 1
  install -Dm755 "${source}/libvulkan_freedreno.so" "${target}/libvulkan_freedreno.so"
  install -Dm644 "${PKG_DIR}/sources/emulators" "${target}/emulators"
  sed 's|"library_path": "[^"]*"|"library_path": "/usr/share/turnip/rocknix-bones/libvulkan_freedreno.so"|' \
    "${icd}" > "${target}/freedreno_icd.aarch64.json"
}
