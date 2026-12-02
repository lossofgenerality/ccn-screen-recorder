// © Computational Classnotes · CC BY-NC-SA 4.0
// App.swift — SwiftUI control panel

import AppKit
import AVFoundation
import SwiftUI

@main
struct ScreenRecorderApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup("Screen Recorder") {
            ContentView()
                .environmentObject(model)
        }
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About Screen Recorder") { CCN.showAboutPanel() }
            }
        }
    }
}

// MARK: - Computational Classnotes branding

enum CCN {
    static let copyright = "© Computational Classnotes · CC BY-NC-SA 4.0"
    static let site = "https://justice.compclassnotes.com/"

    /// Release, build and last update, stamped into Info.plist by build.sh, e.g.
    /// "Screen Recorder 1.1f · build 2026.12.02-1930 · updated 2 December 2026, 19:30 UTC".
    /// One release string for everything; no Git commit strings (common/working-practice.md).
    static var release: String { info("CCNRelease", "Screen Recorder unreleased") }
    static var build: String { info("CCNBuild", "unbuilt") }
    static var updated: String { info("CCNUpdated", "unbuilt") }
    static var version: String { "\(release) · build \(build) · updated \(updated)" }
    private static func info(_ key: String, _ fallback: String) -> String {
        Bundle.main.infoDictionary?[key] as? String ?? fallback
    }

    /// Logo bundled in Contents/Resources (falls back to the app icon).
    static var logo: NSImage {
        if let url = Bundle.main.url(forResource: "CCNLogo", withExtension: "png"),
           let img = NSImage(contentsOf: url) { return img }
        return NSApp.applicationIconImage ?? NSImage()
    }

    static func showAboutPanel() {
        let credits = """
        A Computational Classnotes production

        Principal Investigator — Lucval
        Editors — Dara, Lucia
        Software — FreeFormer
        Agent — Kirari-chan (キラリちゃん)

        \(site)
        """
        let para = NSMutableParagraphStyle()
        para.alignment = .center
        let attr = NSMutableAttributedString(string: credits, attributes: [
            .font: NSFont.systemFont(ofSize: 11),
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: para
        ])
        if let r = credits.range(of: site) {
            attr.addAttribute(.link, value: site, range: NSRange(r, in: credits))
        }
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "Screen Recorder",
            .applicationVersion: version,
            .version: "",
            .applicationIcon: logo,
            .credits: attr,
            NSApplication.AboutPanelOptionKey(rawValue: "Copyright"): copyright
        ])
        NSApp.activate(ignoringOtherApps: true)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

// MARK: - Model

struct MicDevice: Identifiable, Hashable {
    let id: String     // AVCaptureDevice.uniqueID
    let name: String
}

@MainActor
final class AppModel: ObservableObject {
    @Published var area: CaptureArea?
    @Published var fps = 60
    @Published var isRecording = false
    @Published var isBusy = false
    @Published var elapsed: TimeInterval = 0
    @Published var status = "Ready"
    @Published var lastFile: URL?
    @Published var useMic = false
    @Published var micID: String?
    @Published var mics: [MicDevice] = []

    private let recorder = Recorder()
    private let selector = AreaSelector()
    private let frame = RecordingFrame()
    private var timer: Timer?
    private var startDate: Date?

    init() {
        refreshMics()
        recorder.onUnexpectedStop = { [weak self] error in
            guard let self, self.isRecording else { return }
            Task { await self.stop(reason: error.localizedDescription) }
        }
    }

    var areaDescription: String {
        guard let a = area else {
            let name = (NSScreen.main ?? NSScreen.screens.first)?.localizedName ?? "main display"
            return "Whole screen · \(name)"
        }
        return "\(Int(a.rect.width)) × \(Int(a.rect.height)) pt at (\(Int(a.rect.minX)), \(Int(a.rect.minY))) · \(a.screenName)"
    }

    func selectArea() {
        selector.begin { [weak self] picked in
            guard let self else { return }
            if let picked { self.area = picked; self.status = "Area set" }
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func refreshMics() {
        let devices = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.microphone, .external], mediaType: .audio, position: .unspecified).devices
        mics = devices.map { MicDevice(id: $0.uniqueID, name: $0.localizedName) }
        if micID == nil || !mics.contains(where: { $0.id == micID }) {
            // Prefer an external (USB) mic over the built-in one.
            micID = (devices.first(where: { $0.deviceType == .external }) ?? devices.first)?.uniqueID
        }
    }

