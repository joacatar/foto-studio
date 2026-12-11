// swift-tools-version: 5.9

// Foto Estudio: an iPad app for a 4-year-old photographer.
// Open this folder ("the kidStudio.swiftpm") in Xcode on the Mac, pick your team
// under Signing, plug in the iPad and press Run.

import PackageDescription
import AppleProductTypes

let package = Package(
    name: "Foto Estudio",
    platforms: [
        .iOS("17.0")
    ],
    products: [
        .iOSApplication(
            name: "Foto Estudio",
            targets: ["AppModule"],
            bundleIdentifier: "com.example.fotoestudio",
            teamIdentifier: "",
            displayVersion: "1.0",
            bundleVersion: "1",
            appIcon: .placeholder(icon: .camera),
            accentColor: .presetColor(.pink),
            supportedDeviceFamilies: [
                .pad
            ],
            supportedInterfaceOrientations: [
                .landscapeRight,
                .landscapeLeft
            ],
            capabilities: [
                .microphone(purposeString: "Tu peque usa el micrófono para contar la historia de su foto."),
                .speechRecognition(purposeString: "Foto Estudio convierte la voz de tu peque en el texto de su foto."),
                .bluetoothAlways(purposeString: "Foto Estudio usa Bluetooth para imprimir pegatinas en la impresora Phomemo."),
                .photoLibraryAdd(purposeString: "Foto Estudio guarda las fotos de tu peque en Fotos cuando un adulto lo pide.")
            ]
        )
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            path: "."
        )
    ]
)
