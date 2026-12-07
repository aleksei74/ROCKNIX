# SPDX-License-Identifier: GPL-2.0
# Copyright (C) 2024-present ROCKNIX (https://github.com/ROCKNIX)

PKG_NAME="azahar-rf-sa"
PKG_VERSION="8fc2a9ac5dca9fb2f7a2acc5c58c0e5100a40d5e"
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

pre_configure_target() {
  export CXXFLAGS="${CXXFLAGS} -fpch-preprocess"
  export CFLAGS="${CFLAGS} -Wno-error=incompatible-pointer-types"
}

makeinstall_target() {
  mkdir -p ${INSTALL}/usr/bin
    cp -a ${PKG_BUILD}/.${TARGET_NAME}/bin/Release/azahar ${INSTALL}/usr/bin/azahar-rf
    cp -a ${PKG_DIR}/scripts/start_azahar-rf.sh ${INSTALL}/usr/bin

  mkdir -p ${INSTALL}/usr/config/azahar-rf
    cp -a ${PKG_DIR}/config/common/* ${INSTALL}/usr/config/azahar-rf
    cp -a ${PKG_DIR}/config/${DEVICE}/* ${INSTALL}/usr/config/azahar-rf
}
