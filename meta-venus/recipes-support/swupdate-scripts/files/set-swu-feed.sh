#!/bin/sh

if [ $# -eq 0 ]; then
	echo "Usage: $0 release|candidate|beta-<name>|testing|develop"
	exit 1
fi

. $(dirname $0)/functions.sh

echo "Switching swu feed to $1"

case $1 in
	release )
		dbus-send --system --type=method_call --dest=com.victronenergy.settings /Settings/System/ReleaseType com.victronenergy.BusItem.SetValue variant:int32:0
		;;
	candidate )
		dbus-send --system --type=method_call --dest=com.victronenergy.settings /Settings/System/ReleaseType com.victronenergy.BusItem.SetValue variant:int32:1
		dbus-send --system --type=method_call --dest=com.victronenergy.settings /Settings/System/BetaFeed com.victronenergy.BusItem.SetValue variant:string:""
		;;
	beta-* )
		if ! valid_beta_feed "$1"; then
			echo "Not a valid beta feed"
			exit 1
		fi
		dbus-send --system --type=method_call --dest=com.victronenergy.settings /Settings/System/ReleaseType com.victronenergy.BusItem.SetValue variant:int32:1
		dbus-send --system --type=method_call --dest=com.victronenergy.settings /Settings/System/BetaFeed com.victronenergy.BusItem.SetValue variant:string:"$1"
		;;
	testing )
		dbus-send --system --type=method_call --dest=com.victronenergy.settings /Settings/System/ReleaseType com.victronenergy.BusItem.SetValue variant:int32:2
		;;
	develop )
		dbus-send --system --type=method_call --dest=com.victronenergy.settings /Settings/System/ReleaseType com.victronenergy.BusItem.SetValue variant:int32:3
		;;
	*)
		echo "Not a valid parameter"
		;;
esac
