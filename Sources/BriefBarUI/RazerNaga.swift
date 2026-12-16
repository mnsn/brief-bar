import Foundation
import IOKit
import IOKit.usb
import IOKit.usb.IOUSBLib

/// The colors of a Razer Naga Trinity's three lights: its scroll wheel's, its logo's and its side buttons', where the
/// seven or twelve numbers of its side plate light as one.
package struct NagaColors: Sendable, Equatable {
    /// How bright a light's red, green and blue are, from 0, off, to 255.
    package struct Color: Sendable, Equatable {
        package var red: UInt8
        package var green: UInt8
        package var blue: UInt8

        package init(red: UInt8, green: UInt8, blue: UInt8) {
            self.red = red
            self.green = green
            self.blue = blue
        }

        package static let off = Color(red: 0, green: 0, blue: 0)
    }

    package var wheel: Color
    package var logo: Color
    package var side: Color

    package init(wheel: Color, logo: Color, side: Color) {
        self.wheel = wheel
        self.logo = logo
        self.side = side
    }

    static let off = NagaColors(wheel: .off, logo: .off, side: .off)
}

extension NagaColors.Color {
    /// What the logo's and the side buttons' LEDs take to look like this does on the scroll wheel's, as tuned on a
    /// Trinity: their green outshines their red, so where the two mix they take less green, and yellow, (255, 255, 0),
    /// which looks lime there, takes (255, 150, 0); and where blue leads they take a little green, so blue, (0, 0, 255),
    /// which looked purple on the side buttons, takes (0, 18, 255). Green and red alone stay as they are.
    var onLogoOrSide: NagaColors.Color {
        let red = Double(red), green = Double(green), blue = Double(blue)
        let tuned = green - min(red, green) * 105 / 255 + max(blue - max(red, green), 0) * 18 / 255
        return NagaColors.Color(red: self.red, green: UInt8(min(max(tuned.rounded(), 0), 255)), blue: self.blue)
    }
}

/// A mouse whose lights BriefBar sets: a Razer Naga Trinity, plugged in or not, or a test's stand-in.
@MainActor
package protocol NagaLighting: AnyObject {
    /// Sets its lights, now if it's plugged in, and keeps them set, as it's plugged in again, until `turnOff()`.
    func show(_ colors: NagaColors)
    /// Turns its lights off, before it returns, and stops setting them.
    func turnOff()
}

/// A Razer Naga Trinity's lights, set over USB as OpenRazer's driver sets them (github.com/openrazer/openrazer): a
/// frame of three colors, which the mouse shows until it's unplugged, and doesn't keep. BriefBar sends it in HID Set
/// Report requests on the mouse's default control pipe, to its first interface, its mouse's, without opening the mouse
/// or any of its HID interfaces: for that, macOS asks for Input Monitoring, which would let BriefBar read what you type.
/// Without the mouse it does nothing. It sets the lights as they change, a second after you plug the mouse in, and
/// again every two minutes, since the mouse may go back to its own lighting by itself: as you log in after the Mac
/// slept while a KVM switch had the mouse, it did a few seconds after its lights were set again. Setting the same
/// colors again doesn't show. In a test process it does nothing at all, so no test lights the Mac's mouse.
@MainActor
package final class RazerNagaTrinity: NagaLighting {
    private let usb = TrinityUSB()

    package init() {}

    package func show(_ colors: NagaColors) {
        guard !ThisMac.runsTests else { return }
        usb.show(colors)
    }

    package func turnOff() {
        usb.turnOff()
    }
}

/// Razer's 90-byte reports that set a Naga Trinity's lights, as OpenRazer's driver sends them.
package enum NagaReport {
    /// Puts the lights in the mode that shows a frame, which each frame needs first.
    static let frameMode = report(command: 0x02, arguments: [0x00, 0x00, 0x08, 0x00, 0x00, 0x00])

    /// A frame of colors, the scroll wheel's, the logo's, then the side buttons', which the mouse doesn't keep: the
    /// logo's and the side buttons' tuned to look as they do on the scroll wheel (`Color.onLogoOrSide`).
    package static func frame(_ colors: NagaColors) -> [UInt8] {
        let lights = [colors.wheel, colors.logo.onLogoOrSide, colors.side.onLogoOrSide]
        return report(command: 0x03, arguments: [0x00, 0x00, 0x00, 0x00, 0x02] + lights.flatMap { [$0.red, $0.green, $0.blue] })
    }

    /// A report in the lights' command class, 0x0F, with the transaction ID the Trinity takes them with, 0x1F: a
    /// status, the transaction ID, the packets left (two bytes), the protocol, the arguments' size, the class, the
    /// command, 80 bytes of arguments, then a checksum, the bytes from the packets left to the arguments' end XORed,
    /// and a byte left empty.
    private static func report(command: UInt8, arguments: [UInt8]) -> [UInt8] {
        var report = [UInt8](repeating: 0, count: 90)
        report[1] = 0x1F
        report[5] = UInt8(arguments.count)
        report[6] = 0x0F
        report[7] = command
        report.replaceSubrange(8..<8 + arguments.count, with: arguments)
        report[88] = report[2..<88].reduce(0, ^)
        return report
    }
}

