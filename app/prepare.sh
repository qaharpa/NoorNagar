#!/bin/sh
# Puts the game's own files inside the app: the live 3D town. Run from the top of the project before building.
set -e
W=app/NoorNagar/web; rm -rf "$W"; mkdir -p "$W/new"
sed 's#<base href="../">##' new/index.html > "$W/index.html"
cp -R new/t3 "$W/new/"
cp -R img audio fonts names voice-en.json voice-ur.json voice-ar.json "$W/"
# the painted meals and errands belong to the old town, which the app does not have
rm -f "$W"/img/preview.jpg "$W"/img/icon-*.png "$W"/img/ml-* "$W"/img/er-*
du -sh "$W"
