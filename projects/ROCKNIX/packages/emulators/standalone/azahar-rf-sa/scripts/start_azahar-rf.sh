#!/bin/bash

# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (C) 2024-present ROCKNIX (https://github.com/ROCKNIX)

. /etc/profile
set_kill set "-9 azahar-rf"

# Validate a resolution factor the way SKULL's Android settings do. The emulator parses and rounds
# it to hundredths, so pass the decimal through unchanged rather than introducing shell rounding.
normalize_resolution_factor() {
  local resolution_input=$1
  awk -v resolution_value="${resolution_input}" 'BEGIN {
    if (resolution_value !~ /^[+]?(([0-9]+([.][0-9]*)?)|([.][0-9]+))$/ ||
        resolution_value + 0 < 0.25 || resolution_value + 0 > 18) exit 2
    print resolution_value
  }'
}

# Load gptokeyb support files
control-gen_init.sh
source /storage/.config/gptokeyb/control.ini
get_controls

# Filesystem vars
IMMUTABLE_CONF_DIR="/usr/config/azahar-rf"
CONF_DIR="/storage/.config/azahar-rf"
CONF_FILE="${CONF_DIR}/qt-config.ini"
ROMS_DIR="/storage/roms/3ds"
SAVESTATES_DIR="/storage/roms/savestates/3ds/azahar-rf"
SWAY_CONFIG="/storage/.config/sway/config"

# Make sure azahar-rf config directory exists
[ ! -d ${CONF_DIR} ] && cp -r ${IMMUTABLE_CONF_DIR} /storage/.config
[ ! -d ${CONF_DIR}/log ] && mkdir -p ${CONF_DIR}/log

# Move sdmc & nand to 3ds roms folder
[ ! -d /storage/roms/3ds/azahar-rf/sdmc ] && mkdir -p ${ROMS_DIR}/azahar-rf/sdmc
if [ ! -e "${CONF_DIR}/sdmc" ] || [ -L "${CONF_DIR}/sdmc" ]; then
  ln -sfn "${ROMS_DIR}/azahar-rf/sdmc" "${CONF_DIR}/sdmc"
fi

[ ! -d ${ROMS_DIR}/azahar-rf/nand ] && mkdir -p ${ROMS_DIR}/azahar-rf/nand
if [ ! -e "${CONF_DIR}/nand" ] || [ -L "${CONF_DIR}/nand" ]; then
  ln -sfn "${ROMS_DIR}/azahar-rf/nand" "${CONF_DIR}/nand"
fi

# Move states to savestates folder
[ ! -d ${SAVESTATES_DIR} ] && mkdir -p ${SAVESTATES_DIR}
if [ ! -e "${CONF_DIR}/states" ] || [ -L "${CONF_DIR}/states" ]; then
  ln -sfn "${SAVESTATES_DIR}" "${CONF_DIR}/states"
fi

# RK3588 - handle different config files for ACE / CM5
if [ "${HW_DEVICE}" = "RK3588" ] && [ ! -f "${CONF_FILE}" ]; then
  if echo ${QUIRK_DEVICE} | grep CM5; then
    cp ${IMMUTABLE_CONF_DIR}/qt-config_CM5.ini ${CONF_FILE}
  else
    cp ${IMMUTABLE_CONF_DIR}/qt-config_ACE.ini ${CONF_FILE}
  fi
fi

# Make sure QT config file exists
[ ! -f "${CONF_FILE}" ] && cp ${IMMUTABLE_CONF_DIR}/qt-config.ini ${CONF_DIR}

# Make sure gptokeyb mapping files exist
[ ! -f "${CONF_DIR}/azahar-rf.gptk" ] && cp ${IMMUTABLE_CONF_DIR}/azahar-rf.gptk ${CONF_DIR}
[ ! -f "${CONF_DIR}/azahar-rf_mouse_addon.gptk" ] && cp ${IMMUTABLE_CONF_DIR}/azahar-rf_mouse_addon.gptk ${CONF_DIR}

