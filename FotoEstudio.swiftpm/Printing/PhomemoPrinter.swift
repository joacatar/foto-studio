import CoreBluetooth
import UIKit

/// Prints stickers on the Phomemo mini printer over Bluetooth (BLE).
/// The first time, it connects to the first Phomemo it finds and remembers it.
/// All Bluetooth callbacks run on the main queue.
final class PhomemoPrinter: NSObject, ObservableObject {
    enum Status: Equatable {
        case bluetoothOff, idle, searching, connecting, ready, printing, failed
    }

    @Published private(set) var status: Status = .idle
    @Published private(set) var printerName: String?
    /// Bluetooth devices seen during the last search, so a grown-up can pick the printer by hand.
    @Published private(set) var nearby: [Nearby] = []

    struct Nearby: Identifiable, Equatable {
        let id: UUID
        var name: String
        var rssi: Int
    }
    private var seen: [UUID: CBPeripheral] = [:]

    /// Names Phomemo printers advertise (M02, M02S, M02 Pro, T02, M03, M04S, Q02...).
    /// Matched anywhere in the name (some units say "Mr.in_M02" or "Phomemo-M02").
    private static let nameParts = ["M02", "M03", "M04", "M110", "M120", "M220", "T02", "Q02", "PHOMEMO", "MR.IN", "PRINTER_M"]
    /// Services Phomemo printers advertise or use.
    private static let printerServices = [CBUUID(string: "FF00"), CBUUID(string: "18F0"), CBUUID(string: "AE30"), CBUUID(string: "FFE0")]
    /// The print characteristic used by Phomemo printers.
    private static let preferredWriteUUID = CBUUID(string: "FF02")

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var writeCharacteristic: CBCharacteristic?
    private var pending = Data()
    private var sendOffset = 0
    private var timeout: DispatchWorkItem?
    private var completion: ((Bool) -> Void)?
    private var servicesLeft = 0
    private var connectRequested = false

    private var savedID: UUID? {
        get { UserDefaults.standard.string(forKey: "phomemoID").flatMap(UUID.init(uuidString:)) }
        set { UserDefaults.standard.set(newValue?.uuidString, forKey: "phomemoID") }
    }

    override init() {
        super.init()
        printerName = UserDefaults.standard.string(forKey: "phomemoName")
        // Bluetooth starts only when printing is first used, so the permission
        // prompt doesn't appear on the kid's first launch.
    }

    private func ensureCentral() {
        if central == nil {
            central = CBCentralManager(delegate: self, queue: .main)
        }
    }

    // MARK: Public

    /// Prints a picture as a black-and-white sticker. `done` gets true when all data was sent.
    func print(_ image: UIImage, done: @escaping (Bool) -> Void) {
        guard status != .printing else { done(false); return }
        completion = done
        pending = PhomemoEncoder.encode(image)
        sendOffset = 0
        ensureCentral()
        startTimeout(seconds: 25)
        if writeCharacteristic != nil, peripheral?.state == .connected {
            beginSending()
        } else if central.state == .poweredOn {
            connect()
        }
        // Otherwise centralManagerDidUpdateState continues when Bluetooth is ready.
    }

    /// For the grown-up settings: connect now (or find a new printer).
    func connectNow() {
        ensureCentral()
        nearby = []
        seen = [:]
        startTimeout(seconds: 30)
        if central.state == .poweredOn { connect() } else { connectRequested = true }
    }

    /// A grown-up picked a device from the "nearby" list.
    func connect(to id: UUID) {
        ensureCentral()
        guard let p = seen[id] ?? central.retrievePeripherals(withIdentifiers: [id]).first else { return }
        startTimeout(seconds: 20)
        attach(p)
    }

    func forget() {
        if let p = peripheral { central?.cancelPeripheralConnection(p) }
        peripheral = nil
        writeCharacteristic = nil
        savedID = nil
        printerName = nil
        UserDefaults.standard.removeObject(forKey: "phomemoName")
        status = .idle
    }

    // MARK: Connection

    private func connect() {
        if let id = savedID, let known = central.retrievePeripherals(withIdentifiers: [id]).first {
            attach(known)
        } else if let already = central.retrieveConnectedPeripherals(withServices: Self.printerServices)
                    .first(where: { Self.looksLikePrinter($0.name ?? "") }) {
            // Already linked to the iPad (e.g. paired in Settings or used by another app).
            attach(already)
        } else {
            status = .searching
            central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
        }
    }

    private static func looksLikePrinter(_ name: String) -> Bool {
        let n = name.uppercased()
        return nameParts.contains { n.contains($0) }
    }

    private func attach(_ p: CBPeripheral) {
        central.stopScan()
        peripheral = p
        p.delegate = self
        status = .connecting
        central.connect(p, options: nil)
    }

