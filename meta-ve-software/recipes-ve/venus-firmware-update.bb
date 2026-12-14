DESCRIPTION = "Firmware update scripts"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

PACKAGE_ARCH = "${MACHINE_ARCH}"

inherit update-rc.d
inherit ve_package

RDEPENDS:${PN} = "\
    machine-runtime-conf \
"

RDEPENDS:${PN}:append:einstein = "\
    openocd \
"

SRC_URI = "\
    file://venus-firmware-update \
    file://init \
"

SRC_URI:append:einstein = "\
    file://cerbogx-samc21-can-adc.cfg \
"

SCRIPTDIR = "/usr/share/openocd/site"
FILES:${PN} += "${SCRIPTDIR}"

INITSCRIPT_NAME = "${BPN}"
INITSCRIPT_PARAMS = "start 95 S ."

do_install() {
    install -m 0755 -d ${D}${bindir}
    install -m 0755 ${UNPACKDIR}/venus-firmware-update ${D}${bindir}

    install -d ${D}${sysconfdir}/init.d
    install -m 0755 ${UNPACKDIR}/init ${D}${sysconfdir}/init.d/${BPN}
}

do_install:append:einstein() {
    install -m 0755 -d ${D}${SCRIPTDIR}
    install -m 0644 ${UNPACKDIR}/cerbogx-samc21-can-adc.cfg ${D}${SCRIPTDIR}
}