# Emulation Station Features
GAME=$(echo "${1}"| sed "s#^/.*/##")
PLATFORM=$(echo "${2}"| sed "s#^/.*/##")
CPU=$(get_setting cpu_speed "${PLATFORM}" "${GAME}")
EMOUSE=$(get_setting emulate_mouse "${PLATFORM}" "${GAME}")
RENDERER=$(get_setting graphics_backend "${PLATFORM}" "${GAME}")
RES=$(get_setting resolution_scale "${PLATFORM}" "${GAME}")
unset AZAHAR_RF_BOTTOM_RESOLUTION
BOTTOM_RES=$(get_setting bottom_resolution "${PLATFORM}" "${GAME}")
if [ -n "${BOTTOM_RES}" ]; then
  export AZAHAR_RF_BOTTOM_RESOLUTION="${BOTTOM_RES}"
fi
INTEGER_SCALING=$(get_setting integer_scaling "${PLATFORM}" "${GAME}")
ROTATE=$(get_setting rotate_screen "${PLATFORM}" "${GAME}")
SLAYOUT=$(get_setting screen_layout "${PLATFORM}" "${GAME}")
CSHADERS=$(get_setting cache_shaders "${PLATFORM}" "${GAME}")
HSHADERS=$(get_setting hardware_shaders "${PLATFORM}" "${GAME}")
ACCURATE_HW_SHADERS=$(get_setting accurate_hardware_shaders "${PLATFORM}" "${GAME}")
ASYNC_SHADER_COMPILATION=$(get_setting async_shader_compilation "${PLATFORM}" "${GAME}")
DISABLE_RIGHT_EYE_RENDER=$(get_setting disable_right_eye_render "${PLATFORM}" "${GAME}")
SIMULATE_3DS_GPU_TIMINGS=$(get_setting simulate_3ds_gpu_timings "${PLATFORM}" "${GAME}")
SIMULATE_HEADPHONES_PLUGGED=$(get_setting simulate_headphones_plugged "${PLATFORM}" "${GAME}")
TOP_LCD_EFFECT=$(get_setting screen_top_lcd_effect "${PLATFORM}" "${GAME}")
BOTTOM_LCD_EFFECT=$(get_setting screen_bottom_lcd_effect "${PLATFORM}" "${GAME}")

# LCD effects are ephemeral for this emulator process. No selection leaves the Qt preference
# untouched; invalid values also defer to Qt. These values remain process-only.
unset AZAHAR_RF_SCREEN_TOP_LCD_EFFECT AZAHAR_RF_SCREEN_BOTTOM_LCD_EFFECT
case "${TOP_LCD_EFFECT}" in
  0|1|2|3|4|5|6) export AZAHAR_RF_SCREEN_TOP_LCD_EFFECT="${TOP_LCD_EFFECT}" ;;
esac
case "${BOTTOM_LCD_EFFECT}" in
  0|1|2|3|4|5|6) export AZAHAR_RF_SCREEN_BOTTOM_LCD_EFFECT="${BOTTOM_LCD_EFFECT}" ;;
esac

set_profile_override() {
  local value
  unset "$2"
  value=$(get_setting "$1" "${PLATFORM}" "${GAME}")
  case "${value}" in
    0|1) export "$2=${value}" ;;
  esac
}
set_profile_override fire_emblem_ghosting AZAHAR_RF_FIRE_EMBLEM_GHOSTING
set_profile_override loveplus_render_profile AZAHAR_RF_LOVEPLUS_RENDER_PROFILE
set_profile_override abyss_dialogue_timing AZAHAR_RF_ABYSS_DIALOGUE_TIMING

