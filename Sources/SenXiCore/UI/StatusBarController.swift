import AppKit
import Combine
import SwiftUI

/// Manages the clean native macOS menu bar item (weather icon + city + temp/AQI, NO distracting dot)
/// and instant-open NSPopover + independent MapKit ClimateMapWindowController.
@MainActor
public final class StatusBarController: NSObject, NSPopoverDelegate {
    private let store: AirQualityStore
    private let mapWindowController: ClimateMapWindowController
    private let statusItem: NSStatusItem
    private let popover: NSPopover
    private var cancellables: Set<AnyCancellable> = []
    private var outsideClickMonitor: Any?

    public init(store: AirQualityStore) {
        self.store = store
        self.mapWindowController = ClimateMapWindowController(store: store)
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.popover = NSPopover()
        super.init()

        configurePopover()
        configureStatusButton()
        observeStoreChanges()
        updateStatusBarAppearance()
    }

    deinit {
        if let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }

    private func configurePopover() {
        let rootView = PopoverRootView(store: store) { [weak self] in
            self?.mapWindowController.toggleWindow()
        }
        let hosting = NSHostingController(rootView: rootView)
        hosting.sizingOptions = .preferredContentSize
        popover.contentViewController = hosting
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
    }

    private func configureStatusButton() {
        guard let button = statusItem.button else { return }
        button.imagePosition = .imageLeading
        button.target = self
        button.action = #selector(handleStatusButtonClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.toolTip = "森息 · 点击查看多城空气与天气（右键快捷操作）"
    }

    private func observeStoreChanges() {
        store.$settings
            .combineLatest(store.$cityStates)
            .receive(on: RunLoop.main)
            .sink { [weak self] _, _ in
                self?.updateStatusBarAppearance()
            }
            .store(in: &cancellables)
    }

    private func updateStatusBarAppearance() {
        guard let button = statusItem.button else { return }

        let city = store.selectedCity
        let snapshot = store.selectedCityState.snapshot

        let symbolName = snapshot?.weatherSymbol ?? "leaf.fill"
        if let symbolImage = NSImage(systemSymbolName: symbolName, accessibilityDescription: "森息") {
            let config = NSImage.SymbolConfiguration(pointSize: 12.5, weight: .medium)
            let configured = symbolImage.withSymbolConfiguration(config) ?? symbolImage
            configured.isTemplate = true
            button.image = configured
        }

        let aqiText = snapshot.map { "\($0.aqi)" } ?? "--"
        let tempText = snapshot?.roundedTempText ?? "--"

        let displayString: String
        switch store.settings.menuBarStyle {
        case .tempAndAQI:
            displayString = " \(city.name) \(tempText) · \(aqiText)"
        case .aqiOnly:
            displayString = " \(city.name) \(aqiText)"
        case .tempOnly:
            displayString = " \(city.name) \(tempText)"
        }

        let font = NSFont.monospacedDigitSystemFont(ofSize: 12.5, weight: .medium)
        button.attributedTitle = NSAttributedString(
            string: displayString,
            attributes: [.font: font]
        )
    }

    @objc private func handleStatusButtonClick(_ sender: NSStatusBarButton) {
        if let event = NSApp.currentEvent, event.type == .rightMouseUp {
            showContextMenu(for: sender)
            return
        }
        togglePopover(sender)
    }

    private func togglePopover(_ sender: NSStatusBarButton) {
        if popover.isShown {
            closePopover()
            return
        }

        let start = CFAbsoluteTimeGetCurrent()
        popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
        let openMs = (CFAbsoluteTimeGetCurrent() - start) * 1000.0

        store.handlePopoverOpened(openDurationMs: openMs)
        installOutsideClickMonitor()
    }

    private func closePopover() {
        popover.performClose(nil)
        removeOutsideClickMonitor()
    }

    private func installOutsideClickMonitor() {
        removeOutsideClickMonitor()
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.popover.isShown else { return }
                self.closePopover()
            }
        }
    }

    private func removeOutsideClickMonitor() {
        if let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
            outsideClickMonitor = nil
        }
    }

    public func popoverDidClose(_ notification: Notification) {
        removeOutsideClickMonitor()
    }

    private func showContextMenu(for button: NSStatusBarButton) {
        let menu = NSMenu()
        let refreshItem = NSMenuItem(title: "立即刷新全部城市", action: #selector(menuRefresh), keyEquivalent: "r")
        refreshItem.target = self
        menu.addItem(refreshItem)

        let mapItem = NSMenuItem(title: "打开实时气候地图", action: #selector(menuOpenMap), keyEquivalent: "m")
        mapItem.target = self
        menu.addItem(mapItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "退出森息", action: #selector(menuQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
        button.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func menuRefresh() {
        store.refreshAll(force: true)
    }

    @objc private func menuOpenMap() {
        mapWindowController.showWindow()
    }

    @objc private func menuQuit() {
        NSApplication.shared.terminate(nil)
    }
}

@MainActor
public final class SenXiAppDelegate: NSObject, NSApplicationDelegate {
    private var store: AirQualityStore?
    private var statusBarController: StatusBarController?

    public override init() {
        super.init()
    }

    public func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let store = AirQualityStore()
        self.store = store
        self.statusBarController = StatusBarController(store: store)
        store.performInitialAsyncRefreshIfNeeded()
    }
}
