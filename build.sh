#!/bin/sh
# Compiles the native module and puts the release archives in dist/.
set -eu
cd "$(dirname "$0")"
${CC:-cc} -shared -fPIC -O2 -s -Wall -Wextra -fvisibility=hidden motels_hotels/src/script_pack.c -o motels_hotels/libmotels_hotels.so -lpthread
rm -rf dist
mkdir -p dist/pengvin
cp -r motels_hotels dist/pengvin/
cp README.md LICENSE dist/pengvin/motels_hotels/
if [ -d licenses ]; then cp -r licenses dist/pengvin/motels_hotels/; fi
(cd dist/pengvin && zip -qrX ../motels-and-hotels-1.0.14-pengvin.zip motels_hotels)
mkdir -p dist/vise/scripts/motels_hotels
cp -r motels_hotels/scripts/. dist/vise/scripts/
cp README.md LICENSE dist/vise/scripts/motels_hotels/
if [ -d licenses ]; then cp -r licenses dist/vise/scripts/motels_hotels/; fi
(cd dist/vise && zip -qrX ../motels-and-hotels-1.0.14-vise-scripts.zip scripts)
rm -rf dist/pengvin dist/vise