    private func micAllowed() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: return true
        case .notDetermined: return await AVCaptureDevice.requestAccess(for: .audio)
        default: return false
        }
    }

    func useWholeScreen() { area = nil; status = "Whole screen" }

    func toggle() {
        Task { isRecording ? await stop() : await start() }
    }

    func start() async {
        guard !isBusy, !isRecording else { return }
        isBusy = true
        defer { isBusy = false }
        status = "Starting…"
        let url: URL
        do { url = try Self.makeOutputURL() } catch { status = error.localizedDescription; return }

        var mic: String? = nil
        if useMic {
            guard await micAllowed() else {
                status = "Microphone permission needed: Privacy & Security → Microphone."
                return
            }
            mic = micID
        }

        do {
            try await recorder.start(area: area, fps: fps, url: url, micID: mic)
            isRecording = true
            startDate = Date()
            elapsed = 0
            status = mic == nil ? "Recording (system audio only)" : "Recording (system audio + microphone)"
            timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    guard let self, let s = self.startDate else { return }
                    self.elapsed = Date().timeIntervalSince(s)
                }
            }
            if let a = area { frame.show(around: a.globalFrame) }
        } catch {
            status = Self.describe(error)
        }
    }

    func stop(reason: String? = nil) async {
        guard isRecording else { return }
        isBusy = true
        defer { isBusy = false }
        status = "Saving…"
        timer?.invalidate(); timer = nil
        frame.hide()
        isRecording = false
        do {
            if let url = try await recorder.stop() {
                lastFile = url
                status = (reason.map { "Stopped: \($0). " } ?? "") + "Saved \(url.lastPathComponent)"
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        } catch {
            status = "Recording failed: \(error.localizedDescription)"
        }
    }

    func revealLast() {
        if let f = lastFile { NSWorkspace.shared.activateFileViewerSelecting([f]) }
    }

    func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }

    static func makeOutputURL() throws -> URL {
        let movies = FileManager.default.urls(for: .moviesDirectory, in: .userDomainMask)[0]
        let dir = movies.appendingPathComponent("Screen Recorder", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        return dir.appendingPathComponent("Recording \(f.string(from: Date())).mov")
    }

    static func describe(_ error: Error) -> String {
        let ns = error as NSError
        if ns.domain == "com.apple.ScreenCaptureKit.SCStreamErrorDomain" && ns.code == -3801 {
            return "Permission needed: allow this app under Privacy & Security → Screen & System Audio Recording, then relaunch."
        }
        return error.localizedDescription
    }
}

// MARK: - View

/// "Computational Classnotes" in the CCN's two colours (GitHub ccn-hoshino-and-colleagues, common/brand/README.md, 1.2):
/// "Computational" in ink #17202B and "Classnotes" in Orange Ink #A35206; on dark grounds #F2F4F7 and #FFB26B.
/// Bricolage Grotesque 700 is bundled in Contents/Resources (ATSApplicationFontsPath); the system font stands in without it.
struct CCNName: View {
    var size: CGFloat = 12

    private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        func rgb(_ v: UInt32) -> NSColor {
            NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
        }
        return Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? rgb(dark) : rgb(light)
        })
    }
    static let ink = adaptive(0x17202B, 0xF2F4F7)
    static let orange = adaptive(0xA35206, 0xFFB26B)

    var body: some View {
        HStack(spacing: size * 0.3) {
            Text("Computational").foregroundStyle(Self.ink)
            Text("Classnotes").foregroundStyle(Self.orange)
        }
        .font(.custom("BricolageGrotesque-Bold", size: size))
        .accessibilityElement(children: .combine)
    }
}

struct ContentView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(nsImage: CCN.logo)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 40, height: 40)
                    .onTapGesture { CCN.showAboutPanel() }
                    .help("About")
                VStack(alignment: .leading, spacing: 0) {
                    Text("Screen Recorder").font(.title3.bold())
                    CCNName()
                }
                if model.isRecording {
                    Circle().fill(.red).frame(width: 9, height: 9)
                }
                Spacer()
                Text(timeString(model.elapsed))
                    .font(.system(.title3, design: .monospaced))
                    .foregroundStyle(model.isRecording ? .red : .secondary)
            }

            GroupBox("Area") {
                VStack(alignment: .leading, spacing: 8) {
                    Text(model.areaDescription)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    HStack {
                        Button { model.selectArea() } label: {
                            Label("Select Area…", systemImage: "rectangle.dashed")
                        }
                        Button { model.useWholeScreen() } label: {
                            Label("Whole Screen", systemImage: "display")
                        }
                    }
                    .disabled(model.isRecording || model.isBusy)
                }
                .padding(4)
            }

            GroupBox("Options") {
                VStack(alignment: .leading, spacing: 8) {
                    Picker("Frame rate", selection: $model.fps) {
                        Text("30 fps").tag(30)
                        Text("60 fps").tag(60)
                    }
                    .pickerStyle(.segmented)
                    .disabled(model.isRecording)
                    Label("System audio: recorded internally",
                          systemImage: "speaker.wave.2.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Toggle(isOn: $model.useMic) {
                        Label("Also record microphone", systemImage: "mic.fill")
                    }
                    .disabled(model.isRecording)
                    if model.useMic {
                        HStack {
                            Picker("Mic", selection: $model.micID) {
                                ForEach(model.mics) { m in
                                    Text(m.name).tag(Optional(m.id))
                                }
                            }
                            Button {
                                model.refreshMics()
                            } label: { Image(systemName: "arrow.clockwise") }
                            .help("Rescan microphones (after plugging in a USB mic)")
                        }
                        .disabled(model.isRecording)
                    }
                }
                .padding(4)
            }

            Button(action: model.toggle) {
                Label(model.isRecording ? "Stop Recording" : "Start Recording",
                      systemImage: model.isRecording ? "stop.fill" : "record.circle.fill")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .controlSize(.large)
            .buttonStyle(.borderedProminent)
            .tint(model.isRecording ? .gray : .red)
            .keyboardShortcut("r", modifiers: [.command, .shift])
            .disabled(model.isBusy)

            HStack {
                Text(model.status)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                Spacer()
                if model.lastFile != nil {
                    Button("Show in Finder", action: model.revealLast).controlSize(.small)
                }
                Button("Permissions…", action: model.openPrivacySettings).controlSize(.small)
            }

            Divider()
            Link("\(CCN.version)\n\(CCN.copyright)", destination: URL(string: CCN.site)!)
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(18)
        .frame(width: 420)
        .onAppear {
            // Keep the panel above other windows (it is excluded from the recording anyway).
            DispatchQueue.main.async {
                NSApp.windows.forEach { $0.level = .floating }
            }
        }
    }

    private func timeString(_ t: TimeInterval) -> String {
        let s = Int(t)
        return String(format: "%02d:%02d:%02d", s / 3600, (s / 60) % 60, s % 60)
    }
}
