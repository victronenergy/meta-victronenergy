include gui-v2.inc

# TEMP: the extension manager changes are not yet in an official
# GUIv2 release; the zip is the release of the tag on the fork.
SRC_URI = " \
	https://github.com/nmbath/gui-v2/releases/download/v1.4.8-extension-manager6/venus-webassembly.zip;downloadfilename=venus-webassembly-v1.4.8-extension-manager6.zip \
	file://calc-gui-v2-wasm-sha26.sh \
	file://localsettings \
"
SRC_URI[sha256sum] = "18aebbf245ff96e6119c66fb0a6189749f35b1da7c89cbe0e5f375d9c11e4188"
S = "${UNPACKDIR}/wasm"

inherit localsettings www

do_install() {
    make DESTDIR="${D}" PREFIX="${WWW_ROOT}/gui-v2" install
    install -d ${D}${bindir}
    install -m 755 ${UNPACKDIR}/calc-gui-v2-wasm-sha26.sh ${D}${bindir}
}

RDEPENDS:${PN} += "bash"