/// What `RazerNagaTrinity` does, on a queue of its own, where everything here runs, one thing at a time: each USB
/// request waits a few milliseconds for the mouse.
private final class TrinityUSB: @unchecked Sendable {
    private let queue = DispatchQueue(label: "\(AppIdentity.bundleIdentifier).razer-naga")
    /// What sets the lights again every two minutes, while it sets them.
    private var refresh: DispatchSourceTimer?
    /// What tells it a Naga Trinity was plugged in, while it sets the lights.
    private var port: IONotificationPortRef?
    private var plugged: io_iterator_t = 0
    private var colors = NagaColors.off

    func show(_ colors: NagaColors) {
        queue.async { [self] in
            self.colors = colors
            if refresh == nil {
                let refresh = DispatchSource.makeTimerSource(queue: queue)
                refresh.schedule(deadline: .now() + .seconds(120), repeating: .seconds(120), leeway: .seconds(10))
                refresh.setEventHandler { [weak self] in self?.setAll() }
                refresh.resume()
                self.refresh = refresh
                watch()
            }
            setAll()
        }
    }

    /// Sets the lights again after `delay`, while it still sets them: once a mouse just plugged in is ready.
    func setAgain(after delay: DispatchTimeInterval) {
        queue.asyncAfter(deadline: .now() + delay) { [self] in
            if refresh != nil { setAll() }
        }
    }

    /// Turns the lights off, and stops setting them and hearing when a mouse is plugged in, before it returns.
    func turnOff() {
        queue.sync {
            guard let refresh else { return }
            refresh.cancel()
            self.refresh = nil
            colors = .off
            setAll()
            guard let port else { return }
            IOObjectRelease(plugged)
            plugged = 0
            IONotificationPortDestroy(port)
            self.port = nil
            // What `watch` kept for the notifications, which are over.
            Unmanaged.passUnretained(self).release()
        }
    }

    /// Hears when a Naga Trinity is plugged in, on `queue`.
    private func watch() {
        guard let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        IONotificationPortSetDispatchQueue(port, queue)
        // Kept until it stops hearing, for every notification till then.
        let context = Unmanaged.passRetained(self).toOpaque()
        let result = IOServiceAddMatchingNotification(
            port, kIOFirstMatchNotification, Self.matching(), { context, plugged in
                guard let context else { return }
                TrinityUSB.drain(plugged)
                // Once the mouse is ready for it.
                Unmanaged<TrinityUSB>.fromOpaque(context).takeUnretainedValue().setAgain(after: .seconds(1))
            }, context, &plugged
        )
        guard result == KERN_SUCCESS else {
            IONotificationPortDestroy(port)
            Unmanaged<TrinityUSB>.fromOpaque(context).release()
            Log.app.error("Can't hear when a Razer Naga Trinity is plugged in: \(Self.hex(result), privacy: .public)")
            return
        }
        self.port = port
        // The mice plugged in already, which `show` sets; and so it hears of the next.
        Self.drain(plugged)
    }

