SRC_URI = "git://github.com/empicano/aiomqtt.git;protocol=https;branch=main"
SRCREV = "c8f8248029dc1cad635bf0c6cb8df6227b0be1db"
S = "${WORKDIR}/git"
LICENSE = "BSD-3-Clause"
LIC_FILES_CHKSUM = "file://LICENSE;md5=a462083fa4d830bdcf8c22a8ddf453cf"

DEPENDS = "python3-hatchling-native"

inherit python_pep517 python_setuptools_build_meta

