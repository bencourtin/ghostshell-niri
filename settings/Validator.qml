import Quickshell.Io

Process {
    signal finished(bool ok)
    command: ["niri", "validate"]
    onExited: code => finished(code === 0)
}
