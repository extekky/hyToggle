import AppKit

struct VPNConfig {
    let name: String
    let path: String
    let server: String
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var hysteriaProcess: Process?
    var isConnected = false
    var activeConfig: VPNConfig?
    var configs: [VPNConfig] = []

    let configDir = NSHomeDirectory() + "/.config/hysteria"

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        scanConfigs()
        updateIcon(connected: false)
        buildMenu()
    }

    func applicationWillTerminate(_ notification: Notification) {
        if isConnected {
            hysteriaProcess?.terminate()
            hysteriaProcess?.waitUntilExit()
            setSystemProxy(enabled: false)
        }
    }

    func scanConfigs() {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(atPath: configDir) else { return }

        configs = files
            .filter { $0.hasSuffix(".yaml") || $0.hasSuffix(".yml") }
            .sorted()
            .map { filename in
                let path = configDir + "/" + filename
                let name = filename
                    .replacingOccurrences(of: ".yaml", with: "")
                    .replacingOccurrences(of: ".yml", with: "")
                    .replacingOccurrences(of: "config", with: "")
                    .trimmingCharacters(in: .init(charactersIn: "_- "))
                let server = extractServer(from: path) ?? filename
                return VPNConfig(name: name.isEmpty ? filename : name, path: path, server: server)
            }
    }

    func extractServer(from path: String) -> String? {
        guard let content = try? String(contentsOfFile: path, encoding: .utf8) else { return nil }
        for line in content.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("server:") {
                return trimmed
                    .replacingOccurrences(of: "server:", with: "")
                    .trimmingCharacters(in: .whitespaces)
            }
        }
        return nil
    }

    func updateIcon(connected: Bool) {
        if let button = statusItem?.button {
            let symbolConfig = NSImage.SymbolConfiguration(pointSize: 16, weight: .medium)
            let symbolName = connected ? "shield.fill" : "shield.slash"
            guard let icon = NSImage(systemSymbolName: symbolName, accessibilityDescription: "VPN")?
                .withSymbolConfiguration(symbolConfig) else { return }
            icon.isTemplate = true
            button.image = icon
            button.contentTintColor = connected ? .systemGreen : .labelColor
        }
    }

    func buildMenu() {
        let menu = NSMenu()

        let statusTitle = isConnected
            ? "● \(activeConfig?.name ?? "VPN") — Connected"
            : "○ Disconnected"
        let statusMenuItem = NSMenuItem(title: statusTitle, action: nil, keyEquivalent: "")
        statusMenuItem.isEnabled = false
        menu.addItem(statusMenuItem)

        if isConnected, let server = activeConfig?.server {
            let serverItem = NSMenuItem(title: server, action: nil, keyEquivalent: "")
            serverItem.isEnabled = false
            let attrs: [NSAttributedString.Key: Any] = [
                .foregroundColor: NSColor.secondaryLabelColor,
                .font: NSFont.systemFont(ofSize: 11)
            ]
            serverItem.attributedTitle = NSAttributedString(string: server, attributes: attrs)
            menu.addItem(serverItem)
        }

        menu.addItem(.separator())

        let headerAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor.tertiaryLabelColor,
            .font: NSFont.systemFont(ofSize: 10)
        ]
        let configsHeader = NSMenuItem(title: "CONFIGS", action: nil, keyEquivalent: "")
        configsHeader.isEnabled = false
        configsHeader.attributedTitle = NSAttributedString(string: "CONFIGS", attributes: headerAttrs)
        menu.addItem(configsHeader)

        if configs.isEmpty {
            let empty = NSMenuItem(title: "No configs in ~/.config/hysteria", action: nil, keyEquivalent: "")
            empty.isEnabled = false
            menu.addItem(empty)
        } else {
            for config in configs {
                let item = NSMenuItem(title: config.name, action: #selector(switchConfig(_:)), keyEquivalent: "")
                item.representedObject = config
                if isConnected && activeConfig?.name == config.name {
                    item.state = .on
                }
                menu.addItem(item)
            }
        }

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Refresh Configs", action: #selector(refreshConfigs), keyEquivalent: "r"))
        menu.addItem(.separator())

        if isConnected {
            menu.addItem(NSMenuItem(title: "Disconnect", action: #selector(disconnect), keyEquivalent: "d"))
        } else {
            menu.addItem(NSMenuItem(title: "Connect", action: #selector(connectDefault), keyEquivalent: "c"))
        }

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        self.statusItem?.menu = menu
    }

    @objc func refreshConfigs() {
        scanConfigs()
        buildMenu()
    }

    @objc func connectDefault() {
        guard let config = configs.first else { return }
        connectWith(config: config)
    }

    @objc func switchConfig(_ sender: NSMenuItem) {
        guard let config = sender.representedObject as? VPNConfig else { return }
        if isConnected { disconnect() }
        connectWith(config: config)
    }

    func connectWith(config: VPNConfig) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/opt/homebrew/bin/hysteria")
        process.arguments = ["client", "--config", config.path, "-l", "ERROR"]

        do {
            try process.run()
            hysteriaProcess = process
            activeConfig = config
            isConnected = true
            setSystemProxy(enabled: true)
            updateIcon(connected: true)
            buildMenu()
        } catch {
            showAlert("Ошибка запуска: \(error.localizedDescription)")
        }
    }

    @objc func disconnect() {
        hysteriaProcess?.terminate()
        hysteriaProcess?.waitUntilExit()
        hysteriaProcess = nil
        activeConfig = nil
        isConnected = false
        setSystemProxy(enabled: false)
        updateIcon(connected: false)
        buildMenu()
    }

    func setSystemProxy(enabled: Bool) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/sbin/networksetup")
        task.arguments = enabled
            ? ["-setsocksfirewallproxy", "Wi-Fi", "127.0.0.1", "1080"]
            : ["-setsocksfirewallproxystate", "Wi-Fi", "off"]
        try? task.run()
        task.waitUntilExit()
    }

    func showAlert(_ message: String) {
        let alert = NSAlert()
        alert.messageText = message
        alert.runModal()
    }
}
