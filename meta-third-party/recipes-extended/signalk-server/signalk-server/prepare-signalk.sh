#!/bin/bash

CONF="/data/conf/signalk"

if [ ! -d $CONF ]; then
    mkdir -p $CONF -m 700
fi
# it was 755, so keep this.
chmod 700 $CONF

# Note: -h is needed to prevent errors when trying to change dangling symlinks
chown -Rh signalk:signalk $CONF
