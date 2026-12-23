#!/bin/bash
#
# RESUME DOWNLOAD DETAILS
# swupdate can retry and resume a broken download. See -t and -r arguments
# in do_swupdate call at end of this file.
#
# Implementation in swupdate:
# https://github.com/sbabic/swupdate/blob/master/corelib/downloader.c
#
# Note that it only resumes the download when kept running: after the
# swupdate process has stopped, for example because of a reboot, it will
# restart. Improving this, without adding an intermediate scratchpad on disk,
# is not straightforward: the download is streamed straight into ubifs on the
# CCGX, and re-opening an unfinished ubifs volume is not a good idea.
#
# Resuming while online file has changed:
# When a new version is made available, the venus-swu-[machine].swu file on
# the webserver is replaced with the newer one. Devices busy starting a
# resume after that should not accidentally resume the download with the new
# file. A waste of bandwidth and possible leads to installing and booting
# into a corrupt rootfs. (What type of CRC or hash does swupdate on the swu
# file after download?)
#
# This is prevented this by dowloading the file that contains its version
# in the name. Therefore the webserver should always have the latest file
# available under two names:
# venus-swu-[machine].swu
# venus-swu-[machine]-[build-date-time].swu
#
# Best sequence of installing the files on the webserver is:
# 1. venus-swu-[machine]-[build-date-time].swu
# 2. venus-swu-[machine].swu
# 3. rename or remove the old build-date-time file: force the running
#    downloads to cancel.

. $(dirname $0)/functions.sh

get_setting() {
    dbus-send --print-reply=literal --system --type=method_call \
              --dest=com.victronenergy.settings \
              "/Settings/System/$1" \
              com.victronenergy.BusItem.GetValue |
        awk '{ print $3 }'
}

get_string_setting() {
    dbus-send --print-reply --system --type=method_call \
              --dest=com.victronenergy.settings \
              "/Settings/System/$1" \
              com.victronenergy.BusItem.GetValue |
        sed -n 's/^ *variant *string "\(.*\)"$/\1/p'
}

get_machine_compat() {
    board=$(board-compat)

    while read compat machine; do
        if [ "$board" = "$compat" ]; then
            echo "$machine"
            return
        fi
    done <$(dirname $0)/machines.conf
}

get_swu_description() {
    if [ -f "$1" ]; then
        # local file
        cmd="head -n 10"
    else
        # url, probably
        cmd="curl -s -r 0-999 -m 30 --retry 3"
    fi

    $cmd "$1" |
        cpio --quiet -i --to-stdout sw-description 2>/dev/null
}

get_swu_version() {
    get_swu_description "$1" |
        sed -n '/venus-version/ {
            s/.*"\(.*\)".*/\1/
            p
            q
        }'
}

get_swu_compat() {
    get_swu_description "$1" |
        sed -n '/hardware-compatibility/ {
            s/.*\[\(.*\)\].*/\1/
            p
            q
        }'
}

is_compatible() {
    hwcompat=$(get_swu_compat "$1")

    if echo "$hwcompat" | grep -Fq "\"$(board-compat)\"" ; then
        return 0
    fi

    return 1
}

swu_status() {
    if [ "$offline" = y ]; then
        printf '%s\n' "$1" "" "$2" >$status_file
    else
        printf '%s\n' "$1" "$2" "" >$status_file
    fi
}

fetch_beta_feeds() {
    beta_feeds_json=$(curl -s -f -m 30 --retry 3 "${feeds_url}feeds.json" |
        jq -c -e '."beta-feeds" | objects' 2>/dev/null) && return
    beta_feeds_json='{}'
    return 1
}

write_beta_feeds() {
    # Hide hidden beta feeds ("hidden": true), unless selected.
    # Fields separated by \x1f, as read joins tabs, so drops an empty field.
    lines=$(printf '%s' "$beta_feeds_json" | jq -r --arg selected_beta_feed "$beta_feed" '
            def text: . // "" | tostring | gsub("[\t\r\n]"; " ");
            {candidate: {}} + . | to_entries[] |
            select(.key == "candidate" or
                   (.key | test("^beta-[a-z0-9-]+$")) and .value.closed == null and
                   ((.value.hidden | not) or .key == $selected_beta_feed)) |
            [.key, (.value | .name, .description, .link | text)] | join("\u001f")' |
        while IFS=$'\x1f' read -r id name description link; do
            version=$(get_swu_version "$feeds_url$id/images/$machine/$swu_base.swu")
            [ -n "$version" ] || continue
            printf '%s\t%s\t%s\t%s\t%s\n' "$id" "${version##* }" "$name" "$description" "$link"
        done)
    # One write, so that the GUI never shows half a list.
    printf '%s\n' "$lines" >$beta_feeds_file
}

