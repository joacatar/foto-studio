import UIKit

/// Turns a picture into the bytes the Phomemo M02/T02 family understands.
///
/// The protocol is not official. It comes from the community project
/// vivier/phomemo-tools (Bluetooth dumps of the M02): an ESC/POS-like header,
/// the image as "GS v 0" raster blocks of up to 255 lines, then a footer.
/// The print head is 384 dots wide (48 bytes per line, 203 dpi, 48 mm).
enum PhomemoEncoder {
    static let widthDots = 384
    static var bytesPerLine: Int { widthDots / 8 }

    static let header: [UInt8] = [
        0x1B, 0x40,             // ESC @   initialize
        0x1B, 0x61, 0x01,       // ESC a 1 center
        0x1F, 0x11, 0x02, 0x04  // Phomemo-specific (seen in every dump)
    ]

    static let footer: [UInt8] = [
        0x1B, 0x64, 0x02,       // ESC d 2  feed
        0x1B, 0x64, 0x02,
        0x1F, 0x11, 0x08,
        0x1F, 0x11, 0x0E,
        0x1F, 0x11, 0x07,
        0x1F, 0x11, 0x09
    ]

    static func encode(_ image: UIImage) -> Data {
        let (bits, height) = Dither.blackAndWhite(image, width: widthDots)
        var data = Data(header)
        var y = 0
        while y < height {
            let lines = min(255, height - y)
            data.append(contentsOf: [0x1D, 0x76, 0x30, 0x00,
                                     UInt8(bytesPerLine & 0xFF), UInt8(bytesPerLine >> 8),
                                     UInt8(lines & 0xFF), UInt8(lines >> 8)])
            data.append(bits[(y * bytesPerLine)..<((y + lines) * bytesPerLine)])
            y += lines
        }
        data.append(contentsOf: footer)
        return data
    }
}

/// Thermal printers can only print black dots. Floyd–Steinberg dithering
/// turns grays into dot patterns so photos still look like photos.
enum Dither {
    /// Returns packed 1-bit rows (1 = black, leftmost pixel in the highest bit) and the height.
    static func blackAndWhite(_ image: UIImage, width: Int) -> (Data, Int) {
        guard let cg = image.cgImage ?? render(image).cgImage, cg.width > 0 else { return (Data(), 0) }
        let height = max(1, Int((Double(cg.height) * Double(width) / Double(cg.width)).rounded()))

        // 1. Draw into an 8-bit gray buffer on white.
        var gray = [UInt8](repeating: 255, count: width * height)
        gray.withUnsafeMutableBytes { buffer in
            guard let ctx = CGContext(data: buffer.baseAddress, width: width, height: height,
                                      bitsPerComponent: 8, bytesPerRow: width,
                                      space: CGColorSpaceCreateDeviceGray(),
                                      bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return }
            ctx.setFillColor(gray: 1, alpha: 1)
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
            ctx.interpolationQuality = .high
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
        }

        // 2. Lighten a little (thermal paper prints dark) and dither.
        var values = gray.map { Float(pow(Double($0) / 255, 0.8) * 255) }
        let bytesPerRow = width / 8
        var out = Data(count: bytesPerRow * height)
        for y in 0..<height {
            for x in 0..<width {
                let i = y * width + x
                let old = values[i]
                let new: Float = old < 128 ? 0 : 255
                let err = old - new
                if new == 0 {
                    out[y * bytesPerRow + x / 8] |= UInt8(0x80 >> (x % 8))
                }
                if x + 1 < width { values[i + 1] += err * 7 / 16 }
                if y + 1 < height {
                    if x > 0 { values[i + width - 1] += err * 3 / 16 }
                    values[i + width] += err * 5 / 16
                    if x + 1 < width { values[i + width + 1] += err * 1 / 16 }
                }
            }
        }
        return (out, height)
    }

    private static func render(_ image: UIImage) -> UIImage {
        UIGraphicsImageRenderer(size: image.size).image { _ in image.draw(at: .zero) }
    }
}
