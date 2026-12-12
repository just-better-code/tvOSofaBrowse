#!/bin/sh
# Package a single banner for the selected app identity.
set -eu
destination="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH"
case "$ASSETCATALOG_COMPILER_APPICON_NAME" in
    'Beta App Icon & Top Shelf Image') banner=BannerBeta ;;
    'App Icon & Top Shelf Image') banner=Banner ;;
    *) echo 'Unknown Top Shelf app icon identity' >&2; exit 1 ;;
esac
mkdir -p "$destination"
# Remove resources left by earlier incremental builds of the extension.
rm -f "$destination/BannerBeta.jpg" "$destination"/Artwork/Banner-*.jpg
cp "$PROJECT_DIR/TopShelf/$banner.jpg" "$destination/Banner.jpg"
printf 'Packaged Top Shelf image %s.jpg\n' "$banner"
