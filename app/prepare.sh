#!/bin/sh
# Puts the game's own files inside the app. Run from the top of the project before building.
set -e
W=app/NoorNagar/web; rm -rf "$W"; mkdir -p "$W"
cp -R index.html img audio fonts names voice-en.json voice-ur.json voice-ar.json "$W/"
rm -f "$W"/img/preview.jpg "$W"/img/icon-*.png
du -sh "$W"
