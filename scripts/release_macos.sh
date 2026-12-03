#!/usr/bin/env bash
# Nâng phiên bản, build bản release macOS và cài đè vào /Applications.
#
# Cách dùng:
#   ./scripts/release_macos.sh            # 1.0.0+1 -> 1.0.1+2 (patch)
#   ./scripts/release_macos.sh minor      # 1.0.1+2 -> 1.1.0+3
#   ./scripts/release_macos.sh major      # 1.1.0+3 -> 2.0.0+4
#   ./scripts/release_macos.sh 1.2.3      # đặt đúng 1.2.3, build number +1
#   ./scripts/release_macos.sh keep       # giữ nguyên số phiên bản, chỉ build lại
set -euo pipefail

cd "$(dirname "$0")/.."
BUMP="${1:-patch}"

current=$(awk '/^version:/ {print $2}' pubspec.yaml)
name="${current%%+*}"
build="${current##*+}"
[[ "$build" == "$current" ]] && build=0
IFS=. read -r major minor patch <<<"$name"

case "$BUMP" in
  keep)  new="$current" ;;
  patch) new="$major.$minor.$((patch + 1))+$((build + 1))" ;;
  minor) new="$major.$((minor + 1)).0+$((build + 1))" ;;
  major) new="$((major + 1)).0.0+$((build + 1))" ;;
  [0-9]*.[0-9]*.[0-9]*) new="$BUMP+$((build + 1))" ;;
  *) echo "Tham số không hợp lệ: $BUMP (patch | minor | major | keep | x.y.z)"; exit 1 ;;
esac

if [[ "$new" != "$current" ]]; then
  awk -v v="$new" '/^version:/ {print "version: " v; next} {print}' pubspec.yaml > pubspec.yaml.tmp
  mv pubspec.yaml.tmp pubspec.yaml
fi
echo "Phiên bản: $current -> $new"

flutter pub get
flutter build macos --release

APP=$(find build/macos/Build/Products/Release -maxdepth 1 -name '*.app' | head -n 1)
[[ -z "$APP" ]] && { echo "Không tìm thấy file .app sau khi build"; exit 1; }
APP_NAME=$(basename "$APP")

# Tắt bản đang chạy (nếu có) rồi cài đè.
osascript -e "quit app \"${APP_NAME%.app}\"" >/dev/null 2>&1 || true
rm -rf "/Applications/$APP_NAME"
cp -R "$APP" /Applications/

# Bản zip để gửi cho máy khác.
mkdir -p dist
ZIP="dist/${APP_NAME%.app}-${new%%+*}-macos.zip"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"

echo
echo "Đã cài: /Applications/$APP_NAME (phiên bản $new)"
echo "File zip: $ZIP"
echo "Lưu ý: nếu app cần đọc cookies trình duyệt, kiểm tra lại quyền Full Disk Access cho $APP_NAME."
