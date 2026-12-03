import CoreWLAN
import Foundation

struct Options {
    var csv = false
    var help = false
}

func parseOptions() -> Options? {
    var result = Options()
    for arg in CommandLine.arguments.dropFirst() {
        switch arg {
        case "--csv": result.csv = true
        case "-h", "--help": result.help = true
        default:
            fputs("Unknown option: \(arg)\nUse --help for usage.\n", stderr)
            return nil
        }
    }
    return result
}

func clean(_ value: String) -> String {
    value.replacingOccurrences(of: "\"", with: "\"\"")
}

func main() -> Int32 {
    guard let options = parseOptions() else { return 2 }
    if options.help {
        print("""
        wifi-survey — read-only nearby Wi-Fi survey for macOS
        Usage: wifi-survey [--csv] [--help]

        Lists network name, channel, and signal (dBm). It does not
        connect, deauthenticate, inject packets, or change wireless settings.
        macOS/CoreWLAN controls scan behavior and may request Location access.
        """)
        return 0
    }

    guard let interface = CWWiFiClient.shared().interface() else {
        fputs("No Wi-Fi interface found.\n", stderr)
        return 1
    }

    do {
        let networks = try interface.scanForNetworks(withSSID: nil)
            .sorted {
                if $0.rssiValue != $1.rssiValue { return $0.rssiValue > $1.rssiValue }
                return ($0.ssid ?? "") < ($1.ssid ?? "")
            }
        if options.csv {
            print("ssid,channel,rssi_dbm")
            for network in networks {
                let channel = network.wlanChannel.map { String($0.channelNumber) } ?? ""
                let ssid = clean(network.ssid ?? "<hidden>")
                print("\"\(ssid)\",\(channel),\(network.rssiValue)")
            }
        } else {
            print("Nearby networks: \(networks.count)")
            print("SSID\tCHANNEL\tRSSI")
            for network in networks {
                let name = network.ssid ?? "<hidden>"
                let channel = network.wlanChannel.map { String($0.channelNumber) } ?? "?"
                print("\(name)\t\(channel)\t\(network.rssiValue) dBm")
            }
        }
    } catch {
        fputs("Wi-Fi scan failed: \(error.localizedDescription)\n", stderr)
        fputs("Check that Wi-Fi is enabled and grant Location access if macOS asks.\n", stderr)
        return 1
    }
    return 0
}

exit(main())