# Check whether the beta feed this GX is set to is in feeds.json and not closed.
# If not: exit non-zero, and print why, unless feeds.json gives no reason.
beta_feed_exists_and_active() {
    ! printf '%s' "$beta_feeds_json" |
        jq -e -r --arg id "$1" '
            (.[$id] // {closed: "Beta feed \"\($id)\" does not exist. The regular beta has been selected instead."}) |
            .closed // empty | tostring'
}

status_file=/var/run/swupdate-status
feeds_url=https://updates.victronenergy.com/feeds/venus/
beta_feeds_file=/var/run/swupdate-beta-feeds

start_log

echo "*** Checking for updates ***"
echo "arguments: $@"
feed=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        -auto)
                 update=auto
                 auto=1
                 ;;
        -check)  update=2    ;;
        -update) update=1    ;;
        -delay)  delay=y     ;;
        -feed)
                 shift
                 feed="$1"
        ;;
        -force)  force=y     ;;
        -status-file)
                 shift
                 status_file="$1"
        ;;
        -swu)
                 shift
                 force=y
                 forceswu="$1"
                 update="1"
        ;;
        -swubase)
                 shift
                 swubase="$1"
        ;;
        -offline)offline=y   ;;
        -help)   help=y      ;;
        *)       echo "Invalid option $arg"
                 exit 1
                 ;;
    esac
    shift
done

if [ "$help" = y ]; then
    echo "check-updates.sh: wrapper script around swupdate"
    echo
    echo "Arguments:"
    echo "-auto        script will check automatic update setting in localsettings."
    echo "             use this when calling from cron or after boot."
    echo "-delay       sleep for a random delay before starting the download of"
    echo "             new image (to prevent thousands of units starting the"
    echo "             download at the same time)."
    echo "             use this when calling from cron or after boot."
    echo "-check       (only) check if there is a new version available."
    echo "-update      check and, when necessary, update."
    echo "-feed        set the feed to check. venus OS setting will be used if omitted."
    echo "-force       force downloading and installing the new image, even if its"
    echo "             version is older or same as already installed version."
    echo "-status-file use given file for status updates instead of /var/run/swupdate-status"
    echo "-swu url     forcefully install the swu from given url"
    echo "-swubase url use given url as a base, rather than the default:"
    echo "             https://updates.victronenergy.com/feeds/venus/[feed]/"
    echo "-offline search for updates on removable storage devices"
    echo "-help    this help"
    echo
    echo "Behaviour when called without any arguments is same as -update"
    exit
fi

if [ "${update:-auto}" = auto ]; then
    update=$(get_setting AutoUpdate)
    case $update in
        0) echo "Auto-update disabled, exit."
           exit
           ;;
        1) ;;
        2) ;;
        *) echo "Invalid AutoUpdate value $update, exit."
           exit 1
           ;;
    esac
fi

if [ "$delay" = y ]; then
    DELAY=$[ $RANDOM % 3600 ]
    echo "Sleeping for $DELAY seconds"
    sleep $DELAY
fi

# note: to prevent unexpected state updates in the status file,
# make sure only one process is running.
if ! lock; then
    echo "Can't get lock, other process already running? Exit."
    exit 1
fi
trap unlock EXIT

machine=$(cat /etc/venus/machine)
swu_name=$(cat /etc/venus/swu-name)
swu_base=${swu_name}-${machine}