    private func startTimeout(seconds: Double) {
        timeout?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.fail() }
        timeout = item
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: item)
    }

    private func fail() {
        timeout?.cancel()
        central?.stopScan()
        status = .failed
        pending = Data()
        let c = completion
        completion = nil
        c?(false)
    }

    // MARK: Sending

    private func beginSending() {
        guard !pending.isEmpty else { status = .ready; return }
        status = .printing
        // Allow ~1 second per 4 KB, the printer is slow.
        startTimeout(seconds: 20 + Double(pending.count) / 4000)
        sendNextChunks()
    }

    private func sendNextChunks() {
        guard status == .printing else { return }
        guard let p = peripheral, let ch = writeCharacteristic else { fail(); return }
        let withoutResponse = ch.properties.contains(.writeWithoutResponse)
        let type: CBCharacteristicWriteType = withoutResponse ? .withoutResponse : .withResponse
        let chunkSize = min(180, p.maximumWriteValueLength(for: type))

        if withoutResponse {
            // Send while the radio has room; peripheralIsReady(...) calls back for more.
            var sentThisRound = 0
            while sendOffset < pending.count, p.canSendWriteWithoutResponse, sentThisRound < 8 {
                let end = min(sendOffset + chunkSize, pending.count)
                p.writeValue(pending.subdata(in: sendOffset..<end), for: ch, type: .withoutResponse)
                sendOffset = end
                sentThisRound += 1
            }
            if sendOffset >= pending.count {
                finishSending()
            } else {
                // Small pause so the printer's buffer keeps up.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) { [weak self] in self?.sendNextChunks() }
            }
        } else {
            guard sendOffset < pending.count else { finishSending(); return }
            let end = min(sendOffset + chunkSize, pending.count)
            p.writeValue(pending.subdata(in: sendOffset..<end), for: ch, type: .withResponse)
            sendOffset = end
            // Continues in didWriteValueFor.
        }
    }

    private func finishSending() {
        timeout?.cancel()
        pending = Data()
        status = .ready
        let c = completion
        completion = nil
        c?(true)
    }
}

extension PhomemoPrinter: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            if status == .bluetoothOff { status = .idle }
            if !pending.isEmpty || connectRequested {
                connectRequested = false
                connect()
            }
        case .poweredOff, .unauthorized, .unsupported:
            status = .bluetoothOff
            if !pending.isEmpty { fail() }
        default:
            break
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? peripheral.name ?? ""
        let services = (advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? [])
        // Remember every named device, for the grown-ups' "pick it yourself" list.
        if !name.isEmpty {
            seen[peripheral.identifier] = peripheral
            if let i = nearby.firstIndex(where: { $0.id == peripheral.identifier }) {
                nearby[i].rssi = RSSI.intValue
            } else {
                nearby.append(Nearby(id: peripheral.identifier, name: name, rssi: RSSI.intValue))
            }
            nearby.sort { $0.rssi > $1.rssi }
        }
        let byService = services.contains { Self.printerServices.contains($0) }
        guard Self.looksLikePrinter(name) || byService else { return }
        attach(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        savedID = peripheral.identifier
        printerName = peripheral.name ?? nearby.first(where: { $0.id == peripheral.identifier })?.name ?? "Phomemo"
        UserDefaults.standard.set(printerName, forKey: "phomemoName")
        peripheral.discoverServices(nil)
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        fail()
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        writeCharacteristic = nil
        if status == .printing { fail() } else if status != .failed { status = .idle }
    }
}

extension PhomemoPrinter: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let services = peripheral.services, !services.isEmpty else { fail(); return }
        writeCharacteristic = nil
        servicesLeft = services.count
        for s in services { peripheral.discoverCharacteristics(nil, for: s) }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        servicesLeft -= 1
        guard writeCharacteristic == nil else { return }
        let all = peripheral.services?.flatMap { $0.characteristics ?? [] } ?? []
        if let ff02 = all.first(where: { $0.uuid == Self.preferredWriteUUID }) {
            // Phomemo's print channel.
            writeCharacteristic = ff02
        } else if servicesLeft <= 0 {
            // Unknown model: use the first writable characteristic of a short (vendor) service.
            writeCharacteristic = all.first { ch in
                let short = (ch.service?.uuid.uuidString.count ?? 99) <= 8
                return short && (ch.properties.contains(.writeWithoutResponse) || ch.properties.contains(.write))
            }
            if writeCharacteristic == nil { fail(); return }
        }
        guard writeCharacteristic != nil else { return }
        status = .ready
        if pending.isEmpty { timeout?.cancel() } else { beginSending() }
    }

    func peripheralIsReady(toSendWriteWithoutResponse peripheral: CBPeripheral) {
        if status == .printing { sendNextChunks() }
    }

    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        guard status == .printing else { return }
        if error != nil { fail() } else { sendNextChunks() }
    }
}
