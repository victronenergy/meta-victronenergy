DESCRIPTION = "VE system calculations"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE;md5=9b0a9609befce3122afcc444da0fe825"

inherit daemontools localsettings python-compile ve_package

UPSTREAM_CHECK_GITTAGREGEX = "(?P<pver>\S+)"
SRC_URI = " \
    gitsm://github.com/victronenergy/dbus-systemcalc-py.git;branch=master;protocol=https \
    file://com.victronenergy.system.conf \
    file://localsettings \
    file://batterysettings-dont-force-svs-for-pytes.patch \
    file://DESS-Replaced-bail-with-deactivate-call-instead-of-c.patch \
    file://dvcc-Only-apply-Pylontech-C-4-charge-current-floor-t.patch \
    file://add-Nucleo-to-list-of-devices-with-no-onboard-mkx.patch \
    file://set-a-ProductName-on-dbus.patch \
    file://batterysense-ignore-selected-temperature-sensor-when-STS-is-off.patch \
    file://batterysettings-force-settings-for-Dyness.patch \
    file://vedbus-don-t-lose-match-on-root-on-owner-change.patch;patchdir=ext/velib_python \
    file://dbusmonitor-skip-GetNameOwner-on-NameOwnerChanged.patch;patchdir=ext/velib_python \
    file://dbusmonitor-don-t-scan-a-service-twice-at-startup.patch;patchdir=ext/velib_python \
    file://dbusmonitor-handle-a-name-changing-hands-directly.patch;patchdir=ext/velib_python \
"
SRCREV = "999bd6665e7e1299c58e461d6342f64f90b48e67"
S = "${WORKDIR}/git"
PR = "7"

RDEPENDS:${PN} = " \
    localsettings \
    python3-core \
    python3-dbus \
    python3-pprint \
    python3-pygobject \
"

DAEMONTOOLS_RUN = "${@softlimit(d, data=100000000, stack=1000000, all=100000000)} ${bindir}/dbus_systemcalc.py"

do_install () {
    install -d ${D}${bindir}
    cp -r ${S}/* ${D}${bindir}
    rm -rf ${D}${bindir}/tests

    install -d ${D}/${sysconfdir}/dbus-1/system.d
    install -m 644 ${UNPACKDIR}/com.victronenergy.system.conf ${D}/${sysconfdir}/dbus-1/system.d
}
