#!/bin/zsh
# Yeni sürüm yayımlar:  ./yayimla.sh <sürüm no> "madde 1" "madde 2" ...
# Yalnızca derleyip bu Mac'e kurmak için:  YALNIZ_KUR=1 ./yayimla.sh <sürüm no>
# Önce main.swift içindeki YENILIKLER'e aynı sürümün maddelerini ekleyin.
# Kaynak bu klasördedir (git deposu, fthmrl/udf-to-pdf). Zip + surum.json GitHub'a ve OneDrive'a yayımlanır, bu Mac'e kurulur.
set -e
N=$1; shift
K=${0:A:h}; A="UDF to PDF.app"; Z="UdfToPdf-v$N.zip"
GH=~/.local/bin/gh; DEPO=fthmrl/udf-to-pdf
OD=~/Library/CloudStorage/OneDrive-Kişisel/AI/UDF\ TO\ PDF
T=$(mktemp -d); B=$T/yapi
mkdir -p "$B/$A/Contents/MacOS" "$B/$A/Contents/Resources"

swiftc -O "$K/main.swift" "$K/udf.swift" -target arm64-apple-macos12 -o "$B/$A/Contents/MacOS/udftopdf"
cp "$K/Info.plist" "$B/$A/Contents/Info.plist"
cp "$K/AppIcon.icns" "$B/$A/Contents/Resources/AppIcon.icns"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $N" -c "Set :CFBundleShortVersionString $N" "$B/$A/Contents/Info.plist"
codesign --force -s - "$B/$A"

kur() {
  rm -rf "/Applications/$A"; cp -R "$B/$A" /Applications/
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "/Applications/$A"
  /System/Library/CoreServices/pbs -update >/dev/null 2>&1 || true   # Finder → Hizmetler menüsü
}
if [[ -n $YALNIZ_KUR ]]; then kur; echo "v$N derlendi ve bu Mac'e kuruldu (yayımlanmadı)."; exit 0; fi

ditto -c -k --keepParent "$B/$A" "$T/$Z"
cp "$T/$Z" "$T/UdfToPdf.zip"   # sabit ad: README'deki tek satırlık kurulum hep son sürümü indirir
python3 -c 'import json,sys; n=int(sys.argv[1]); print(json.dumps({"surum":n,"dosya":f"UdfToPdf-v{n}.zip","notlar":sys.argv[2:]},ensure_ascii=False,indent=1))' "$N" "$@" > "$T/surum.json"

# GitHub: kaynak kodu gönder, sürümü zip + surum.json ile yayımla
git -C "$K" add -A
git -C "$K" -c user.name=fthmrl -c user.email=fthmrl@users.noreply.github.com commit -q -m "v$N" || true
git -C "$K" -c credential.helper= -c credential.helper="!$GH auth git-credential" push -q -u origin main
NOTLAR=$(for m in "$@"; do echo "- $m"; done)
$GH release create "v$N" "$T/$Z" "$T/UdfToPdf.zip" "$T/surum.json" -R $DEPO --title "v$N" --target main \
  --notes "$NOTLAR"$'\n\n'"**Kurulum:** \`$Z\` dosyasını indirin, açın, uygulamayı Programlar'a sürükleyip bir kez açın. Ayrıntılar README'de."

# OneDrive yedeği
mkdir -p "$OD"; cp "$T/$Z" "$OD/$Z"
kur
echo "v$N yayımlandı (GitHub + OneDrive) ve kuruldu."