find_swu() {
    # use wildcard to allow image variants such as -large
    swu_base="${swu_name}*-$1"

    for dev in /media/*; do
        # reverse order gives preference to an unversioned file
        # followed by that with the most recent timestamp if
        # multiple files exist
        #
        # MIND IT: There are ccgx and venusgx around which only check for
        # venus-swu-${machine}*.swu so don't make an incompatible ccgxv2 or
        # beaglebone-new MACHINE, since they are also accepted by the old ones.
        tryswu=$(ls -r $dev/${swu_base}-*.swu $dev/${swu_base}.swu 2>/dev/null | head -n1)
        if [ -f "$tryswu" ]; then
            echo "$tryswu"
            break
        fi
    done
}

if [[ $forceswu ]]; then
    echo "Updating to $forceswu"
    SWU="$forceswu"
    # The version is not known, since the stream might not support seeking,
    # like stdin for example. So as a best effort, use the url instead.
    swu_version="$forceswu"
elif [ "$offline" = y ]; then
    echo "Searching for update on SD/USB..."

    SWU="$(find_swu $machine)"
    if [ -n "$SWU" ]; then
        if ! is_compatible "$SWU"; then
            # Found a swu file that is not marked as compatible with
            # this board.

            # Check if this board is supported by old swu files
            # without hw compat tag.
            mcompat=$(get_machine_compat)

            if [ -z "$mcompat" ]; then
                # Old swu files not supported, abort
                SWU=""
            elif [ "$mcompat" != "$machine" ]; then
                # Old swu files have a different name, search for one
                SWU=$(find_swu $mcompat)
            fi
        fi
    fi

    if [ -n "$SWU" ]; then
        echo "Update found on $dev"
        feed="$dev"
    else
        echo "Update not found. Exit."
        swu_status -3
        exit 1
    fi
else
    if [ -z "$feed" ]; then
        feed=$(get_setting ReleaseType)

        case $feed in
            0) feed=release   ;;
            1) feed=candidate
               beta_release=y
               ;;
            2) feed=testing   ;;
            3) feed=develop   ;;
            *) echo "Invalid release type, exit."
                exit 1
                ;;
        esac
    fi

    imgtype=$(get_setting ImageType)

    case $imgtype in
        0) imgtype=       ;;
        1) imgtype=large  ;;
        *) echo "Invalid image type."
           exit 1
           ;;
    esac

    if [ ${imgtype:-normal} != $(cat /etc/venus/image-type) ]; then
        force=y;
    fi

    swu_base=${swu_name}${imgtype:+-}${imgtype}-${machine}

    # On Beta release, a beta feed can be chosen instead of candidate.
    if [ "$beta_release" = y ]; then
        # In the background, so that it doesn't delay the update check, and without
        # the script's output (fd 3: see start_log), so that the caller doesn't wait.
        fetch_beta_feeds && beta_feeds_read=y
        beta_feed=$(get_string_setting BetaFeed)
        write_beta_feeds >/dev/null 2>&1 3>&- &
        # The setting is part of the URL, so take no other feed than a beta feed.
        if [ -n "$beta_feed" ] && ! valid_beta_feed "$beta_feed"; then
            echo "Invalid beta feed $beta_feed, using candidate"
            beta_feed=
        fi
        # A feeds.json that can't be read changes nothing.
        if [ -n "$beta_feed" ] && [ "$beta_feeds_read" = y ] &&
                ! reason=$(beta_feed_exists_and_active "$beta_feed"); then
            echo "Beta feed $beta_feed is closed or doesn't exist, switching to candidate"
            $(dirname $0)/set-swu-feed.sh candidate
            name=$(printf '%s' "$beta_feeds_json" | jq -r --arg id "$beta_feed" '.[$id].name? // empty')
            notification=$(printf '2\tFirmware\t%s' \
                "${reason:-The beta feed \"${name:-$beta_feed}\" has closed. This GX is back on the regular beta.}")
            dbus-send --system --type=method_call --dest=com.victronenergy.platform \
                      /Notifications/Inject com.victronenergy.BusItem.SetValue variant:string:"$notification"
            beta_feed=
        fi
        feed=${beta_feed:-candidate}
    fi

    if [ -z "$swubase" ]; then
        swubase=${feeds_url}${feed}/
    fi

    URL_BASE=${swubase}images/${machine}
    SWU=${URL_BASE}/${swu_base}.swu
fi

if [[ -z $forceswu ]]; then
    echo "Retrieving latest version... (from $SWU)"
    swu_status 1

    cur_version=$(get_version)
    swu_version=$(get_swu_version "$SWU")

    if [ -z "$swu_version" ]; then
        echo "Unable to retrieve latest software version, exit."
        swu_status -1
        exit 1
    fi

    cur_build=${cur_version%% *}
    swu_build=${swu_version%% *}

    if [ "$offline" != y ]; then
        # change SWU url into the full name
        SWU=${URL_BASE}/${swu_base}-${swu_version// /-}.swu
    fi

    echo "installed: $cur_version"
    echo "available: $swu_version"

    if [ "$force" != y -a \( "${swu_build}" = "${cur_build}" -o "$auto" = "1" -a "${swu_build}" -le "${cur_build}" \) ]; then
        echo "No newer version available, exit."
        swu_status 0
        exit
    fi

    if [ "$update" != 1 ]; then
        swu_status 0 "$swu_version"
        exit
    fi
fi

altroot=$(get_altrootfs)

if [ -z "$altroot" ]; then
    echo "Unable to determine rootfs. Exit."
    swu_status -2 "$swu_version"
    exit 1
fi

echo "Starting swupdate to install version $swu_version ..."
swu_status 2 "$swu_version"

# backup rootfs is about to be replaced, remove its version entry
get_version >/var/run/versions

if [ -f "$SWU" ]; then
    swupdate_flags="-i"
else
    swupdate_flags="-t 30 -r 3 -d"
fi

hw_rev="$machine:$(board-compat)"
if do_swupdate -H "$hw_rev" -v $swupdate_flags "$SWU" -e "stable,copy$altroot"; then
    echo "do_swupdate completed OK. Rebooting"
    swu_status 3 "$swu_version"
    reboot
else
    echo "Error, do_swupdate stopped with exitcode $?, unlock and exit."
    swu_status -2 "$swu_version"
fi

