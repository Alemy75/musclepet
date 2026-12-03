#!/usr/bin/env bash
# Renders Art/placeholder/app-icon/app-icon-1024.svg to a 1024×1024 PNG without an alpha
# channel (App Store icons must be opaque). Quick Look draws the SVG (WebKit); a small Swift
# step flattens it onto an opaque bitmap. Run: Art/tools/app-icon-png.sh
set -euo pipefail
cd "$(dirname "$0")/../placeholder/app-icon"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
qlmanage -t -s 1024 -o "$tmp" app-icon-1024.svg > /dev/null 2>&1
[ -f "$tmp/app-icon-1024.svg.png" ] || { echo "Quick Look did not render the SVG" >&2; exit 1; }

swift - "$tmp/app-icon-1024.svg.png" app-icon-1024.png <<'SWIFT'
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: args[1]) as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
      let context = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0,
                              space: CGColorSpace(name: CGColorSpace.sRGB)!,
                              bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { exit(1) }
context.draw(image, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
guard let opaque = context.makeImage(),
      let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: args[2]) as CFURL,
                                                UTType.png.identifier as CFString, 1, nil) else { exit(1) }
CGImageDestinationAddImage(out, opaque, nil)
exit(CGImageDestinationFinalize(out) ? 0 : 1)
SWIFT
echo "wrote $(pwd)/app-icon-1024.png"