get_sgsr_setting() {
  local key line value data
  value=$(get_setting "$1" "${PLATFORM}" "${GAME}")
  if [ -n "$value" ]; then
    printf '%s\n' "$value"
    return
  fi

  # Some Bash versions shadow BASH_REMATCH in the common settings reader.
  [ -r "${J_CONF:-}" ] || return 0
  data=$(<"${J_CONF}")
  local -a keys=()
  [ -z "${GAME}" ] || keys+=("${PLATFORM}[\"${GAME}\"].$1")
  [ -z "${PLATFORM}" ] || keys+=("${PLATFORM}.$1")
  keys+=("system.$1" "$1" "global.$1")
  for key in "${keys[@]}"; do
    while IFS= read -r line; do
      if [[ "$line" == "$key="* && -n "${line#*=}" ]]; then
        printf '%s\n' "${line#*=}"
        return
      fi
    done <<< "$data"
  done
}

unset AZAHAR_RF_SCREEN_UPSCALING AZAHAR_RF_SCREEN_UPSCALING_SHARPNESS AZAHAR_RF_SCREEN_UPSCALING_BOTTOM
SGSR_MODE=$(get_sgsr_setting azahar_rf_screen_upscaling)
case "${SGSR_MODE}" in
  0|1|2) export AZAHAR_RF_SCREEN_UPSCALING="${SGSR_MODE}" ;;
esac
SGSR_SHARPNESS=$(get_sgsr_setting azahar_rf_screen_upscaling_sharpness)
case "${SGSR_SHARPNESS}" in
  0|50|100|150|200) export AZAHAR_RF_SCREEN_UPSCALING_SHARPNESS="${SGSR_SHARPNESS}" ;;
esac
SGSR_BOTTOM=$(get_sgsr_setting azahar_rf_screen_upscaling_bottom)
case "${SGSR_BOTTOM}" in
  0|1) export AZAHAR_RF_SCREEN_UPSCALING_BOTTOM="${SGSR_BOTTOM}" ;;
esac

# BEGIN AZAHAR_RF_LSFG
for lsfg_variable in ${!LSFGVK_@}; do
  unset "${lsfg_variable}"
done
export DISABLE_LSFGVK=1

LSFG_ENABLE=$(get_setting lsfg_enable "${PLATFORM}" "${GAME}")
LSFG_MULTIPLIER=$(get_setting lsfg_multiplier "${PLATFORM}" "${GAME}")
LSFG_FLOW_SCALE=$(get_setting lsfg_flow_scale "${PLATFORM}" "${GAME}")
LSFG_PERFORMANCE_MODE=$(get_setting lsfg_performance_mode "${PLATFORM}" "${GAME}")
case "${LSFG_MULTIPLIER}" in
  2|3|4) ;;
  *) LSFG_MULTIPLIER=2 ;;
esac
case "${LSFG_FLOW_SCALE}" in
  1.00|0.90|0.80|0.70|0.60|0.50|0.40|0.30|0.25) ;;
  *) LSFG_FLOW_SCALE=0.30 ;;
esac
case "${LSFG_PERFORMANCE_MODE}" in
  0|1) ;;
  *) LSFG_PERFORMANCE_MODE=1 ;;
esac

find_lsfg_dll() {
  local lsfg_candidate
  for lsfg_candidate in \
    "/storage/.config/azahar-rf/lossless/Lossless.dll" \
    "/storage/roms/bios/azahar-rf/Lossless.dll" \
    "/storage/games-internal/roms/steam/steamapps/common/Lossless Scaling/Lossless.dll" \
    "/storage/.local/share/Steam/steamapps/common/Lossless Scaling/Lossless.dll" \
    "/storage/roms/steam/steamapps/common/Lossless Scaling/Lossless.dll"; do
    if [ -f "${lsfg_candidate}" ] && [ -r "${lsfg_candidate}" ] && [ -O "${lsfg_candidate}" ]; then
      printf '%s\n' "${lsfg_candidate}"
      return 0
    fi
  done
  return 1
}

