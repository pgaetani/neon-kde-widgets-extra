import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Runs a shell command every `interval` ms and reports its output.
//   CommandSource { command: "cat /proc/uptime"; onFinished: (stdout, exitCode, stderr) => { ... } }
// A run that's still going is never started twice; wrap commands that
// can hang (network, ssh) in `timeout 5 ...`.
Item {
    id: source

    property string command
    property int interval: 5000          // ms
    property bool active: true

    signal finished(string stdout, int exitCode, string stderr)

    // Quotes text for use as one shell argument
    function quote(text) { return "'" + String(text).replace(/'/g, "'\\''") + "'"; }
    function run() {
        if (active && command)
            runner.connectSource(command);
    }

    visible: false
    onCommandChanged: run()

    P5Support.DataSource {
        id: runner
        engine: "executable"
        onNewData: (sourceName, data) => {
            disconnectSource(sourceName);
            if (sourceName === source.command)     // else: output of an outdated command
                source.finished(data.stdout ?? "", data["exit code"] ?? -1, data.stderr ?? "");
        }
    }
    Timer {
        interval: source.interval
        repeat: true
        running: source.active
        triggeredOnStart: true
        onTriggered: source.run()
    }
}
