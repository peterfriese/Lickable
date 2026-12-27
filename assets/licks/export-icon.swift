#!/usr/bin/env swift
// export-icon.swift — Official Lickable Liquid Glass Lollipop post-processor.
// Normalizes any generated squircle icon image onto a crisp 1024x1024 transparent PNG
// matching Apple's HIG icon grid (9.5% inset, 0.2237 corner radius) with zero edge fringe.
//
// Usage:
//   swift assets/licks/export-icon.swift <input-image> <output.png> [--size 1024]

import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

struct Options {
    let inputPath: String
    let outputPath: String
    let outputSize: Int
}

func parseArgs() -> Options {
    let args = Array(CommandLine.arguments.dropFirst())
    var positional: [String] = []
    var size = 1024

    var i = 0
    while i < args.count {
        let arg = args[i]
        if arg == "--size", i + 1 < args.count {
            guard let parsed = Int(args[i + 1]), parsed >= 64 else {
                fputs("Error: --size must be an integer >= 64\n", stderr)
                exit(2)
            }
            size = parsed
            i += 2
        } else if arg == "-h" || arg == "--help" {
            print("Usage: swift assets/licks/export-icon.swift <input-image> <output.png> [--size 1024]")
            exit(0)
        } else {
            positional.append(arg)
            i += 1
        }
    }

    guard positional.count == 2 else {
        fputs("Usage: swift assets/licks/export-icon.swift <input-image> <output.png> [--size 1024]\n", stderr)
        exit(2)
    }

    return Options(inputPath: positional[0], outputPath: positional[1], outputSize: size)
}

func loadCGImage(path: String) -> CGImage {
    let url = URL(fileURLWithPath: path)
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
          let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
        fputs("Error: Failed to load image at \(path)\n", stderr)
        exit(1)
    }
    return img
}

func detectSquircleBounds(in image: CGImage) -> CGRect {
    let w = image.width
    let h = image.height
    var data = [UInt8](repeating: 0, count: w * h * 4)
    let colorSpace = CGColorSpaceCreateDeviceRGB()

    guard let ctx = CGContext(
        data: &data,
        width: w,
        height: h,
        bitsPerComponent: 8,
        bytesPerRow: w * 4,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        fputs("Error: Failed to create bitmap analysis context\n", stderr)
        exit(1)
    }
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))

    func isBackground(_ x: Int, _ y: Int) -> Bool {
        let i = (y * w + x) * 4
        let alpha = data[i + 3]
        if alpha < 16 { return true }
        let lum = 0.299 * Double(data[i]) + 0.587 * Double(data[i + 1]) + 0.114 * Double(data[i + 2])
        return lum > 130.0
    }

    let midY = h / 2
    let midX = w / 2

    var left = 0
    while left < midX && isBackground(left, midY) { left += 1 }
    var right = w - 1
    while right > midX && isBackground(right, midY) { right -= 1 }
    var top = 0
    while top < midY && isBackground(midX, top) { top += 1 }
    var bottom = h - 1
    while bottom > midY && isBackground(midX, bottom) { bottom -= 1 }

    // 2px inset removes any bright studio-backdrop anti-aliasing fringe from JPEG inputs.
    let inset = 2
    let minX = CGFloat(min(left + inset, midX))
    let maxX = CGFloat(max(right - inset, midX + 1))
    let minY = CGFloat(min(top + inset, midY))
    let maxY = CGFloat(max(bottom - inset, midY + 1))

    return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
}

func exportTransparentSquircle(_ options: Options) {
    let source = loadCGImage(path: options.inputPath)
    let bounds = detectSquircleBounds(in: source)
    guard let cropped = source.cropping(to: bounds) else {
        fputs("Error: Failed to crop squircle bounds \(bounds)\n", stderr)
        exit(1)
    }

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: options.outputSize,
        height: options.outputSize,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        fputs("Error: Failed to allocate output context\n", stderr)
        exit(1)
    }
    ctx.interpolationQuality = .high

    // Standard Lickable icon grid: 9.5% margin per side, 0.2237 squircle corner ratio.
    let size = CGFloat(options.outputSize)
    let pad = round(size * 0.095)
    let drawRect = CGRect(x: pad, y: pad, width: size - pad * 2, height: size - pad * 2)
    let cornerRadius = min(drawRect.width, drawRect.height) * 0.2237
    let clipPath = CGPath(roundedRect: drawRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

    ctx.saveGState()
    ctx.addPath(clipPath)
    ctx.clip()
    ctx.draw(cropped, in: drawRect)
    ctx.restoreGState()

    guard let outputImage = ctx.makeImage() else {
        fputs("Error: Failed to finalize output CGImage\n", stderr)
        exit(1)
    }

    let outURL = URL(fileURLWithPath: options.outputPath)
    try? FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    guard let dest = CGImageDestinationCreateWithURL(outURL as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        fputs("Error: Failed to create PNG destination at \(options.outputPath)\n", stderr)
        exit(1)
    }
    CGImageDestinationAddImage(dest, outputImage, nil)
    guard CGImageDestinationFinalize(dest) else {
        fputs("Error: Failed to write PNG to \(options.outputPath)\n", stderr)
        exit(1)
    }

    print("Exported \(options.outputPath) (\(options.outputSize)x\(options.outputSize), cropped from \(bounds))")
}

exportTransparentSquircle(parseArgs())
