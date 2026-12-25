#!/bin/sh
# Installs the apps in the image after a firmware update, which leaves the file
# below on /data. At any other start there is no file and nothing is done, so
# an app that the user removes stays removed.

pending=/data/preinstalled-apps-pending

if [ -e $pending ]; then
    # Wait for venus-extension-manager to be running.
    until vem gx-app list > /dev/null 2>&1; do
        sleep 5
    done

    for file in /opt/victronenergy/preinstalled-apps/*.gx-app; do
        vem gx-app add "$file"
        vem gx-app enable "$(basename "$file" .gx-app)"
    done
    rm $pending
fi

# Done until the next start.
svc -d /service/preinstalled-apps
