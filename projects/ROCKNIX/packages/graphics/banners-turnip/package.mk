# SPDX-License-Identifier: MIT

PKG_NAME="banners-turnip"
PKG_VERSION="v27.0.0-20261231-r5"
PKG_SHA256="10d37cac251ac6cb93d26b34f89691aae432e215ad122f56e92a71c473615b46"
PKG_LICENSE="MIT"
PKG_SITE="https://github.com/The412Banner/Banners-Turnip"
PKG_SOURCE_NAME="Turnip-${PKG_VERSION}-A8xx-Linux.zip"
PKG_URL="${PKG_SITE}/releases/download/${PKG_VERSION}/${PKG_SOURCE_NAME}"
PKG_DEPENDS_TARGET="toolchain"
PKG_LONGDESC="Prebuilt Banners Turnip Vulkan ICD for Adreno A8xx Linux (SM8750)"
PKG_ARCH="aarch64"
PKG_TOOLCHAIN="manual"
PKG_BUILD_FLAGS="-strip"

# The verified upstream Linux archive is flat, not an Android or Wayland APK.
unpack() {
  mkdir -p "${PKG_BUILD}" || return 1
  unzip -q "${SOURCES}/${PKG_NAME}/${PKG_SOURCE_NAME}" \
    libvulkan_freedreno.so freedreno_icd.aarch64.json meta.json -d "${PKG_BUILD}"
}

makeinstall_target() {
  local dir="${INSTALL}/usr/share/turnip/banners"
  install -Dm755 "${PKG_BUILD}/libvulkan_freedreno.so" "${dir}/libvulkan_freedreno.so" || return 1
  # Keep the release manifest (relative library_path) and binary byte-identical.
  install -Dm644 "${PKG_BUILD}/freedreno_icd.aarch64.json" "${dir}/freedreno_icd.aarch64.json" || return 1
  install -Dm644 "${PKG_BUILD}/meta.json" "${dir}/meta.json" || return 1
  printf '%s\n' "${PKG_VERSION}" > "${dir}/release-id"
}
