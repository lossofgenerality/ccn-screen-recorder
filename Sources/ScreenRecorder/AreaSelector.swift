// © Computational Classnotes · CC BY-NC-SA 4.0
// AreaSelector.swift — full-screen overlay for dragging out a capture rectangle
//
// Drag to select · Return = whole screen · Esc = cancel. Works on every display.

import AppKit

@MainActor
final class AreaSelector {
    private var windows: [NSWindow] = []
    private var completion: ((CaptureArea?) -> Void)?

    func begin(completion: @escaping (CaptureArea?) -> Void) {
        guard windows.isEmpty else { return }
        self.completion = completion

        for screen in NSScreen.screens {
            let w = OverlayWindow(contentRect: screen.frame, styleMask: .borderless,
                                  backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false
            w.isOpaque = false
            w.backgroundColor = .clear
            w.hasShadow = false
            w.level = .screenSaver
            w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            w.setFrame(screen.frame, display: false)

            let view = SelectionView(frame: NSRect(origin: .zero, size: screen.frame.size))
            view.onFinish = { [weak self] rect in self?.finish(screen: screen, viewRect: rect) }
            view.onCancel = { [weak self] in self?.end(nil) }
            w.contentView = view
            windows.append(w)
            w.orderFrontRegardless()
        }

        NSApp.activate(ignoringOtherApps: true)
        // Give keyboard focus to the overlay under the mouse.
        let mouse = NSEvent.mouseLocation
        let target = windows.first(where: { $0.frame.contains(mouse) }) ?? windows.first
        target?.makeKeyAndOrderFront(nil)
        target?.makeFirstResponder(target?.contentView)
    }

    private func finish(screen: NSScreen, viewRect r: CGRect) {
        let h = screen.frame.height
        // Snap to whole points.
        let local = CGRect(x: r.minX.rounded(), y: (h - r.maxY).rounded(),
                           width: r.width.rounded(), height: r.height.rounded())
        let global = CGRect(x: screen.frame.minX + local.minX,
                            y: screen.frame.maxY - local.maxY,
                            width: local.width, height: local.height)
        let area = CaptureArea(displayID: screen.displayID,
                               rect: local,
                               globalFrame: global,
                               scale: screen.backingScaleFactor,
                               screenName: screen.localizedName)
        end(area)
    }

    private func end(_ area: CaptureArea?) {
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
        let c = completion
        completion = nil
        c?(area)
    }
}

final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class SelectionView: NSView {
    var onFinish: ((CGRect) -> Void)?
    var onCancel: (() -> Void)?

    private var start: NSPoint?
    private var current: NSPoint?

    private var selection: CGRect? {
        guard let s = start, let c = current else { return nil }
        return CGRect(x: min(s.x, c.x), y: min(s.y, c.y),
                      width: abs(s.x - c.x), height: abs(s.y - c.y))
    }

    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }

    private func point(_ e: NSEvent) -> NSPoint {
        let p = convert(e.locationInWindow, from: nil)
        return NSPoint(x: min(max(p.x, 0), bounds.width), y: min(max(p.y, 0), bounds.height))
    }

    override func mouseDown(with e: NSEvent) {
        window?.makeKey()
        start = point(e); current = start
        needsDisplay = true
    }

    override func mouseDragged(with e: NSEvent) {
        current = point(e)
        needsDisplay = true
    }

    override func mouseUp(with e: NSEvent) {
        current = point(e)
        if let r = selection, r.width >= 16, r.height >= 16 {
            onFinish?(r)
        } else {
            start = nil; current = nil
            needsDisplay = true
        }
    }

    override func keyDown(with e: NSEvent) {
        switch e.keyCode {
        case 53: onCancel?()                 // Esc
        case 36, 76: onFinish?(bounds)       // Return / Enter → whole screen
        default: super.keyDown(with: e)
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.withAlphaComponent(0.40).setFill()
        bounds.fill()

        if let r = selection {
            NSColor.clear.setFill()
            r.fill(using: .copy)

            let border = NSBezierPath(rect: r.insetBy(dx: 0.5, dy: 0.5))
            border.lineWidth = 1.5
            border.setLineDash([6, 4], count: 2, phase: 0)
            NSColor.white.setStroke()
            border.stroke()

            let label = "\(Int(r.width)) × \(Int(r.height)) pt" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold),
                .foregroundColor: NSColor.white,
                .backgroundColor: NSColor.black.withAlphaComponent(0.65)
            ]
            let size = label.size(withAttributes: attrs)
            var origin = NSPoint(x: r.minX, y: r.minY - size.height - 6)
            if origin.y < 4 { origin.y = r.minY + 6 }
            label.draw(at: origin, withAttributes: attrs)
        }

        let hint = "Drag to select an area   ·   Return = whole screen   ·   Esc = cancel" as NSString
        let hAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 15, weight: .medium),
            .foregroundColor: NSColor.white
        ]
        let hs = hint.size(withAttributes: hAttrs)
        let pill = NSRect(x: (bounds.width - hs.width) / 2 - 16, y: bounds.height - hs.height - 70,
                          width: hs.width + 32, height: hs.height + 14)
        NSColor.black.withAlphaComponent(0.6).setFill()
        NSBezierPath(roundedRect: pill, xRadius: 10, yRadius: 10).fill()
        hint.draw(at: NSPoint(x: pill.minX + 16, y: pill.minY + 7), withAttributes: hAttrs)
    }
}

/// Thin red frame shown around the area while recording (not captured: the app excludes itself).
@MainActor
final class RecordingFrame {
    private var window: NSWindow?

    func show(around rect: CGRect) {
        hide()
        let f = rect.insetBy(dx: -3, dy: -3)
        let w = NSWindow(contentRect: f, styleMask: .borderless, backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        w.ignoresMouseEvents = true
        w.level = .statusBar
        w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        w.contentView = FrameView(frame: NSRect(origin: .zero, size: f.size))
        w.orderFrontRegardless()
        window = w
    }

    func hide() {
        window?.orderOut(nil)
        window = nil
    }

    private final class FrameView: NSView {
        override func draw(_ dirtyRect: NSRect) {
            let p = NSBezierPath(rect: bounds.insetBy(dx: 1.5, dy: 1.5))
            p.lineWidth = 3
            NSColor.systemRed.setStroke()
            p.stroke()
        }
    }
}
