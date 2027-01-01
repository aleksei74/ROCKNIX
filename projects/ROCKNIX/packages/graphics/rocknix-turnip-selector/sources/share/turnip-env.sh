#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later

rocknix_turnip_apply() {
  local app="$1"
  local requested="${2:-auto}"
  local dir="${TURNIP_SELECTION_DIR:-/storage/.config/turnip-drivers}"
  local root="${TURNIP_DRIVER_ROOT:-/usr/share/turnip}"
  local choice icd

  case "${requested}" in
    auto|"")
      [ -r "${dir}/${app}" ] || return 0
      IFS= read -r choice < "${dir}/${app}" || :
      ;;
    stock|rocknix|elite|armsx2|banners)
      choice="${requested}"
      ;;
    *)
      echo "Invalid ES Turnip selection for ${app}: ${requested}" >&2
      return 0
      ;;
  esac
  # Keep Banners' Mesa disk cache separate from the stock Mesa cache.
  if [ "${ROCKNIX_BANNERS_CACHE_ACTIVE:-}" = "1" ]; then
    if [ "${ROCKNIX_BANNERS_CACHE_WAS_SET:-}" = "x" ]; then
      export MESA_SHADER_CACHE_DIR="${ROCKNIX_BANNERS_CACHE_PREVIOUS}"
    else
      unset MESA_SHADER_CACHE_DIR
    fi
    unset ROCKNIX_BANNERS_CACHE_ACTIVE ROCKNIX_BANNERS_CACHE_WAS_SET ROCKNIX_BANNERS_CACHE_PREVIOUS
  fi

  case "${choice}" in
    stock)
      unset VK_DRIVER_FILES VK_ICD_FILENAMES
      ;;
    rocknix|elite|armsx2|banners)
      icd="${root}/${choice}/freedreno_icd.aarch64.json"
      if [ -r "${icd}" ] && [ -s "${root}/${choice}/libvulkan_freedreno.so" ]; then
        export VK_DRIVER_FILES="${icd}"
        export VK_ICD_FILENAMES="${icd}"
        if [ "${choice}" = "banners" ]; then
          ROCKNIX_BANNERS_CACHE_ACTIVE=1
          ROCKNIX_BANNERS_CACHE_WAS_SET="${MESA_SHADER_CACHE_DIR+x}"
          ROCKNIX_BANNERS_CACHE_PREVIOUS="${MESA_SHADER_CACHE_DIR:-}"
          release_id=""
          if [ -r "${root}/banners/release-id" ]; then
            IFS= read -r release_id < "${root}/banners/release-id" || :
          fi
          case "${release_id}" in
            *[!a-zA-Z0-9._-]*) release_id="" ;;
          esac
          export MESA_SHADER_CACHE_DIR="${TURNIP_BANNERS_CACHE_DIR:-/storage/.cache/banners-turnip${release_id:+-$release_id}}"
          echo "Turnip banners: ${icd}"
        fi
      else
        echo "Turnip ${choice} is missing; using system Vulkan driver" >&2
        unset VK_DRIVER_FILES VK_ICD_FILENAMES
      fi
      ;;
    *)
      echo "Invalid Turnip selection for ${app}; keeping existing driver" >&2
      ;;
  esac
}

# Additional Vulkan-capable SA cores that do not select an ICD in their
# individual launcher. Existing Turnip-aware launchers keep their own logic.
rocknix_turnip_apply_es() {
  [ "${HW_DEVICE:-}" = "SM8750" ] || return 0
  local core="$1" platform="$2" game="$3" app
  case "${core}" in
    dolphin-qt-gc|dolphin-sa-gc|dolphin-qt-wii|dolphin-sa-wii) app=dolphin ;;
    ares-sa|aethersx2-sa|azahar-sa|cemu-sa|duckstation-sa|eden-sa|flycast-sa|gopher64-sa|lichii-sa|ppsspp-sa|vita3k-sa|vita3kplus-sa|xemu-sa) app="${core%-sa}" ;;
    *) return 0 ;;
  esac
  rocknix_turnip_apply "${app}" "$(get_setting turnip_driver "${platform}" "${game}")"
}
