SUMMARY = "Apps that are in the image and installed as the GX starts"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

inherit ve_package
inherit daemontools deploy

# The .gx-app files to install, in the preinstalled-apps folder next to this recipe.
PREINSTALLED_APPS ?= " \
    elfworkshop.gx-app \
    fireplacetv.gx-app \
    reindeerrush.gx-app \
"

SRC_URI = " \
    file://preinstall-apps.sh \
    ${@' '.join('file://' + app for app in d.getVar('PREINSTALLED_APPS').split())} \
"

RDEPENDS:${PN} = "venus-extension-manager"

DAEMONTOOLS_RUN = "${bindir}/preinstall-apps.sh"

do_install() {
    install -d ${D}${bindir}
    install -m 0755 ${UNPACKDIR}/preinstall-apps.sh ${D}${bindir}
    for app in ${PREINSTALLED_APPS}; do
        install -m 0644 ${UNPACKDIR}/$app ${D}${bindir}
    done
}

# The file the .swu leaves on /data, which asks for the apps to be installed.
do_deploy() {
    echo "Install the preinstalled apps at the next start." > ${DEPLOYDIR}/preinstalled-apps-pending
}
addtask deploy after do_install before do_build
