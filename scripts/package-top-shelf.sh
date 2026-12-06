#!/bin/sh
# Copy one identity's rotation into the built extension. The source catalog
# contains both appearances; tvOS needs only the selected app's artwork.
set -eu
source_dir="$PROJECT_DIR/TopShelf/Countdown"
destination="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH/Countdown"
case "$ASSETCATALOG_COMPILER_APPICON_NAME" in
    'Beta App Icon & Top Shelf Image') prefix=BannerBeta ;;
    'App Icon & Top Shelf Image') prefix=Banner ;;
    *) echo 'Unknown Top Shelf app icon identity' >&2; exit 1 ;;
esac
mkdir -p "$destination"
# Clear only generated artwork in the derived product before copying the set.
find "$destination" -maxdepth 1 -type f -name 'Banner*.jpg' -delete
count=0
for file in "$source_dir/$prefix-"*.jpg; do
    [ -f "$file" ] || exit 1
    cp "$file" "$destination/"
    count=$((count + 1))
done
printf 'Packaged %s Top Shelf rotation images for %s\n' "$count" "$prefix"