    /// Sets every Naga Trinity plugged in to `colors`: none, when there's none.
    private func setAll() {
        var mice: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, Self.matching(), &mice) == KERN_SUCCESS else { return }
        defer { IOObjectRelease(mice) }
        var mouse = IOIteratorNext(mice)
        while mouse != 0 {
            if let failure = Self.set(colors, on: mouse) {
                Log.app.error("Couldn't set a Razer Naga Trinity's lights: \(failure, privacy: .public)")
            }
            IOObjectRelease(mouse)
            mouse = IOIteratorNext(mice)
        }
    }

    /// Sends a mouse the mode that shows a frame, then the frame: why it couldn't, or nil.
    private static func set(_ colors: NagaColors, on mouse: io_service_t) -> String? {
        var plugIn: UnsafeMutablePointer<UnsafeMutablePointer<IOCFPlugInInterface>?>?
        var score: Int32 = 0
        let created = IOCreatePlugInInterfaceForService(mouse, deviceUserClient, plugInInterface, &plugIn, &score)
        guard created == kIOReturnSuccess, let plugIn else { return "no USB plug-in, \(hex(created))" }
        var device: UnsafeMutablePointer<UnsafeMutablePointer<IOUSBDeviceInterface>?>?
        let queried = withUnsafeMutablePointer(to: &device) {
            $0.withMemoryRebound(to: LPVOID?.self, capacity: 1) {
                plugIn.pointee?.pointee.QueryInterface(plugIn, CFUUIDGetUUIDBytes(deviceInterface), $0)
            }
        }
        IODestroyPlugInInterface(plugIn)
        guard queried == 0, let device, let usb = device.pointee?.pointee else { return "no USB device interface" }
        defer { _ = usb.Release(device) }
        for report in [NagaReport.frameMode, NagaReport.frame(colors)] {
            if let failure = send(report, to: device, through: usb) { return failure }
        }
        return nil
    }

    /// Sends a report with HID's Set Report, then reads what the mouse says of it with Get Report, until it's done with
    /// it: why it couldn't, or nil.
    private static func send(
        _ report: [UInt8], to device: UnsafeMutablePointer<UnsafeMutablePointer<IOUSBDeviceInterface>?>,
        through usb: IOUSBDeviceInterface
    ) -> String? {
        var report = report
        // A class request to an interface, from the Mac to the mouse.
        let sent = request(0x21, setReport, &report, to: device, through: usb)
        guard sent == kIOReturnSuccess else { return "Set Report, \(hex(sent))" }
        var answer = [UInt8](repeating: 0, count: report.count)
        for _ in 0..<3 {
            usleep(1_000)
            // From the mouse to the Mac.
            let read = request(0xA1, getReport, &answer, to: device, through: usb)
            guard read == kIOReturnSuccess else { return "Get Report, \(hex(read))" }
            // 1 is busy and 2 done; 3, 4 and 5 failed, timed out and not supported.
            if answer[0] != 1 { return answer[0] == 2 ? nil : "status \(answer[0])" }
        }
        return "busy"
    }

    /// A HID class request for feature report 0 of the mouse's first interface, with `data`.
    private static func request(
        _ type: UInt8, _ code: UInt8, _ data: inout [UInt8],
        to device: UnsafeMutablePointer<UnsafeMutablePointer<IOUSBDeviceInterface>?>, through usb: IOUSBDeviceInterface
    ) -> IOReturn {
        data.withUnsafeMutableBytes { bytes in
            var request = IOUSBDevRequest(
                bmRequestType: type, bRequest: code, wValue: 0x0300, wIndex: 0, wLength: UInt16(bytes.count),
                pData: bytes.baseAddress, wLenDone: 0
            )
            return usb.DeviceRequest(device, &request)
        }
    }

    private static let setReport: UInt8 = 0x09
    private static let getReport: UInt8 = 0x01

    /// The Naga Trinity: Razer's vendor ID and the Trinity's product ID.
    private static func matching() -> CFDictionary {
        let matching = IOServiceMatching("IOUSBHostDevice") as NSMutableDictionary
        matching["idVendor"] = 0x1532
        matching["idProduct"] = 0x0067
        return matching
    }

    private static func drain(_ iterator: io_iterator_t) {
        var service = IOIteratorNext(iterator)
        while service != 0 {
            IOObjectRelease(service)
            service = IOIteratorNext(iterator)
        }
    }

    // IOUSBLib's kIOUSBDeviceUserClientTypeID, kIOCFPlugInInterfaceID and kIOUSBDeviceInterfaceID, which Swift doesn't
    // import.
    private static var deviceUserClient: CFUUID {
        uuid(0x9D, 0xC7, 0xB7, 0x80, 0x9E, 0xC0, 0x11, 0xD4, 0xA5, 0x4F, 0x00, 0x0A, 0x27, 0x05, 0x28, 0x61)
    }
    private static var plugInInterface: CFUUID {
        uuid(0xC2, 0x44, 0xE8, 0x58, 0x10, 0x9C, 0x11, 0xD4, 0x91, 0xD4, 0x00, 0x50, 0xE4, 0xC6, 0x42, 0x6F)
    }
    private static var deviceInterface: CFUUID {
        uuid(0x5C, 0x81, 0x87, 0xD0, 0x9E, 0xF3, 0x11, 0xD4, 0x8B, 0x45, 0x00, 0x0A, 0x27, 0x05, 0x28, 0x61)
    }

    private static func uuid(_ b: UInt8...) -> CFUUID {
        CFUUIDGetConstantUUIDWithBytes(
            nil, b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], b[9], b[10], b[11], b[12], b[13], b[14], b[15]
        )
    }

    private static func hex(_ result: IOReturn) -> String {
        String(format: "0x%08x", UInt32(bitPattern: result))
    }
}
