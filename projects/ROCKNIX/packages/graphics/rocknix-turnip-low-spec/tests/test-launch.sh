#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/../../../.." && pwd)
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
mkdir -p "$temp/low-spec"
printf 'azahar-rf\nppsspp\n' > "$temp/low-spec/emulators"
printf 'test\n' > "$temp/low-spec/libvulkan_freedreno.so"
printf '{}\n' > "$temp/low-spec/freedreno_icd.aarch64.json"
export TURNIP_DRIVER_ROOT="$temp" HW_ARCH=aarch64
source "$root/packages/rocknix/profile.d/101-gpu-functions"
setting=low-spec
get_setting() { printf '%s\n' "$setting"; }
rocknix_apply_vulkan_driver azahar-rf 3ds test
test "$VK_DRIVER_FILES" = "$temp/low-spec/freedreno_icd.aarch64.json"
test "$VK_ICD_FILENAMES" = "$VK_DRIVER_FILES"
setting=system
rocknix_apply_vulkan_driver azahar-rf 3ds test
test -z "${VK_DRIVER_FILES:-}" && test -z "${VK_ICD_FILENAMES:-}"
setting=low-spec
rocknix_apply_vulkan_driver ppsspp psp test
test "$VK_DRIVER_FILES" = "$temp/low-spec/freedreno_icd.aarch64.json"
rm "$temp/low-spec/libvulkan_freedreno.so"
rocknix_apply_vulkan_driver ppsspp psp test
test -z "${VK_DRIVER_FILES:-}" && test -z "${VK_ICD_FILENAMES:-}"
echo 'Low-Spec launch selection and fallback: PASS'
