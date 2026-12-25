#!/bin/sh
# D179: builds game/addons/snapgap_video/snapgap_video.aar (needs Java 17+, curl, zip; no Android Studio).
# Libraries (only to compile against) come from Maven Central: Godot's Android library and Robolectric's copy of Android.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
W=${1:-$(mktemp -d)}
M=https://repo1.maven.org/maven2/org
A=16-robolectric-13921718-i7
get() { [ -f "$W/$1" ] || curl -sSf -o "$W/$1" "$2"; }
get godot.aar $M/godotengine/godot/4.7.2.stable/godot-4.7.2.stable.aar
get android.jar $M/robolectric/android-all-instrumented/$A/android-all-instrumented-$A.jar
for J in sandbox shadowapi annotations; do get $J-4.18.jar $M/robolectric/$J/4.18/$J-4.18.jar; done
[ -f "$W/classes.jar" ] || unzip -qo "$W/godot.aar" classes.jar -d "$W"
CP="$W/android.jar:$W/classes.jar:$W/sandbox-4.18.jar:$W/shadowapi-4.18.jar:$W/annotations-4.18.jar"
rm -rf "$W/o" "$W/s" "$W/aar"; mkdir -p "$W/o" "$W/s" "$W/aar"
javac --release 17 -proc:none -cp "$CP" -d "$W/s" "$HERE"/stub/androidx/core/content/*.java
javac --release 17 -proc:none -cp "$CP:$W/s" -d "$W/o" "$HERE"/src/com/varala07studios/snapgapvideo/*.java
jar cf "$W/aar/classes.jar" -C "$W/o" .
cp "$HERE/AndroidManifest.xml" "$W/aar/"
: > "$W/aar/R.txt"
OUT="$HERE/../../game/addons/snapgap_video/snapgap_video.aar"
rm -f "$OUT"
(cd "$W/aar" && zip -qX "$OUT" AndroidManifest.xml classes.jar R.txt)
echo "built $OUT"
