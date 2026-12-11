import CoreImage
import UIKit

/// Turns a photo plus its edits into pictures for the screen and for printing.
enum PhotoRenderer {
    static let context = CIContext(options: [.cacheIntermediates: false])

    /// Colors only: Varita, filter, black and white, and (optionally) the coloring page.
    static func process(_ image: UIImage, look: PhotoEdit.Look, coloring: Bool = false, thickLines: Bool = false) -> UIImage {
        guard let cg = image.cgImage else { return image }
        let input = CIImage(cgImage: cg)
        var ci = input
        if look.wand {
            for f in ci.autoAdjustmentFilters(options: [.redEye: false]) {
                f.setValue(ci, forKey: kCIInputImageKey)
                ci = f.outputImage ?? ci
            }
        }
        ci = look.filter.apply(to: ci)
        if look.blackWhite {
            ci = ci.applyingFilter("CIPhotoEffectMono")
        }
        if coloring {
            ci = ColoringPage.make(from: ci, thick: thickLines)
        }
        if ci === input { return image }
        guard let result = context.createCGImage(ci.cropped(to: input.extent), from: input.extent) else { return image }
        return UIImage(cgImage: result)
    }

    static func filtered(_ image: UIImage, _ filter: PhotoFilter) -> UIImage {
        process(image, look: PhotoEdit.Look(filter: filter, wand: false, blackWhite: false))
    }

    /// Final picture on a white background: colors, cut out in the shape, and the story underneath.
    static func compose(_ image: UIImage, edit: PhotoEdit, includeCaption: Bool,
                        coloring: Bool = false, thickLines: Bool = false, maxSide: CGFloat = 2000) -> UIImage {
        let picture = process(image, look: edit.look, coloring: coloring, thickLines: thickLines)
        let W = picture.size.width, H = picture.size.height
        guard W > 0, H > 0 else { return picture }

        let pictureSize: CGSize
        if edit.shape == .original {
            let scale = min(1, maxSide / max(W, H))
            pictureSize = CGSize(width: W * scale, height: H * scale)
        } else {
            let side = min(maxSide, min(W, H))
            pictureSize = CGSize(width: side, height: side)
        }

        let caption = edit.caption.trimmingCharacters(in: .whitespacesAndNewlines)
        let showCaption = includeCaption && !caption.isEmpty
        let margin = pictureSize.width * 0.04
        let font = Theme.uiFont(pictureSize.width * 0.065, .bold)
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineBreakMode = .byWordWrapping
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: UIColor.black, .paragraphStyle: paragraph]
        let textWidth = pictureSize.width - margin * 2
        let textHeight: CGFloat = showCaption
            ? ceil((caption as NSString).boundingRect(with: CGSize(width: textWidth, height: .greatestFiniteMagnitude),
                                                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                                                    attributes: attrs, context: nil).height)
            : 0
        let canvas = CGSize(width: pictureSize.width,
                            height: pictureSize.height + (showCaption ? textHeight + margin * 2 : 0))

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: canvas, format: format).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: canvas))

            let area = CGRect(origin: .zero, size: pictureSize)
            if edit.shape == .original {
                picture.draw(in: area)
            } else {
                ctx.cgContext.saveGState()
                ctx.cgContext.addPath(edit.shape.path(in: area).cgPath)
                ctx.cgContext.clip()
                picture.draw(in: fillRect(imageSize: picture.size, in: area, offsetX: edit.offsetX, offsetY: edit.offsetY))
                ctx.cgContext.restoreGState()
            }

            DecorationDrawing.draw(strokes: edit.strokes, stickers: edit.stickers, in: area, context: ctx.cgContext)

            if showCaption {
                (caption as NSString).draw(
                    with: CGRect(x: margin, y: pictureSize.height + margin, width: textWidth, height: textHeight),
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    attributes: attrs, context: nil)
            }
        }
    }

    /// Where to draw an image so it fills `area` (aspect fill), moved by offsets in -1...1.
    static func fillRect(imageSize: CGSize, in area: CGRect, offsetX: Double, offsetY: Double) -> CGRect {
        let scale = max(area.width / imageSize.width, area.height / imageSize.height)
        let w = imageSize.width * scale, h = imageSize.height * scale
        let x = area.minX + (area.width - w) / 2 + CGFloat(offsetX) * (w - area.width) / 2
        let y = area.minY + (area.height - h) / 2 + CGFloat(offsetY) * (h - area.height) / 2
        return CGRect(x: x, y: y, width: w, height: h)
    }
}
