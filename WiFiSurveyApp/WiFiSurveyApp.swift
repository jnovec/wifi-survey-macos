import CoreWLAN
import SwiftUI

struct WiFiNetwork: Identifiable {
    let id = UUID()
    let name: String
    let channel: String
    let band: String
    let rssi: Int
    let hidden: Bool

    var strength: Double {
        min(1, max(0, Double(rssi + 100) / 70))
    }
}

@MainActor
final class SurveyModel: ObservableObject {
    @Published var networks: [WiFiNetwork] = []
    @Published var scanning = false
    @Published var errorMessage: String?
    @Published var scannedAt: Date?

    func scan() async {
        scanning = true
        errorMessage = nil
        defer { scanning = false }

        do {
            let found = try await Task.detached(priority: .userInitiated) {
                guard let interface = CWWiFiClient.shared().interface() else {
                    throw SurveyError.noInterface
                }
                return try interface.scanForNetworks(withSSID: nil).map { network in
                    let channel = network.wlanChannel
                    let band: String
                    switch channel?.channelBand {
                    case .band2GHz: band = "2.4 GHz"
                    case .band5GHz: band = "5 GHz"
                    case .band6GHz: band = "6 GHz"
                    default: band = "Unknown"
                    }
                    return WiFiNetwork(
                        name: network.ssid ?? "Hidden network",
                        channel: channel.map { String($0.channelNumber) } ?? "—",
                        band: band,
                        rssi: Int(network.rssiValue),
                        hidden: network.ssid == nil
                    )
                }
            }.value

            networks = found.sorted {
                if $0.rssi != $1.rssi { return $0.rssi > $1.rssi }
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
            scannedAt = .now
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

enum SurveyError: LocalizedError {
    case noInterface

    var errorDescription: String? {
        switch self {
        case .noInterface: "No Wi-Fi interface found."
        }
    }
}

struct ContentView: View {
    @StateObject private var model = SurveyModel()

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            detail
        }
        .navigationTitle("Wi-Fi Survey")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { Task { await model.scan() } }) {
                    Label(model.scanning ? "Scanning" : "Scan", systemImage: "arrow.clockwise")
                }
                .disabled(model.scanning)
                .keyboardShortcut("r", modifiers: .command)
            }
        }
        .task { await model.scan() }
    }

    private var sidebar: some View {
        List {
            Section("Summary") {
                LabeledContent("Networks", value: "\(model.networks.count)")
                LabeledContent("Strongest", value: model.networks.first.map { "\($0.rssi) dBm" } ?? "—")
                if let scannedAt = model.scannedAt {
                    LabeledContent("Updated", value: scannedAt.formatted(date: .omitted, time: .standard))
                }
            }
            Section("About") {
                Text("Read-only survey. This app does not connect, disconnect devices, or transmit interference.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationSplitViewColumnWidth(min: 230, ideal: 260)
    }

    private var detail: some View {
        Group {
            if model.scanning && model.networks.isEmpty {
                ProgressView("Scanning nearby networks…")
            } else if let errorMessage = model.errorMessage, model.networks.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "wifi.exclamationmark").font(.largeTitle)
                    Text("Scan failed").font(.headline)
                    Text(errorMessage).foregroundStyle(.secondary)
                }
            } else if model.networks.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "wifi.slash").font(.largeTitle)
                    Text("No networks found").font(.headline)
                    Text("Check that Wi-Fi is enabled.").foregroundStyle(.secondary)
                }
            } else {
                networkTable
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
    }

    private var networkTable: some View {
        Table(model.networks) {
            TableColumn("Network") { network in
                Label(network.name, systemImage: network.hidden ? "eye.slash" : "wifi")
                    .foregroundStyle(network.hidden ? .secondary : .primary)
            }
            TableColumn("Signal") { network in
                HStack(spacing: 10) {
                    ProgressView(value: network.strength)
                        .progressViewStyle(.linear)
                        .frame(width: 110)
                        .tint(signalColor(network.rssi))
                    Text("\(network.rssi) dBm")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(width: 68, alignment: .trailing)
                }
            }
            .width(min: 210, ideal: 250)
            TableColumn("Channel") { network in Text(network.channel).monospacedDigit() }
                .width(70)
            TableColumn("Band") { network in Text(network.band) }
                .width(90)
        }
        .padding(18)
    }

    private func signalColor(_ rssi: Int) -> Color {
        if rssi >= -55 { return .green }
        if rssi >= -70 { return .orange }
        return .red
    }
}

@main
struct WiFiSurveyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 820, minHeight: 520)
        }
        .windowResizability(.contentMinSize)
    }
}
