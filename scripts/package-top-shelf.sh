#!/bin/sh
# Package the artwork for the selected app identity.
set -eu
source_dir="$PROJECT_DIR/TopShelf/Artwork"
destination="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH/Artwork"
case "$ASSETCATALOG_COMPILER_APPICON_NAME" in
    'Beta App Icon & Top Shelf Image') prefix=BannerBeta ;;
    'App Icon & Top Shelf Image') prefix=Banner ;;
    *) echo 'Unknown Top Shelf app icon identity' >&2; exit 1 ;;
esac
mkdir -p "$destination"
rm -f "$destination"/Banner-*.jpg
if [ "$prefix" = BannerBeta ]; then
    cp "$PROJECT_DIR/TopShelf/BannerBeta.jpg" "$destination/Banner-01-01.jpg"
    printf 'Packaged one Top Shelf image for %s\n' "$prefix"
    exit 0
fi
count=0
for file in "$source_dir/$prefix-"*.jpg; do
    [ -f "$file" ] || exit 1
    cp "$file" "$destination/${file##*/}"
    count=$((count + 1))
done
printf 'Packaged %s Top Shelf rotation images for %s\n' "$count" "$prefix"
