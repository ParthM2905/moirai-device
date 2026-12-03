#!/bin/bash -e

TARGET_DIR="$1"
[ "$TARGET_DIR" ] || exit 1

OVERLAY_DIR="$(dirname "$(realpath "$0")")"

message "Installing uboot env configuration to $TARGET_DIR..."
cd "$RK_SDK_DIR"

if [[ "$RK_DEFCONFIG" == *"emmc"* ]]; then
	device="emmc"
elif [[ "$RK_DEFCONFIG" == *"nand"* ]]; then
	device="nand"
else
	device="unknown"
fi

[ "$device" != "unknown" ] && $RK_RSYNC "$OVERLAY_DIR/$device/etc" "$TARGET_DIR/"
