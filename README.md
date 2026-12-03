# Wi-Fi Survey for macOS

Small read-only command-line utility that lists nearby Wi-Fi network names, channels, and signal strength using Apple's CoreWLAN framework.

It does not connect to networks, disconnect clients, inject/deauthenticate frames, transmit interference, or change Wi-Fi settings. Scan behavior is managed by macOS/CoreWLAN; this tool does not promise a passive-radio-only scan. macOS may require Location access to reveal nearby network names.

## Requirements

- macOS 13 or later
- Xcode Command Line Tools (Swift)

## Build and run

## Command line

```sh
swift build -c release
.build/release/wifi-survey
```

CSV output:

```sh
.build/release/wifi-survey --csv > networks.csv
```

## Native app

```sh
xcodebuild -project WiFiSurvey.xcodeproj -scheme WiFiSurvey -configuration Release build
open build/Release/WiFiSurvey.app
```

The app provides a native macOS window with a summary sidebar, signal bars, channel, and frequency band. It remains read-only: it does not connect, disconnect devices, inject frames, or transmit interference.

Use `--help` for options. The scan runs once and exits. SSIDs can contain sensitive nearby-device/location information; review CSV output before sharing it.

## License

MIT. See [LICENSE](LICENSE).
