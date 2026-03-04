import CoreGraphics
import ImageIO
import Foundation

/// dHash (difference hash) for perceptual image similarity detection.
/// Uses CGImageSource + CGContext — zero external dependencies.
enum PerceptualHasher {
    private static let hashWidth = 9   // 9 pixels → 8 horizontal differences per row
    private static let hashHeight = 8  // 8 rows → 64-bit hash

    /// Compute dHash for an image at the given URL.
    /// Returns a 64-bit perceptual hash, or nil if the image cannot be loaded.
    static func dHash(for url: URL) -> UInt64? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            return nil
        }

        // Create 9x8 grayscale bitmap
        let colorSpace = CGColorSpaceCreateDeviceGray()
        guard let context = CGContext(
            data: nil,
            width: hashWidth,
            height: hashHeight,
            bitsPerComponent: 8,
            bytesPerRow: hashWidth,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else { return nil }

        // Draw image scaled down to 9x8
        context.interpolationQuality = .high
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: hashWidth, height: hashHeight))

        guard let data = context.data else { return nil }
        let pixels = data.bindMemory(to: UInt8.self, capacity: hashWidth * hashHeight)

        // Compute difference hash: for each pixel, set bit if left > right
        var hash: UInt64 = 0
        for row in 0..<hashHeight {
            for col in 0..<(hashWidth - 1) {
                let idx = row * hashWidth + col
                if pixels[idx] > pixels[idx + 1] {
                    let bit = row * (hashWidth - 1) + col
                    hash |= (1 << bit)
                }
            }
        }

        return hash
    }

    /// Hamming distance between two hashes (number of differing bits).
    /// Lower distance = more similar. 0 = perceptually identical.
    static func hammingDistance(_ a: UInt64, _ b: UInt64) -> Int {
        (a ^ b).nonzeroBitCount
    }
}
