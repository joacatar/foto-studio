import UIKit

/// Prints on any ordinary AirPrint printer. Once a grown-up has chosen the
/// printer in settings, the kid's tap prints right away with no dialog.
enum AirPrinter {
    /// The view to anchor popovers on iPad (the top-most screen, e.g. the editor).
    static var hostView: UIView? {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)
        var top = window?.rootViewController
        while let next = top?.presentedViewController, !next.isBeingDismissed {
            top = next
        }
        return top?.view
    }

    static func print(_ image: UIImage, color: Bool, printerURL: URL?, done: @escaping (Bool) -> Void) {
        let info = UIPrintInfo(dictionary: nil)
        info.jobName = "Foto Estudio"
        // .photo picks photo paper (e.g. 4x6) when the printer has it; grayscale saves color ink.
        info.outputType = color ? .photo : .photoGrayscale
        info.orientation = image.size.width > image.size.height ? .landscape : .portrait

        let controller = UIPrintInteractionController.shared
        controller.printInfo = info
        controller.printingItem = image

        if let printerURL {
            controller.print(to: UIPrinter(url: printerURL)) { _, completed, error in
                done(completed && error == nil)
            }
        } else if let view = hostView {
            // No saved printer yet: show the normal print dialog (a grown-up can pick one).
            let anchor = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
            controller.present(from: anchor, in: view, animated: true) { _, completed, error in
                done(completed && error == nil)
            }
        } else {
            done(false)
        }
    }

    /// Grown-up settings: choose the printer to use from now on.
    static func choosePrinter(current: URL?, chosen: @escaping (UIPrinter) -> Void) {
        let picker = UIPrinterPickerController(initiallySelectedPrinter: current.map { UIPrinter(url: $0) })
        guard let view = hostView else { return }
        let anchor = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        picker.present(from: anchor, in: view, animated: true) { picker, didSelect, _ in
            if didSelect, let printer = picker.selectedPrinter {
                chosen(printer)
            }
        }
    }
}
