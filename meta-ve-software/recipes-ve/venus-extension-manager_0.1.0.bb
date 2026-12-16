SUMMARY = "Installs, updates and removes apps on Venus OS"
DESCRIPTION = "Publishes the installed apps as com.victronenergy.extensionmanager, and takes \
app files by hand (vem) or from a phone or browser through file exchange."

LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE;md5=876b44dded698736d08769eeb7c62258"

SRC_URI = " \
    gitsm://github.com/victronenergy/venus-extension-manager.git;branch=asyncio-rebuild;protocol=ssh;user=git \
    file://start-venus-extension-manager.sh \
"
SRCREV = "fe88f314b9352224e7cca01bb3a03ef38c8ab400"
S = "${WORKDIR}/git"

# A service template: venus-platform installs the service and restarts it
# when /Settings/Services/GxApps, the mode, changes.
inherit daemontools-template python-compile useradd ve_package

# Unpacking an app received from outside is untrusted work, so the extension
# manager runs as its own account. The run script prepares, as root, what
# it can't: the bind mount and the socket folder.
USERADD_PACKAGES = "${PN}"
GROUPADD_PARAM:${PN} = "vem"
USERADD_PARAM:${PN} = "--no-create-home --shell /bin/false -g vem vem"

DAEMONTOOLS_RUN = "${@softlimit(d, data=100000000, stack=1000000, all=100000000)} ${bindir}/start-venus-extension-manager.sh"

do_install() {
    oe_runmake -C ${S} install DESTDIR=${D} bindir=${bindir}
    install -m 0755 ${UNPACKDIR}/start-venus-extension-manager.sh ${D}${bindir}

    install -d ${D}${prefix}/bin
    ln -s ${bindir}/vem ${D}${prefix}/bin/vem

    # The socket and rate limit go in nginx's http context; the /exchange/
    # routes are included in the HTTP and HTTPS server blocks.
    install -d ${D}${sysconfdir}/nginx/conf.d ${D}${sysconfdir}/nginx/server.d
    install -m 0644 ${S}/nginx/venus-extension-manager-http.conf ${D}${sysconfdir}/nginx/conf.d/
    install -m 0644 ${S}/nginx/venus-extension-manager.conf ${D}${sysconfdir}/nginx/server.d/
}

FILES:${PN} += "${prefix}/bin/vem ${sysconfdir}/nginx"

RDEPENDS:${PN} = " \
    dbus-tools \
    localsettings \
    nginx \
    python3-asyncio \
    python3-compression \
    python3-core \
    python3-crypt \
    python3-ctypes \
    python3-dbus-fast \
    python3-html \
    python3-io \
    python3-json \
    python3-logging \
    python3-netclient \
    python3-netserver \
    python3-numbers \
    python3-threading \
"
