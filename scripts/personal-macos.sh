#!/bin/bash
# Local macOS build. Never overwrite the official bundle or its CLI.
set -euo pipefail
cd "$(dirname "$0")/.."
id=com.nanagaisie.quietpersonal
app="Quiet Personal.app"
dest="/Applications/$app"
link="$HOME/.local/bin/quiet-personal"
if [[ ${1:-} != --package-only ]]; then
  cargo build --profile quick --locked --bin quiet_md --features gpui_platform/runtime_shaders,embed-xiaolai
fi
stage=$(mktemp -d "$PWD/target/personal.XXXXXX")
trap 'rm -rf "$stage"' EXIT
contents="$stage/$app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources" "$stage/icon.iconset"
install -m 755 target/quick/quiet_md "$contents/MacOS/quiet_md"
ln -s quiet_md "$contents/MacOS/quiet-personal"
version=$(awk -F'"' '/^version = / { print $2; exit }' Cargo.toml)
cat > "$contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Quiet Personal</string>
  <key>CFBundleDisplayName</key><string>Quiet Personal</string>
  <key>CFBundleIdentifier</key><string>$id</string>
  <key>CFBundleExecutable</key><string>quiet_md</string>
  <key>CFBundleIconFile</key><string>personal.icns</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleVersion</key><string>$version</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>NSDocumentsFolderUsageDescription</key><string>Store your personal notes in Documents/Quiet Personal.</string>
</dict></plist>
PLIST
plutil -lint "$contents/Info.plist"
swift - "$stage/icon.iconset" <<'SWIFT'
import AppKit
for side in [16,32,128,256,512] {
    for scale in [1,2] {
        let n = side * scale
        let b = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide:n, pixelsHigh:n, bitsPerSample:8, samplesPerPixel:4, hasAlpha:true, isPlanar:false, colorSpaceName:.deviceRGB, bytesPerRow:0, bitsPerPixel:0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:b)
        let factor = CGFloat(n)/1024
        NSGraphicsContext.current!.cgContext.scaleBy(x:factor, y:factor)
        let cover = NSBezierPath(roundedRect:NSRect(x:76,y:76,width:872,height:872), xRadius:200, yRadius:200)
        NSGradient(starting:NSColor(srgbRed:0.11,green:0.44,blue:0.40,alpha:1),ending:NSColor(srgbRed:0.02,green:0.16,blue:0.21,alpha:1))!.draw(in:cover,angle:-72)
        NSColor(srgbRed:1,green:0.97,blue:0.85,alpha:1).setFill()
        NSBezierPath(roundedRect:NSRect(x:272,y:201,width:480,height:622),xRadius:48,yRadius:48).fill()
        NSColor(srgbRed:0.12,green:0.34,blue:0.34,alpha:1).setFill()
        for (y,w) in [(654,263),(553,263),(452,170)] {
            NSBezierPath(roundedRect:NSRect(x:375,y:y,width:w,height:33),xRadius:16,yRadius:16).fill()
        }
        NSColor(srgbRed:0.94,green:0.53,blue:0.29,alpha:1).setFill()
        let ribbon=NSBezierPath()
        for point in [NSPoint(x:556,y:200),NSPoint(x:556,y:389),NSPoint(x:660,y:389),NSPoint(x:660,y:144),NSPoint(x:608,y:184),NSPoint(x:556,y:144)] {
            if ribbon.isEmpty { ribbon.move(to:point) } else { ribbon.line(to:point) }
        }
        ribbon.close(); ribbon.fill()
        NSGraphicsContext.current=nil
        let file="icon_\(side)x\(side)"+(scale==2 ? "@2x" : "")+".png"
        try b.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:CommandLine.arguments[1]).appendingPathComponent(file))
    }
}
SWIFT
iconutil -c icns "$stage/icon.iconset" -o "$contents/Resources/personal.icns"
codesign --force --sign "${PERSONAL_SIGN_IDENTITY:--}" --identifier "$id" "$stage/$app"
codesign --verify --strict --deep "$stage/$app"
if [[ -e "$link" || -L "$link" ]]; then
  [[ -L "$link" && $(readlink "$link") == "$dest/Contents/MacOS/quiet-personal" ]] || { echo "Another CLI exists at $link" >&2; exit 1; }
fi
if [[ -e "$dest" ]]; then
  [[ $(plutil -extract CFBundleIdentifier raw "$dest/Contents/Info.plist") == "$id" ]] || exit 1
  if pgrep -f "^$dest/Contents/MacOS/quiet_md" >/dev/null; then echo "Quit Quiet Personal before upgrading." >&2; exit 1; fi
  backup="$PWD/target/personal-backup-$(date +%s).app"
  mv "$dest" "$backup"
fi
mv "$stage/$app" "$dest" || { if [[ -n ${backup:-} ]]; then mv "$backup" "$dest"; fi; exit 1; }
mkdir -p "$HOME/.local/bin"
if [[ ! -L "$link" ]]; then ln -s "$dest/Contents/MacOS/quiet-personal" "$link"; fi
/usr/bin/codesign --verify --deep --strict "$dest"
"$link" --version
"$link" telemetry status
