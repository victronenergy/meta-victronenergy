DESCRIPTION = "Run an npm command, and clear npm's cache before and after it"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

inherit allarch

SRC_URI = "file://npm-with-clean-cache"
S = "${S_UNUSED}"

do_install() {
    install -d ${D}${bindir}
    install -m 0755 ${UNPACKDIR}/npm-with-clean-cache ${D}${bindir}
}
