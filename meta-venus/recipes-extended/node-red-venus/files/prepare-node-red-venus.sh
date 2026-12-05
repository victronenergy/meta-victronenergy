#!/bin/sh

# Older version ran as root, so move / change the owner of the files
# if they are in the homedir of root.
NODE_RED_ROOT="/data/home/root/.node-red"
NODE_RED="/data/home/nodered/.node-red"

if [ ! -d /data/home/nodered ]; then
    mkdir -p /data/home/nodered
    chown nodered:nodered /data/home/nodered
fi

if [ ! -d $NODE_RED ] && [ -d $NODE_RED_ROOT ]; then
	chown -R nodered:nodered $NODE_RED_ROOT
	mv $NODE_RED_ROOT $NODE_RED
	sync
fi

STALE_PKG="$NODE_RED/node_modules/victron-vrm-api"
if [ -d "$STALE_PKG" ]; then
	STALE_VERSION=$(node -e "console.log(require('$STALE_PKG/package.json').version)" 2>/dev/null || echo "unknown")
	echo "Removing stale local victron-vrm-api installation (version $STALE_VERSION)..."
	rm -rf "$STALE_PKG"
fi

STALE_PKG="$NODE_RED/node_modules/node-red-contrib-s2"
if [ -d "$STALE_PKG" ]; then
	STALE_VERSION=$(node -e "console.log(require('$STALE_PKG/package.json').version)" 2>/dev/null || echo "unknown")
	echo "Removing stale local node-red-contrib-s2 installation (version $STALE_VERSION)..."
	rm -rf "$STALE_PKG"
fi

if [ ! -d "$NODE_RED/node_modules" ]; then
	mkdir -p "$NODE_RED/node_modules"
	chown nodered:nodered "$NODE_RED" "$NODE_RED/node_modules"
fi

# Venus OS ships the @victronenergy nodes. Block local installs of them with a
# directory only root can write to, not a file: when npm's hidden lock is out of
# date, npm reads node_modules, sees an empty tree at such a file and installs
# every package again, which can run a GX out of memory.
VICTRON_MODULES="$NODE_RED/node_modules/@victronenergy"
if [ "$(stat -c %U "$VICTRON_MODULES" 2>/dev/null)" != root ]; then
	rm -rf "$VICTRON_MODULES"
	mkdir "$VICTRON_MODULES"
fi

# npm installs the stale nodes again at every palette install while
# package.json lists them. A failure here must not keep Node-RED from starting.
if [ -f "$NODE_RED/package.json" ]; then
	node - "$NODE_RED/package.json" victron-vrm-api node-red-contrib-s2 <<'EOF' || true
const fs = require('fs')
const [file, ...stale] = process.argv.slice(2)
const pkg = JSON.parse(fs.readFileSync(file, 'utf8'))
const listed = stale.filter(name => pkg.dependencies?.[name])
if (listed.length) {
	listed.forEach(name => delete pkg.dependencies[name])
	fs.writeFileSync(file, JSON.stringify(pkg, null, 4) + '\n')
	console.log(`Removed ${listed.join(', ')} from ${file}`)
}
EOF
fi
