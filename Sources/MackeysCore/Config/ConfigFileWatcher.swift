import Darwin
import Foundation

public final class ConfigFileWatcher {
    private let configURL: URL
    private let debounceInterval: TimeInterval
    private let queue: DispatchQueue
    private var source: DispatchSourceFileSystemObject?
    private var directoryDescriptor: CInt = -1
    private var debounceWorkItem: DispatchWorkItem?
    private var onChange: (() -> Void)?

    public init(
        configURL: URL,
        debounceInterval: TimeInterval = 0.25,
        queue: DispatchQueue = DispatchQueue(label: "mackeys.config-watcher")
    ) {
        self.configURL = configURL
        self.debounceInterval = debounceInterval
        self.queue = queue
    }

    deinit {
        stop()
    }

    public func start(onChange: @escaping () -> Void) {
        stop()
        self.onChange = onChange

        let directoryURL = configURL.deletingLastPathComponent()
        directoryDescriptor = open(directoryURL.path, O_EVTONLY)
        guard directoryDescriptor >= 0 else {
            return
        }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: directoryDescriptor,
            eventMask: [.write, .rename, .delete, .extend, .attrib],
            queue: queue
        )

        source.setEventHandler { [weak self] in
            self?.scheduleReload()
        }

        source.setCancelHandler { [weak self] in
            guard let self else {
                return
            }

            if self.directoryDescriptor >= 0 {
                close(self.directoryDescriptor)
                self.directoryDescriptor = -1
            }
        }

        self.source = source
        source.resume()
    }

    public func stop() {
        debounceWorkItem?.cancel()
        debounceWorkItem = nil
        source?.cancel()
        source = nil
        onChange = nil
    }

    public func notifyChangedForTesting() {
        scheduleReload()
    }

    private func scheduleReload() {
        debounceWorkItem?.cancel()

        let workItem = DispatchWorkItem { [weak self] in
            guard let self else {
                return
            }

            DispatchQueue.main.async {
                self.onChange?()
            }
        }

        debounceWorkItem = workItem
        queue.asyncAfter(deadline: .now() + debounceInterval, execute: workItem)
    }
}