if [ "${LSFG_ENABLE}" = "1" ] && [ "${RENDERER:-2}" = "2" ] &&
   [ -f /usr/lib/liblsfg-vk-layer.so ]; then
  if LSFG_DLL_PATH=$(find_lsfg_dll); then
    unset DISABLE_LSFGVK
    export LSFGVK_ENV=1
    export LSFGVK_DLL_PATH="${LSFG_DLL_PATH}"
    export LSFGVK_MULTIPLIER="${LSFG_MULTIPLIER}"
    export LSFGVK_FLOW_SCALE="${LSFG_FLOW_SCALE}"
    export LSFGVK_PERFORMANCE_MODE="${LSFG_PERFORMANCE_MODE}"
  fi
fi
# END AZAHAR_RF_LSFG

# NCE is default on SM6115; per-game JIT remains available.
unset ROCKNIX_AZAHAR_RF_NCE
if [ "${HW_DEVICE:-}" = "SM6115" ] && [ -x /usr/libexec/azahar-rf/nce-runner ]; then
  case "$(get_setting linux_nce "${PLATFORM}" "${GAME}")" in
    ""|auto|1) export ROCKNIX_AZAHAR_RF_NCE=1 ;;
  esac
fi

unset AZAHAR_RF_SKIP_DUPLICATE_PRESENTS
if [ "${RENDERER:-2}" = "2" ]; then
  if [ "${LSFGVK_ENV:-0}" = "1" ]; then
    export AZAHAR_RF_SKIP_DUPLICATE_PRESENTS=0
  else
    case "$(get_setting skip_duplicate_presents "${PLATFORM}" "${GAME}")" in
      0) export AZAHAR_RF_SKIP_DUPLICATE_PRESENTS=0 ;;
      1) export AZAHAR_RF_SKIP_DUPLICATE_PRESENTS=1 ;;
    esac
  fi
fi

# Lossless native tile copy for the tested MK7 title on Duo Lite only.
# The emulator also checks title ID and source/destination surface ownership.
unset AZAHAR_RF_MK7_GPU_COPY
if [ "${HW_DEVICE:-}" = "SM6115" ] && [ "${RENDERER:-2}" = "2" ]; then
  export AZAHAR_RF_MK7_GPU_COPY=1
fi

# Keep these independent, default off, and limited to the requested hardware.
unset AZAHAR_RF_SKIP_SLOW_DRAW AZAHAR_RF_SKIP_CPU_WRITE AZAHAR_RF_SKIP_TEXTURE_COPY
if [ "${RENDERER:-2}" = "2" ] &&
   { [ "${HW_DEVICE:-}" = "SM6115" ] ||
     [ "${QUIRK_DEVICE:-}" = "Anbernic RG DS" ] ||
     [ "${QUIRK_DEVICE:-}" = "Anbernic RG DS Plus" ]; }; then
  if [ "$(get_setting azahar_rf_skip_slow_draw "${PLATFORM}" "${GAME}")" = "1" ]; then
    export AZAHAR_RF_SKIP_SLOW_DRAW=1
  fi
  if [ "$(get_setting azahar_rf_skip_cpu_write "${PLATFORM}" "${GAME}")" = "1" ]; then
    export AZAHAR_RF_SKIP_CPU_WRITE=1
  fi
  if [ "$(get_setting azahar_rf_skip_texture_copy "${PLATFORM}" "${GAME}")" = "1" ]; then
    export AZAHAR_RF_SKIP_TEXTURE_COPY=1
  fi
fi

#Set the cores to use
CORES=$(get_setting "cores" "${PLATFORM}" "${GAME}")
unset EMUPERF
[ "${CORES}" = "little" ] && EMUPERF="${SLOW_CORES}"
[ "${CORES}" = "big" ] && EMUPERF="${FAST_CORES}"

# CPU Underclock - default to 100% CPU speed
sed -i '/^cpu_clock_percentage\\default=/c\cpu_clock_percentage\\default=false' ${CONF_FILE}

