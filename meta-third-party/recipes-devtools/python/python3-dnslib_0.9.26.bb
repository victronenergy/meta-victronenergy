SUMMARY = "A Python library to encode/decode DNS wire-format packets"
HOMEPAGE = "https://github.com/paulc/dnslib"
SECTION = "devel/python"
LICENSE = "BSD-2-Clause"
LIC_FILES_CHKSUM = "file://LICENSE;md5=8d24d8757f793508dc751f2037c49333"

UPSTREAM_CHECK_GITTAGREGEX = "(?P<pver>\S+)"
SRC_URI = "git://github.com/paulc/dnslib.git;branch=master;protocol=https"
SRCREV = "e266b75fab4464350346200638dbd08c254b5b01"
S = "${WORKDIR}/git"

inherit setuptools3
