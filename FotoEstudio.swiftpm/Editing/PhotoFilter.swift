import CoreImage
import CoreImage.CIFilterBuiltins

/// The 20 named filters of the "Colores" panel (plus Normal).
/// Each recipe follows the design's mockup (CSS filters), rebuilt with Core Image.
enum PhotoFilter: String, Codable, CaseIterable, Identifiable {
    case original
    case sol, atardecer, fuego, oro, dulce
    case oceano, hielo, menta, noche, sueno
    case arcoiris, neon, comic, pop, chicle
    case antiguo, sepia, pastel, destenido, bosque

    var id: String { rawValue }

    func name(_ lang: AppLanguage) -> String {
        let names: (es: String, en: String)
        switch self {
        case .original: names = ("Normal", "Normal")
        case .sol: names = ("Sol", "Sun")
        case .atardecer: names = ("Atardecer", "Sunset")
        case .fuego: names = ("Fuego", "Fire")
        case .oro: names = ("Oro", "Gold")
        case .dulce: names = ("Dulce", "Sweet")
        case .oceano: names = ("Océano", "Ocean")
        case .hielo: names = ("Hielo", "Ice")
        case .menta: names = ("Menta", "Mint")
        case .noche: names = ("Noche", "Night")
        case .sueno: names = ("Sueño", "Dream")
        case .arcoiris: names = ("Arcoíris", "Rainbow")
        case .neon: names = ("Neón", "Neon")
        case .comic: names = ("Cómic", "Comic")
        case .pop: names = ("Pop", "Pop")
        case .chicle: names = ("Chicle", "Bubblegum")
        case .antiguo: names = ("Antiguo", "Old")
        case .sepia: names = ("Sepia", "Sepia")
        case .pastel: names = ("Pastel", "Pastel")
        case .destenido: names = ("Desteñido", "Faded")
        case .bosque: names = ("Bosque", "Forest")
        }
        return lang == .es ? names.es : names.en
    }

    private enum Step {
        case saturate(Float), sepia(Float), brightness(CGFloat), hue(Float), contrast(Float), invert(CGFloat)
    }

    private var steps: [Step] {
        switch self {
        case .original: return []
        case .sol: return [.saturate(1.5), .sepia(0.25), .brightness(1.08)]
        case .atardecer: return [.sepia(0.45), .saturate(1.8), .hue(-15)]
        case .fuego: return [.saturate(2), .hue(-25), .contrast(1.1)]
        case .oro: return [.sepia(0.7), .saturate(1.4), .brightness(1.05)]
        case .dulce: return [.saturate(1.3), .hue(-40), .brightness(1.1)]
        case .oceano: return [.hue(25), .saturate(1.3)]
        case .hielo: return [.saturate(0.6), .hue(15), .brightness(1.15)]
        case .menta: return [.hue(60), .saturate(0.9), .brightness(1.08)]
        case .noche: return [.brightness(0.75), .hue(30), .saturate(1.2)]
        case .sueno: return [.saturate(0.7), .brightness(1.15), .contrast(0.9), .hue(-20)]
        case .arcoiris: return [.saturate(2.2), .contrast(1.1)]
        case .neon: return [.saturate(2.5), .contrast(1.3), .hue(90)]
        case .comic: return [.contrast(1.6), .saturate(1.6)]
        case .pop: return [.invert(0.15), .saturate(2), .hue(160)]
        case .chicle: return [.hue(-60), .saturate(1.6), .brightness(1.1)]
        case .antiguo: return [.sepia(0.6), .contrast(0.9)]
        case .sepia: return [.sepia(1)]
        case .pastel: return [.saturate(0.5), .brightness(1.2)]
        case .destenido: return [.saturate(0.4), .contrast(0.8), .brightness(1.1)]
        case .bosque: return [.hue(40), .saturate(1.2), .brightness(0.95)]
        }
    }

    func apply(to input: CIImage) -> CIImage {
        let extent = input.extent
        var image = input
        for step in steps {
            switch step {
            case .saturate(let s):
                let f = CIFilter.colorControls()
                f.inputImage = image
                f.saturation = s
                image = f.outputImage ?? image
            case .contrast(let c):
                let f = CIFilter.colorControls()
                f.inputImage = image
                f.contrast = c
                image = f.outputImage ?? image
            case .sepia(let amount):
                let f = CIFilter.sepiaTone()
                f.inputImage = image
                f.intensity = amount
                image = f.outputImage ?? image
            case .brightness(let b):
                // CSS brightness multiplies every channel.
                let f = CIFilter.colorMatrix()
                f.inputImage = image
                f.rVector = CIVector(x: b, y: 0, z: 0, w: 0)
                f.gVector = CIVector(x: 0, y: b, z: 0, w: 0)
                f.bVector = CIVector(x: 0, y: 0, z: b, w: 0)
                image = f.outputImage ?? image
            case .hue(let degrees):
                let f = CIFilter.hueAdjust()
                f.inputImage = image
                f.angle = degrees * .pi / 180
                image = f.outputImage ?? image
            case .invert(let amount):
                let k = 1 - 2 * amount
                let f = CIFilter.colorMatrix()
                f.inputImage = image
                f.rVector = CIVector(x: k, y: 0, z: 0, w: 0)
                f.gVector = CIVector(x: 0, y: k, z: 0, w: 0)
                f.bVector = CIVector(x: 0, y: 0, z: k, w: 0)
                f.biasVector = CIVector(x: amount, y: amount, z: amount, w: 0)
                image = f.outputImage ?? image
            }
        }
        return image.cropped(to: extent)
    }
}

/// "Colorear": the photo as black outlines on white, to print and color with crayons.
enum ColoringPage {
    static func make(from input: CIImage, thick: Bool) -> CIImage {
        let extent = input.extent
        let size = max(extent.width, extent.height)
        let smooth = input.applyingFilter("CIPhotoEffectMono")
            .applyingGaussianBlur(sigma: Double(size / 500))
            .cropped(to: extent)
        let f = CIFilter.lineOverlay()
        f.inputImage = smooth
        f.nrNoiseLevel = 0.06
        f.nrSharpness = 0.7
        f.edgeIntensity = 1.2
        f.threshold = 0.12
        f.contrast = 60
        let white = CIImage(color: .white).cropped(to: extent)
        var page = (f.outputImage ?? smooth).composited(over: white).cropped(to: extent)
        if thick {
            // Grow the dark lines.
            let grow = CIFilter.morphologyMinimum()
            grow.inputImage = page
            grow.radius = Float(max(1.5, size / 450))
            page = (grow.outputImage ?? page).cropped(to: extent)
        }
        return page
    }
}