case "${CPU}" in
  1) sed -i '/^cpu_clock_percentage=/c\cpu_clock_percentage=90' ${CONF_FILE};;
  2) sed -i '/^cpu_clock_percentage=/c\cpu_clock_percentage=80' ${CONF_FILE};;
  3) sed -i '/^cpu_clock_percentage=/c\cpu_clock_percentage=70' ${CONF_FILE};;
  4) sed -i '/^cpu_clock_percentage=/c\cpu_clock_percentage=60' ${CONF_FILE};;
  5) sed -i '/^cpu_clock_percentage=/c\cpu_clock_percentage=50' ${CONF_FILE};;
  *) sed -i '/^cpu_clock_percentage=/c\cpu_clock_percentage=100' ${CONF_FILE};;
esac

# Resolution Scale - default to Native 3DS
sed -i '/^resolution_factor\\default=/c\resolution_factor\\default=false' ${CONF_FILE}

case "${RES}" in
  0)
    RESOLUTION_FACTOR=0
    ;;
  *)
    if ! RESOLUTION_FACTOR=$(normalize_resolution_factor "${RES}"); then
      RESOLUTION_FACTOR=1
    fi
    ;;
esac
sed -i "/^resolution_factor=/c\\resolution_factor=${RESOLUTION_FACTOR}" "${CONF_FILE}"

# Integer scaling - default to false
sed -i '/^use_integer_scaling\\default=/c\use_integer_scaling\\default=false' ${CONF_FILE}

case "${INTEGER_SCALING}" in
  1) sed -i '/^use_integer_scaling=/c\use_integer_scaling=true' ${CONF_FILE};;
  *) sed -i '/^use_integer_scaling=/c\use_integer_scaling=false' ${CONF_FILE};;
esac

# Rotate Screen - default to false
sed -i '/^upright_screen\\default=/c\upright_screen\\default=false' ${CONF_FILE}

case "${ROTATE}" in
  1) sed -i '/^upright_screen=/c\upright_screen=true' ${CONF_FILE};;
  *) sed -i '/^upright_screen=/c\upright_screen=false' ${CONF_FILE};;
esac

# Cache Shaders - default to true
sed -i '/^use_disk_shader_cache\\default=/c\use_disk_shader_cache\\default=false' ${CONF_FILE}

case "${CSHADERS}" in
  0) sed -i '/^use_disk_shader_cache=/c\use_disk_shader_cache=false' ${CONF_FILE};;
  *) sed -i '/^use_disk_shader_cache=/c\use_disk_shader_cache=true' ${CONF_FILE};;
esac

# Hardware Shaders - default to true
sed -i '/^use_hw_shader\\default=/c\use_hw_shader\\default=false' ${CONF_FILE}

case "${HSHADERS}" in
  0) sed -i '/^use_hw_shader=/c\use_hw_shader=false' ${CONF_FILE};;
  *) sed -i '/^use_hw_shader=/c\use_hw_shader=true' ${CONF_FILE};;
esac

# Use accurate multiplication in hardware shaders - default to true
sed -i '/^shaders_accurate_mul\\default=/c\shaders_accurate_mul\\default=false' ${CONF_FILE}

case "${ACCURATE_HW_SHADERS}" in
  0) sed -i '/^shaders_accurate_mul=/c\shaders_accurate_mul=false' ${CONF_FILE};;
  *) sed -i '/^shaders_accurate_mul=/c\shaders_accurate_mul=true' ${CONF_FILE};;
esac

# Async shader compilation - default to true
sed -i '/^async_shader_compilation\\default=/c\async_shader_compilation\\default=false' ${CONF_FILE}

case "${ASYNC_SHADER_COMPILATION}" in
  0) sed -i '/^async_shader_compilation=/c\async_shader_compilation=false' ${CONF_FILE};;
  *) sed -i '/^async_shader_compilation=/c\async_shader_compilation=true' ${CONF_FILE};;
esac

