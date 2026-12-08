# SPDX-License-Identifier: GPL-2.0
# Copyright (C) 2024-present ROCKNIX (https://github.com/ROCKNIX)

PKG_NAME="azahar-rf-sa"
PKG_VERSION="9399f27933478219bd3dfc22b3bcb377b46c50fa"
PKG_LICENSE="GPL-3.0-or-later"
PKG_SITE="https://github.com/rfandango/azahar-rf"
PKG_URL="${PKG_SITE}.git"
PKG_DEPENDS_TARGET="toolchain mesa SDL2 boost zlib libusb zstd control-gen spirv-tools qt6"
PKG_LONGDESC="Azahar RF - Nintendo 3DS emulator"

if [ ! "${OPENGL}" = "no" ]; then
  PKG_DEPENDS_TARGET+=" ${OPENGL} glu libglvnd"
fi

if [ "${OPENGLES_SUPPORT}" = "yes" ]; then
  PKG_DEPENDS_TARGET+=" ${OPENGLES}"

  if [ "${PREFER_GLES}" = "yes" ]; then
    PKG_PATCH_DIRS+=" prefer_gles"
  fi
fi

if [ "${VULKAN_SUPPORT}" = "yes" ]; then
  PKG_DEPENDS_TARGET+=" ${VULKAN} lsfg-vk librashader"
fi

PKG_CMAKE_OPTS_TARGET+=" -DENABLE_OPENGL=ON \
                         -DENABLE_QT=ON \
                         -DENABLE_FFMPEG=OFF \
                         -DCITRA_WARNINGS_AS_ERRORS=OFF \
                         -DENABLE_QT_TRANSLATION=OFF \
                         -DENABLE_ROOM=OFF \
                         -DENABLE_SDL2=ON \
                         -DENABLE_TESTS=OFF \
                         -DENABLE_VULKAN=ON \
                         -DUSE_DISCORD_PRESENCE=OFF"

# First Linux trial: SM6115 only. All other builds stay unchanged.
if [ "${DEVICE}:${TARGET_ARCH}" = "SM6115:aarch64" ]; then
  PKG_CMAKE_OPTS_TARGET+=" -DENABLE_LINUX_ARM64_NCE=ON"
fi

pre_configure_target() {
  export CXXFLAGS="${CXXFLAGS} -fpch-preprocess"
  export CFLAGS="${CFLAGS} -Wno-error=incompatible-pointer-types"
  if [ "${DEVICE}:${TARGET_ARCH}" = "SM6115:aarch64" ]; then
    local armcc="${RF_NCE_ARM_CC:-/usr/bin/arm-linux-gnueabi-gcc}"
    if [ ! -x "${armcc}" ]; then
      echo "azahar-rf-sa: install host gcc-arm-linux-gnueabi or set RF_NCE_ARM_CC" >&2
      return 1
    fi
    local nce="${PKG_BUILD}/src/core/arm/nce/runner"
    "${armcc}" -march=armv7-a -marm -mfloat-abi=soft -O2 -ffreestanding -fno-builtin \
      -fno-stack-protector -fno-pic -fno-pie -fomit-frame-pointer -nostdlib -static -no-pie \
      -Wl,-Ttext-segment=0x70000000,-z,max-page-size=16384,--build-id=none,-e,_start \
      -o "${PKG_BUILD}/rocknix-nce-runner" "${nce}/runner.c" "${nce}/runner_asm.S" \
      "${nce}/linux_divzero.c" -lgcc
  fi
}

makeinstall_target() {
  mkdir -p ${INSTALL}/usr/bin
    cp -a ${PKG_BUILD}/.${TARGET_NAME}/bin/Release/azahar ${INSTALL}/usr/bin/azahar-rf
    cp -a ${PKG_DIR}/scripts/start_azahar-rf.sh ${INSTALL}/usr/bin

  if [ "${DEVICE}:${TARGET_ARCH}" = "SM6115:aarch64" ]; then
    install -Dm755 "${PKG_BUILD}/rocknix-nce-runner" "${INSTALL}/usr/libexec/azahar-rf/nce-runner"
  fi

  mkdir -p ${INSTALL}/usr/config/azahar-rf
    cp -a ${PKG_DIR}/config/common/* ${INSTALL}/usr/config/azahar-rf
    cp -a ${PKG_DIR}/config/${DEVICE}/* ${INSTALL}/usr/config/azahar-rf
}
