#! /bin/sh

MAX_SIZE=1048576

rm_if_large() {
    file=$1

    size=$(stat -c %s "$file")

    if [ $size -gt $MAX_SIZE ]; then
        truncate -s 0 "$file"
    fi
}

find /data -maxdepth 2 -type f -name current.log | while read file; do
    rm_if_large "$file"
done

# npm never clears its cache. npm-with-clean-cache does that around installs by
# Signal K and Node-RED; this clears what was left before, or by npm over ssh.
# No npm runs yet at this point.
rm -rf /data/conf/signalk/.npm/_cacache /data/home/*/.npm/_cacache