# Screen Layout - default to Top / Bottom, swap = false
sed -i '/^layout_option\\default=/c\layout_option\\default=false' ${CONF_FILE}
sed -i '/^swap_screen\\default=/c\swap_screen\\default=false' ${CONF_FILE}

case "${SLAYOUT}" in
  1a)
    # Single Screen (TOP)
    sed -i '/^layout_option=/c\layout_option=1' ${CONF_FILE}
    sed -i '/^swap_screen=/c\swap_screen=false' ${CONF_FILE}
    ;;
  1b)
    # Single Screen (BOTTOM)
    sed -i '/^layout_option=/c\layout_option=1' ${CONF_FILE}
    sed -i '/^swap_screen=/c\swap_screen=true' ${CONF_FILE}
    ;;
  2)
    # Large Screen, Small Screen
    sed -i '/^layout_option=/c\layout_option=2' ${CONF_FILE}
    sed -i '/^swap_screen=/c\swap_screen=false' ${CONF_FILE}
    ;;
  3)
    # Side by Side
    sed -i '/^layout_option=/c\layout_option=3' ${CONF_FILE}
    sed -i '/^swap_screen=/c\swap_screen=false' ${CONF_FILE}
    ;;
  custom)
    sed -i '/^layout_option=/c\layout_option=6' "${CONF_FILE}"
    sed -i '/^swap_screen=/c\swap_screen=false' "${CONF_FILE}"
    ;;
  5)
    # Separate windows
    sed -i '/^layout_option=/c\layout_option=4' "${CONF_FILE}"
    sed -i '/^swap_screen=/c\swap_screen=false' "${CONF_FILE}"
    ;;
  *)
    if [ "${DEVICE_HAS_DUAL_SCREEN}" = "true" ]; then
      # Separate windows by default on dual-screen
      sed -i '/^layout_option=/c\layout_option=4' "${CONF_FILE}"
    else
      # Top / Bottom
      sed -i '/^layout_option=/c\layout_option=0' "${CONF_FILE}"
    fi
    sed -i '/^swap_screen=/c\swap_screen=false' "${CONF_FILE}"
    ;;
esac

# With separate windows the bottom screen goes on the second screen.
SCANOUT_LAYOUT=$(awk -F= '/^layout_option=/ {print $2; exit}' ${CONF_FILE})
case "${SCANOUT_LAYOUT}" in
  0) SCANOUT_W=400; SCANOUT_H=480 ;;  # top / bottom
  1) SCANOUT_W=400; SCANOUT_H=240; [ "${SLAYOUT}" = "1b" ] && SCANOUT_W=320 ;;
  2) SCANOUT_W=480; SCANOUT_H=240 ;;  # large screen beside a quarter-size one
  3) SCANOUT_W=720; SCANOUT_H=240 ;;  # side by side
  *) SCANOUT_W=400; SCANOUT_H=240 ;;  # separate windows: the top screen
esac
SCANOUT_W2=320; SCANOUT_H2=240
if [ "${ROTATE}" = "1" ]; then
  SCANOUT_T=${SCANOUT_W}; SCANOUT_W=${SCANOUT_H}; SCANOUT_H=${SCANOUT_T}
  SCANOUT_W2=240; SCANOUT_H2=320
fi
SCANOUT_SCALE=$(scanout_internal_scale "$(awk -F= '/^resolution_factor=/ {print $2; exit}' ${CONF_FILE})" "${SCANOUT_H}" 1 10 0.25)
sed -i "/^resolution_factor=/c\resolution_factor=${SCANOUT_SCALE}" ${CONF_FILE}
scanout_render_size "${SCANOUT_H}" "${SCANOUT_SCALE}" "${SCANOUT_W}:${SCANOUT_H}"
if [ "${SCANOUT_LAYOUT}" = "4" ] && [ "${DEVICE_HAS_DUAL_SCREEN}" = "true" ]; then
  scanout_render_size "${SCANOUT_H2}" "${SCANOUT_SCALE}" "${SCANOUT_W2}:${SCANOUT_H2}" second
