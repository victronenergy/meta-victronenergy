LICENSE = "GPL-2.0-or-later"
LIC_FILES_CHKSUM = "file://Licenses/README;md5=a2c678cfd4a4d97135585cad908541c6"

COMPATIBLE_MACHINE = "sunxi"

PV = "2018.05-sunxi-v22"
SRC_URI = "https://github.com/victronenergy/u-boot/archive/v${PV}.tar.gz"
SRC_URI[sha256sum] = "95b8ee33d35fcc4a856bf13f04722e2a37e5a9ce8557a9ba1af77c0a2642a7a8"
INSANE_SKIP += "src-uri-bad"

S = "${UNPACKDIR}/u-boot-${PV}"
