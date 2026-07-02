import AppKit
import MackeysCore
import SwiftUI

struct KeyRecorderView: NSViewRepresentable {
    @Binding var isRecording: Bool
    var onRecord: (KeyChord) -> Void

    func makeNSView(context: Context) -> RecorderNSView {
        let view = RecorderNSView()
        view.onRecord = onRecord
        return view
    }

    func updateNSView(_ nsView: RecorderNSView, context: Context) {
        nsView.onRecord = onRecord
        nsView.isRecording = isRecording
        if isRecording {
            DispatchQueue.main.async {
                nsView.window?.makeFirstResponder(nsView)
            }
        }
    }
}

final class RecorderNSView: NSView {
    var onRecord: ((KeyChord) -> Void)?
    var isRecording = false

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        guard isRecording, let keyChord = KeyChord(event: event) else {
            super.keyDown(with: event)
            return
        }

        onRecord?(keyChord)
    }
}