fi

# Force Disable Shader JIT
sed -i '/^use_shader_jit=/c\use_shader_jit=false' ${CONF_FILE}
sed -i '/^use_shader_jit\\default=/c\use_shader_jit\\default=false' ${CONF_FILE}

# Video Backend - default to Vulkan
sed -i '/^graphics_api\\default=/c\graphics_api\\default=false' ${CONF_FILE}

case "${RENDERER}" in
  1) sed -i '/^graphics_api=/c\graphics_api=1' ${CONF_FILE};;
  *) sed -i '/^graphics_api=/c\graphics_api=2' ${CONF_FILE};;
esac

# Disable Right Eye Rendering - default to false
sed -i '/^disable_right_eye_render\\default=/c\disable_right_eye_render\\default=false' ${CONF_FILE}

case "${DISABLE_RIGHT_EYE_RENDER}" in
  1) sed -i '/^disable_right_eye_render=/c\disable_right_eye_render=true' ${CONF_FILE};;
  *) sed -i '/^disable_right_eye_render=/c\disable_right_eye_render=false' ${CONF_FILE};;
esac

# Simulate 3DS GPU Timings - default to false
sed -i '/^simulate_3ds_gpu_timings\\default=/c\simulate_3ds_gpu_timings\\default=false' ${CONF_FILE}

case "${SIMULATE_3DS_GPU_TIMINGS}" in
  1) sed -i '/^simulate_3ds_gpu_timings=/c\simulate_3ds_gpu_timings=true' ${CONF_FILE};;
  *) sed -i '/^simulate_3ds_gpu_timings=/c\simulate_3ds_gpu_timings=false' ${CONF_FILE};;
esac

# Simulate Headphones Plugged - default to false
sed -i '/^simulate_headphones_plugged\\default=/c\simulate_headphones_plugged\\default=false' ${CONF_FILE}

case "${SIMULATE_HEADPHONES_PLUGGED}" in
  1) sed -i '/^simulate_headphones_plugged=/c\simulate_headphones_plugged=true' ${CONF_FILE};;
  *) sed -i '/^simulate_headphones_plugged=/c\simulate_headphones_plugged=false' ${CONF_FILE};;
esac

# QT platform - some device / screen combinations need xcb
case ${HW_DEVICE} in
    SM8550|SM8250)
        [[ "${DEVICE_HAS_DUAL_SCREEN}" = "true" ]] && export QT_QPA_PLATFORM=xcb
    ;;
    T618)
        # Mali-G52 (Bifrost v7) + PanVK advertises Vulkan 1.0 only; Azahar RF requires 1.1 and aborts with
        # "Vulkan 1.1 is required, but only 1.0 is supported by device!". With the override the game runs
        # (checked on RG405M: Cave Story title and menu render on both screens).
        export MESA_VK_VERSION_OVERRIDE=1.1
    ;;
esac

mkdir -p /storage/.local/share
if [ ! -e /storage/.local/share/azahar-rf ] || [ -L /storage/.local/share/azahar-rf ]; then
  ln -sfn "${CONF_DIR}" /storage/.local/share/azahar-rf
fi

# Run Azahar RF Emulator
if [ "${EMOUSE}" = "0" ]; then
  # Use base gptk file
  ${GPTOKEYB} azahar-rf -c ${CONF_DIR}/azahar-rf.gptk &
else
  # Combine base gptk file with mouse control gptk file, inserting line break in between
  cat ${CONF_DIR}/azahar-rf.gptk <(echo) ${CONF_DIR}/azahar-rf_mouse_addon.gptk > /tmp/azahar-rf.gptk
  ${GPTOKEYB} azahar-rf -c /tmp/azahar-rf.gptk &
fi

${EMUPERF} /usr/bin/azahar-rf "${1}"
kill -9 $(pidof gptokeyb)
