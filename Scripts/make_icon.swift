#!/usr/bin/swift
// Renders AppIcon.svg into a complete .iconset using macOS NSImage (native SVG support)
import AppKit
import Foundation

guard CommandLine.arguments.count == 3 else {
    fputs("Usage: make_icon.swift <input.svg> <output.iconset/>\n", stderr)
    exit(1)
}

let svgPath = CommandLine.arguments[1]
let outDir  = CommandLine.arguments[2]

guard let svg = NSImage(contentsOfFile: svgPath) else {
    fputs("Error: cannot load SVG at \(svgPath)\n", stderr)
    exit(1)
}

try FileManager.default.createDirectory(atPath: outDir,
    withIntermediateDirectories: true)

let sizes: [(name: String, px: Int)] = [
    ("icon_16x16",        16),
    ("icon_16x16@2x",     32),
    ("icon_32x32",        32),
    ("icon_32x32@2x",     64),
    ("icon_128x128",     128),
    ("icon_128x128@2x",  256),
    ("icon_256x256",     256),
    ("icon_256x256@2x",  512),
    ("icon_512x512",     512),
    ("icon_512x512@2x", 1024),
]

for (name, px) in sizes {
    let size = CGSize(width: px, height: px)
    let rendered = NSImage(size: size, flipped: false) { _ in
        svg.draw(in: NSRect(origin: .zero, size: size))
        return true
    }
    guard let tiff   = rendered.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png    = bitmap.representation(using: .png, properties: [:])
    else {
        fputs("Failed to render \(name)\n", stderr)
        continue
    }
    let dest = URL(fileURLWithPath: "\(outDir)/\(name).png")
    try png.write(to: dest)
    print("  \(name).png")
}
print("Done.")
