# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (C) 2026-present ROCKNIX (https://github.com/ROCKNIX)

PKG_NAME="dsperate-sa"
PKG_VERSION="4.3.0"
PKG_SHA256="9f6992155c0f933399db3edda72b412029941fa5ad13cd335b581eaa33b19de3"
if [ "${DEVICE}" = "SM6115" ]; then
  PKG_VERSION="4.5.0"
  PKG_SHA256="9118a34117648b0687c794eb85694948b9e93b4087cfe61854c10d14b1f2cb8c"
fi
PKG_LICENSE="GPL-3.0-or-later"
PKG_SITE="https://github.com/beebono/DSperate"
PKG_URL="${PKG_SITE}/releases/download/v${PKG_VERSION}/dsperate-v${PKG_VERSION}-linux-${TARGET_ARCH}.tar.gz"
PKG_SOURCE_DIR="dsperate-v${PKG_VERSION}-linux-${TARGET_ARCH}"
PKG_DEPENDS_TARGET="toolchain SDL2"
PKG_LONGDESC="A Nintendo DS emulator reimplementing DraStic's JIT and NEON rendering with melonDS accuracy."
PKG_TOOLCHAIN="manual"

makeinstall_target() {
  mkdir -p ${INSTALL}/usr/bin
    cp -a ${PKG_BUILD}/dsperate ${INSTALL}/usr/bin
    cp -a ${PKG_DIR}/scripts/* ${INSTALL}/usr/bin

  case ${DEVICE} in
    RK3566|RK3576|SM4450|SM6450|SM6115|SM8250|SM8550|SM8650|SM8750|T618|SDM845) CONFIG="InputPlumber" ;;
    *) CONFIG="${DEVICE}" ;;
  esac

  mkdir -p ${INSTALL}/usr/config/dsperate
    cp -a ${PKG_DIR}/config/${CONFIG}/* ${INSTALL}/usr/config/dsperate
}
