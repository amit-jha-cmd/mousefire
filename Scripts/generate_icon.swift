#!/usr/bin/env swift
//
// generate_icon.swift — renders the MouseFire app icon at 1024×1024.
//
// Dependency-free (CoreGraphics + ImageIO only), so the icon is reproducible from
// source with `Scripts/make-icon.sh` and never checked in as an opaque binary blob
// without its generator. The mark: a fiery rounded tile, a faint 3×3 grid (the core
// interaction), and a bold white pointer aimed at the highlighted cell.
//
// Usage: swift Scripts/generate_icon.swift <output.png> [size]

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count >= 2 else {
    FileHandle.standardError.write("usage: generate_icon.swift <output.png> [size]\n".data(using: .utf8)!)
    exit(2)
}
let outPath = args[1]
let size = args.count >= 3 ? (Int(args[2]) ?? 1024) : 1024
let S = CGFloat(size)

let colorSpace = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(
    data: nil,
    width: size,
    height: size,
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    FileHandle.standardError.write("failed to create bitmap context\n".data(using: .utf8)!)
    exit(1)
}

// Work in a 0…1 unit square scaled by S so the design is resolution-independent.
func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * S, y: y * S) }
func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: colorSpace, components: [r, g, b, a])!
}

ctx.setShouldAntialias(true)
ctx.interpolationQuality = .high
ctx.clear(CGRect(x: 0, y: 0, width: S, height: S))

// ---- Rounded "squircle" tile with fiery gradient ----
// macOS Big Sur icon grid: art occupies ~824/1024 with continuous corners.
let inset: CGFloat = 100.0 / 1024.0
let tile = CGRect(x: inset * S, y: inset * S, width: (1 - 2 * inset) * S, height: (1 - 2 * inset) * S)
let radius = tile.width * 0.2237

let tilePath = CGPath(roundedRect: tile, cornerWidth: radius, cornerHeight: radius, transform: nil)

ctx.saveGState()
ctx.addPath(tilePath)
ctx.clip()
let grad = CGGradient(
    colorsSpace: colorSpace,
    colors: [rgb(1.00, 0.55, 0.10), rgb(1.00, 0.30, 0.05), rgb(0.86, 0.09, 0.20)] as CFArray,
    locations: [0.0, 0.55, 1.0]
)!
ctx.drawLinearGradient(grad, start: p(0.15, 0.9), end: p(0.85, 0.1), options: [])
ctx.restoreGState()

// Subtle top highlight for a bit of depth.
ctx.saveGState()
ctx.addPath(tilePath)
ctx.clip()
let sheen = CGGradient(
    colorsSpace: colorSpace,
    colors: [rgb(1, 1, 1, 0.22), rgb(1, 1, 1, 0.0)] as CFArray,
    locations: [0.0, 0.5]
)!
ctx.drawLinearGradient(sheen, start: p(0.5, 0.9), end: p(0.5, 0.5), options: [])
ctx.restoreGState()

// ---- Faint 3×3 grid inside the tile ----
ctx.saveGState()
ctx.addPath(tilePath)
ctx.clip()
let gridInset: CGFloat = 0.20
let g0 = gridInset, g1 = 1 - gridInset
let span = g1 - g0
ctx.setStrokeColor(rgb(1, 1, 1, 0.28))
ctx.setLineWidth(S * 0.006)
for i in 1...2 {
    let t = g0 + span * CGFloat(i) / 3.0
    ctx.move(to: p(g0, t)); ctx.addLine(to: p(g1, t))
    ctx.move(to: p(t, g0)); ctx.addLine(to: p(t, g1))
}
ctx.strokePath()

// Highlight the center-right cell the pointer aims at.
let cellW = span / 3.0
let hi = CGRect(x: (g0 + cellW) * S, y: (g0 + cellW) * S, width: cellW * S, height: cellW * S)
ctx.setFillColor(rgb(1, 1, 1, 0.16))
ctx.fill(hi)
ctx.restoreGState()

// ---- White pointer arrow aimed at the highlighted cell ----
// Points defined in y-up unit space with the tip at top; scaled and placed.
let arrow: [CGPoint] = [
    CGPoint(x: 0.00, y: 1.00), // tip
    CGPoint(x: 0.00, y: 0.28),
    CGPoint(x: 0.20, y: 0.47),
    CGPoint(x: 0.32, y: 0.18),
    CGPoint(x: 0.45, y: 0.24),
    CGPoint(x: 0.33, y: 0.52),
    CGPoint(x: 0.58, y: 0.52),
]
let arrowH: CGFloat = 0.40 * S            // arrow height in px
let arrowW = arrowH * 0.58
let originX = 0.40 * S                     // tip position
let originY = 0.70 * S
let path = CGMutablePath()
for (idx, pt) in arrow.enumerated() {
    let x = originX + pt.x * arrowW
    let y = originY - (1 - pt.y) * arrowH  // tip (y=1) sits at originY, body extends down
    if idx == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
}
path.closeSubpath()

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -S * 0.012), blur: S * 0.03, color: rgb(0, 0, 0, 0.35))
ctx.addPath(path)
ctx.setFillColor(rgb(1, 1, 1, 1))
ctx.fillPath()
ctx.restoreGState()

// Thin dark outline for crispness on bright backgrounds.
ctx.addPath(path)
ctx.setStrokeColor(rgb(0.55, 0.10, 0.05, 0.35))
ctx.setLineWidth(S * 0.006)
ctx.setLineJoin(.round)
ctx.strokePath()

// ---- Encode PNG ----
guard let image = ctx.makeImage() else {
    FileHandle.standardError.write("failed to render image\n".data(using: .utf8)!)
    exit(1)
}
let url = URL(fileURLWithPath: outPath)
guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
    FileHandle.standardError.write("failed to create image destination\n".data(using: .utf8)!)
    exit(1)
}
CGImageDestinationAddImage(dest, image, nil)
guard CGImageDestinationFinalize(dest) else {
    FileHandle.standardError.write("failed to write PNG\n".data(using: .utf8)!)
    exit(1)
}
print("wrote \(outPath) (\(size)×\(size))")
