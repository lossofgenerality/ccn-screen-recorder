// © Computational Classnotes · CC BY-NC-SA 4.0
// Recorder.swift — ScreenCaptureKit recording engine
//
// Video + *system* audio are captured directly from the OS by ScreenCaptureKit.
// By default the microphone is never opened, so there is no "second-hand" room sound.
// A microphone (e.g. a USB mic) can be added as an extra track when the user switches it on.

import AppKit
import AVFoundation
import ScreenCaptureKit

/// A region of one display, in points, top-left origin, relative to that display.
struct CaptureArea {
    let displayID: CGDirectDisplayID
    let rect: CGRect          // display-local, top-left origin (what SCStreamConfiguration.sourceRect expects)
    let globalFrame: CGRect   // AppKit global coordinates (used to draw the red frame while recording)
    let scale: CGFloat        // backing scale factor of that display
    let screenName: String
}

enum RecorderError: LocalizedError {
    case displayNotFound
    var errorDescription: String? {
        switch self {
        case .displayNotFound: return "The selected display is no longer available."
        }
    }
}

// State is guarded by `lock`; callbacks arrive on ScreenCaptureKit queues.
final class Recorder: NSObject, SCStreamDelegate, SCStreamOutput, SCRecordingOutputDelegate, @unchecked Sendable {

    private var stream: SCStream?
    private var recordingOutput: SCRecordingOutput?
    private var outputURL: URL?
    private let sampleQueue = DispatchQueue(label: "ScreenRecorder.samples")

    // Finish signalling (delegate callbacks arrive on arbitrary queues)
    private let lock = NSLock()
    private var finished = false
    private var waiter: CheckedContinuation<Void, Never>?
    private var recordingError: Error?

    /// Called on the main queue if capture stops without the user pressing Stop
    /// (e.g. they used the system "Stop Sharing" menu-bar control).
    var onUnexpectedStop: ((Error) -> Void)?

    // MARK: Start

    /// - micID: AVCaptureDevice.uniqueID of a microphone to add (e.g. a USB mic), or nil for system audio only.
    func start(area: CaptureArea?, fps: Int, url: URL, micID: String? = nil) async throws {
        resetState()

        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)

        let wantedID = area?.displayID ?? Self.mainDisplayID()
        guard let display = content.displays.first(where: { $0.displayID == wantedID })
                ?? content.displays.first else { throw RecorderError.displayNotFound }

        // Exclude this app's own windows (control panel, red frame) from the video.
        let myPID = ProcessInfo.processInfo.processIdentifier
        let me = content.applications.filter { $0.processID == myPID }
        let filter = SCContentFilter(display: display, excludingApplications: me, exceptingWindows: [])

        let cfg = SCStreamConfiguration()

        // --- Video ---
        let scale = area?.scale ?? CGFloat(filter.pointPixelScale)
        let rect = area?.rect ?? CGRect(x: 0, y: 0, width: CGFloat(display.width), height: CGFloat(display.height))
        if area != nil { cfg.sourceRect = rect }
        cfg.width  = Self.even(Int((rect.width  * scale).rounded()))
        cfg.height = Self.even(Int((rect.height * scale).rounded()))
        cfg.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(fps))
        cfg.showsCursor = true
        cfg.queueDepth = 6
        cfg.colorSpaceName = CGColorSpace.sRGB

        // --- Audio: internal system audio only ---
        cfg.capturesAudio = true                 // what the Mac is playing
        cfg.excludesCurrentProcessAudio = true   // not this app's own sounds
        if let micID {                           // optional extra mic track (USB mic etc.)
            cfg.captureMicrophone = true
            cfg.microphoneCaptureDeviceID = micID
        } else {
            cfg.captureMicrophone = false        // default: never the microphone
        }
        cfg.sampleRate = 48_000
        cfg.channelCount = 2

        let stream = SCStream(filter: filter, configuration: cfg, delegate: self)

        // Sample outputs are attached so both video and audio are delivered;
        // the samples themselves are written by SCRecordingOutput below.
        try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: sampleQueue)
        try stream.addStreamOutput(self, type: .audio, sampleHandlerQueue: sampleQueue)
        if micID != nil {
            try stream.addStreamOutput(self, type: .microphone, sampleHandlerQueue: sampleQueue)
        }

        // --- File writer (macOS 15+) ---
        let rc = SCRecordingOutputConfiguration()
        rc.outputURL = url
        rc.outputFileType = .mov
        rc.videoCodecType = .hevc
        let ro = SCRecordingOutput(configuration: rc, delegate: self)
        try stream.addRecordingOutput(ro)

        try await stream.startCapture()

        self.stream = stream
        self.recordingOutput = ro
        self.outputURL = url
    }

    // MARK: Stop

    /// Stops capture and waits until the movie file has been finalised.
    func stop() async throws -> URL? {
        guard let stream else { return nil }
        let url = outputURL
        try? await stream.stopCapture()
        await waitForFinish(timeout: 8)
        self.stream = nil
        self.recordingOutput = nil
        self.outputURL = nil
        let err = currentError()
        if let err { throw err }
        return url
    }

    private func waitForFinish(timeout: Double) async {
        await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
            if !registerWaiter(c) { c.resume(); return }
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { [weak self] in
                self?.signalFinished()
            }
        }
    }

    private func resetState() {
        lock.withLock { finished = false; recordingError = nil; waiter = nil }
    }

    private func currentError() -> Error? {
        lock.withLock { recordingError }
    }

    /// Returns false if recording already finished (caller resumes immediately).
    private func registerWaiter(_ c: CheckedContinuation<Void, Never>) -> Bool {
        lock.withLock {
            if finished { return false }
            waiter = c
            return true
        }
    }

    private func signalFinished() {
        let w: CheckedContinuation<Void, Never>? = lock.withLock {
            finished = true
            let w = waiter
            waiter = nil
            return w
        }
        w?.resume()
    }

    // MARK: SCStreamOutput (samples are consumed by SCRecordingOutput)

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {}

    // MARK: SCStreamDelegate

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        DispatchQueue.main.async { [weak self] in self?.onUnexpectedStop?(error) }
    }

    // MARK: SCRecordingOutputDelegate

    func recordingOutputDidStartRecording(_ recordingOutput: SCRecordingOutput) {}

    func recordingOutput(_ recordingOutput: SCRecordingOutput, didFailWithError error: Error) {
        lock.withLock { recordingError = error }
        signalFinished()
    }

    func recordingOutputDidFinishRecording(_ recordingOutput: SCRecordingOutput) {
        signalFinished()
    }

    // MARK: Helpers

    private static func even(_ v: Int) -> Int { max(2, v - (v % 2)) }

    static func mainDisplayID() -> CGDirectDisplayID {
        if let screen = NSScreen.main ?? NSScreen.screens.first {
            return screen.displayID
        }
        return CGMainDisplayID()
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        return (deviceDescription[key] as? NSNumber)?.uint32Value ?? CGMainDisplayID()
    }
}
