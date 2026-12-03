#!/bin/bash -e

RK_SCRIPTS_DIR="${RK_SCRIPTS_DIR:-$(dirname "$(realpath "$0")")}"
RK_SDK_DIR="${RK_SDK_DIR:-$(realpath "$RK_SCRIPTS_DIR/../../../..")}"
RK_TOOLS_DIR="${RK_TOOLS_DIR:-$(realpath "$RK_SCRIPTS_DIR/../tools")}"
RK_UBUNTU_ARCH="${RK_UBUNTU_ARCH:-arm64}"
RK_UBUNTU_VERSION="${RK_UBUNTU_VERSION:-22.04.3}"

if findmnt -fnu -o OPTIONS -T "$RK_SCRIPTS_DIR" | grep -qE "nodev"; then
	echo -e "\e[35m"
	echo "Please remount to allow creating devices on the filesystem:"
	echo "sudo mount -o remount,dev $(findmnt -fnu -o TARGET -T "$RK_SCRIPTS_DIR")"
	echo -e "\e[0m"
	exit 1
fi

# The -d option is required to pack Ubuntu rootfs
if ! mke2fs -h 2>&1 | grep -wq "\-d"; then
	echo -e "\e[35m"
	echo "Your mke2fs is too old: $(mke2fs -V 2>&1 | head -n 1)"
	echo "Please update it:"
	"$RK_SCRIPTS_DIR/install-e2fsprogs.sh"
	echo -e "\e[0m"
	exit 1
fi

case "$RK_UBUNTU_ARCH" in
	arm64) QEMU_ARCH=aarch64 ;;
	armhf) QEMU_ARCH=arm ;;
	*)
		echo -e "\e[35m"
		echo "Unknown arch(RK_UBUNTU_ARCH): $RK_UBUNTU_ARCH!"
		echo -e "\e[0m"
		exit 1 ;;
esac

if ! command -v qemu-$QEMU_ARCH-static >/dev/null 2>&1; then
	echo -e "\e[35m"
	echo "can't find qemu-$QEMU_ARCH-static!"
	echo "Please fix it:"
	echo "sudo apt-get install binfmt-support qemu-user-static --reinstall"
	if [ "$(uname -m)" = x86_64 ]; then
		echo "sudo update-binfmts --disable qemu-$QEMU_ARCH 2>/dev/null"
		echo "sudo update-binfmts --unimport qemu-$QEMU_ARCH 2>/dev/null"
		echo "sudo rm -f /usr/bin/qemu-$QEMU_ARCH-static"
		echo "# Extracted from qemu-user-static_8.0.3+dfsg-4_amd64.deb"
		echo "sudo cp $RK_TOOLS_DIR/x86_64/qemu-$QEMU_ARCH-static /usr/bin/"
		echo "sudo update-binfmts --import qemu-$QEMU_ARCH 2>/dev/null"
		echo "sudo update-binfmts --enable qemu-$QEMU_ARCH 2>/dev/null"
	else
		echo "https://www.qemu.org/download/"
	fi
	echo "# NOTE: If it is running in Docker, do it in the host!"
	echo -e "\e[0m"
	exit 1
fi

# Verify the mirror source
if [ "$RK_UBUNTU_MIRROR" ]; then
	if [ "xy" == "x$RK_UBUNTU_BASE_ROOTFS_LOCAL" ]; then
		UBUNTU_BASE_ROOTFS_NAME="$RK_SDK_DIR/ubuntu/$RK_UBUNTU_MIRROR/ubuntu-base-$RK_UBUNTU_VERSION-base-$RK_UBUNTU_ARCH.tar.gz"
		if [ ! -f "$UBUNTU_BASE_ROOTFS_NAME" ]; then
			 echo -e "\e[35m"
			 echo "can't find $UBUNTU_BASE_ROOTFS_NAME!"
			 exit 1
		fi
	fi

	if [ "xy" == "x$RK_UBUNTU_BASE_ROOTFS_REMOTE" ]; then
		"$RK_SCRIPTS_DIR/check-network.sh" "$RK_UBUNTU_MIRROR" \
			"the Debian mirror source:\n$RK_UBUNTU_MIRROR"
	fi
fi
