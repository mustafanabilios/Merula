#if DEBUG
import Network
import SwiftUI

/// Debug builds only: plays Barq inside Merula for the workflow "Barq in Merula" and writes what happened to Documents/probe.log.
/// `-auto receive` and `-auto send` run Barq's own two-phone test, `-demo <screen>` shows one of its screens for a picture.
extension BarqHost {
    public static var isUnderTest: Bool { AutoTest.role != nil || Demo.isOn }

    public func openForTest() {
        introDone()
        open(from: .library)
    }

    /// Barq has just been opened with a film from the library.
    ///   send     to the phone on `-barqPort <n>`
    ///   android  pairs with `-barqCode barq://l?…`, sends the film, then waits for files
    ///   web      offers the film on the page for browsers, then waits for an upload
    public func probe(_ name: String) async {
        AppSettings.shared.onboarded = true
        AppSettings.shared.deviceName = "Merula"
        check("opened on Who gets it, with the film", await wait(20, until: { self.flow?.screen == .sendWho && self.flow?.selection.files.isEmpty == false }))
        guard let flow else { return }
        for file in flow.selection.files { note("to send: \(file.name) \(file.size)") }
        check("no lightning on the way to sending", !playsSplash)
        switch name {
        case "send": await send(flow)
        case "android": await android(flow)
        case "web": await web(flow)
        default: note("FAILED unknown probe")
        }
        let films = films
        note("arrived: \(films.map(\.lastPathComponent))")
        if films.isEmpty { close() } else { watch() }
        check("closed", await wait(5, until: { self.flow == nil }))
        check("nobody is looking for phones", PeerService.shared.mode == .off)
        check("the Android link is off", AndroidLink.shared.state == .idle)
        check("the page for browsers is off", WebShareCenter.shared.status == .stopped)
        check("the screen may sleep", !UIApplication.shared.isIdleTimerDisabled)
        note("CLOSED")
        await pause(6) // the script looks for open ports now
    }

    private func send(_ flow: Flow) async {
        let port = UInt16(UserDefaults.standard.integer(forKey: "barqPort"))
        let peer = PeerDevice(id: "R", name: "Receiver", endpoint: NWEndpointBox(endpoint: .hostPort(host: "127.0.0.1", port: .init(rawValue: port) ?? 47810)))
        TransferCenter.shared.send(flow.selection.take(), to: peer)
        await finish("sent")
    }

    private func android(_ flow: Flow) async {
        guard let code = UserDefaults.standard.string(forKey: "barqCode").flatMap(AndroidCode.init) else { return note("FAILED bad code") }
        flow.go(.android)
        AndroidLink.shared.connect(code)
        // Barq sends the chosen film by itself as soon as the phones are linked.
        check("paired", await wait(20, until: { AndroidLink.shared.state == .linked }))
        _ = await wait(10, until: { TransferCenter.shared.active != nil })
        await finish("sent to Android")
        TransferCenter.shared.dismissActive()
        note("WAITING FOR FILES")
        let center = TransferCenter.shared
        let came = await wait(60, until: { center.active?.direction == .received && center.active?.isFinal == true })
        check("received from Android: \(String(describing: center.active?.phase))", came && center.active?.phase == .done)
        note("LOOK")
        await pause(8) // the script takes a picture of what can be done now
    }

    private func web(_ flow: Flow) async {
        flow.go(.web)
        let web = WebShareCenter.shared
        _ = await wait(15, until: { web.status == .running && web.url != nil })
        note("URL \(web.url?.absoluteString ?? "none")")
        _ = await wait(60, until: { web.pending != nil })
        web.resolvePending(allow: true)
        note("allowed the browser")
        check("an upload has arrived", await wait(90, until: { web.uploads.contains(where: \.done) }))
        await pause(2)
    }

    private func finish(_ what: String) async {
        let center = TransferCenter.shared
        _ = await wait(150, until: { center.active?.isFinal ?? true })
        check(what, center.active?.phase == .done)
        if center.active?.phase != .done { note("\(String(describing: center.active?.phase))\n" + ConnectionLog.text.suffix(1500)) }
    }

    public func note(_ text: String) {
        let url = FileStore.documents.appendingPathComponent("probe.log")
        let before = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        try? (before + text + "\n").write(to: url, atomically: true, encoding: .utf8)
    }

    private func check(_ what: String, _ ok: Bool) { note((ok ? "OK " : "FAILED ") + what) }
    private func pause(_ seconds: Double) async { try? await Task.sleep(nanoseconds: UInt64(seconds * 1e9)) }

    private func wait(_ seconds: Double, until ready: () -> Bool) async -> Bool {
        let end = Date().addingTimeInterval(seconds)
        while Date() < end {
            if ready() { return true }
            await pause(0.1)
        }
        return ready()
    }
}
#endif
