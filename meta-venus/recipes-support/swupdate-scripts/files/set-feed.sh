#!/bin/sh

set -e

$(dirname "$0")/set-swu-feed.sh $1
$(dirname "$0")/resize2fs.sh

echo "Switching opkg feed to $1"
case $1 in
	beta-*)
		# A beta feed has the layout of candidate. venus.conf is a link to
		# the config of a feed: replace it, don't write through it.
		rm -f /etc/opkg/venus.conf
		sed "s|/feeds/venus/candidate/|/feeds/venus/$1/|" \
			/usr/share/venus-feed-configs/opkg-candidate.conf >/etc/opkg/venus.conf
		;;
	*)
		ln -sf /usr/share/venus-feed-configs/opkg-$1.conf /etc/opkg/venus.conf
		;;
esac
