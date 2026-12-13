import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.island

PanelWindow {
    id: bar
    required property ShellScreen modelData
    screen: modelData

    readonly property bool vertical: Config.verticalBar
    readonly property bool farEdge: Config.barEdge === "right" || Config.barEdge === "bottom"
    readonly property int margin: Theme.size.margin
    readonly property int thickness: Theme.size.bar
    readonly property real length: vertical ? height : width
    readonly property var islands: ({windows, apps, tray, system})
    readonly property int pivot: Config.barOrder.indexOf("center")

    anchors {
        top: Config.barEdge !== "bottom"
        bottom: Config.barEdge !== "top"
        left: Config.barEdge !== "right"
        right: Config.barEdge !== "left"
    }
    implicitWidth: margin + IslandState.sizes.dash[0] + thickness + Theme.shadowBlur
    implicitHeight: margin + IslandState.sizes.dash[1] + Theme.shadowOffset + Theme.shadowBlur
    exclusiveZone: margin + thickness
    color: "transparent"
    WlrLayershell.namespace: "niri-shell-bar"
    WlrLayershell.layer: WlrLayer.Top

    // Cada ala se puede desplazar si las ventanas o la bandeja llenan su espacio.
    component Wing: Flickable {
        required property bool trailing
        readonly property var names: trailing ? Config.barOrder.slice(bar.pivot + 1) : Config.barOrder.slice(0, bar.pivot)
        function offset(index: int): real {
            let pos = 0;
            for (const name of names.slice(0, index)) {
                const island = bar.islands[name];
                pos += (bar.vertical ? island.implicitHeight : island.implicitWidth) + Theme.size.gap;
            }
            return pos;
        }
        readonly property real extent: Math.max(0, offset(names.length) - Theme.size.gap)
        readonly property real span: Math.min(extent, Math.max(0, (bar.length - (bar.vertical ? center.height : center.width + 2 * center.sideSpace)) / 2 - bar.margin - Theme.size.gap))
        readonly property real along: trailing ? bar.length - bar.margin - span : bar.margin
        x: bar.vertical ? (bar.farEdge ? bar.width - width - bar.margin : bar.margin) : along
        y: bar.vertical ? along : (bar.farEdge ? bar.height - height - bar.margin : bar.margin)
        width: bar.vertical ? bar.thickness : span
        height: bar.vertical ? span : bar.thickness
        contentWidth: bar.vertical ? width : extent
        contentHeight: bar.vertical ? extent : height
        clip: extent > span
        boundsBehavior: Flickable.StopAtBounds
    }

    Wing { id: first; trailing: false }
    Wing { id: last; trailing: true }

    function wing(name: string): Item {
        return Config.barOrder.indexOf(name) < pivot ? first : last;
    }
    function offset(name: string): real {
        const group = wing(name);
        return group.offset(group.names.indexOf(name));
    }

    WindowsIsland {
        id: windows
        visible: Config.barOrder.includes("windows")
        parent: bar.wing("windows").contentItem
        x: bar.vertical ? 0 : bar.offset("windows")
        y: bar.vertical ? bar.offset("windows") : 0
        output: bar.modelData.name
    }
    AppsIsland {
        id: apps
        visible: Config.barOrder.includes("apps")
        parent: bar.wing("apps").contentItem
        x: bar.vertical ? 0 : bar.offset("apps")
        y: bar.vertical ? bar.offset("apps") : 0
        output: bar.modelData.name
    }
    TrayIsland {
        id: tray
        visible: Config.barOrder.includes("tray")
        parent: bar.wing("tray").contentItem
        x: bar.vertical ? 0 : bar.offset("tray")
        y: bar.vertical ? bar.offset("tray") : 0
        barWindow: bar
    }
    SystemIsland {
        id: system
        parent: bar.wing("system").contentItem
        x: bar.vertical ? 0 : bar.offset("system")
        y: bar.vertical ? bar.offset("system") : 0
        output: bar.modelData.name
    }

    CenterIsland {
        id: center
        output: bar.modelData.name
        property real inset: bar.margin + (bar.vertical && state_ !== "idle" ? bar.thickness + 8 : 0)
        Behavior on inset {
            NumberAnimation { duration: 550 * Theme.anim.scale; easing.type: Easing.OutBack; easing.overshoot: 1.15 }
        }
        x: bar.vertical ? (bar.farEdge ? bar.width - width - inset : inset) : Math.round((bar.width - width) / 2)
        y: bar.vertical ? Math.round((bar.height - height) / 2) : (bar.farEdge ? bar.height - height - inset : inset)
    }

    component IslandRegion: Region {
        required property string name
        property bool rounded: false
        item: Config.barOrder.includes(name) ? bar.islands[name] : null
        radius: rounded ? Theme.size.islandRadius : 0
        Region { item: bar.wing(parentRegion.name); intersection: Intersection.Intersect }
        id: parentRegion
    }
    component BarRegion: Region {
        id: region
        property bool rounded: false
        IslandRegion { name: "windows"; rounded: region.rounded }
        IslandRegion { name: "apps"; rounded: region.rounded }
        IslandRegion { name: "tray"; rounded: region.rounded }
        IslandRegion { name: "system"; rounded: region.rounded }
        Region { item: center; radius: region.rounded ? center.radius : 0 }
        Region { item: center.hasPill ? center.updatePill : null; radius: region.rounded ? Theme.size.islandRadius : 0 }
        Region { item: center.hasPrivacy ? center.privacyPill : null; radius: region.rounded ? Theme.size.islandRadius : 0 }
        // El punto de "Claude Code trabajando", a la izquierda de la central.
        Region { x: ClaudeCode.working.length ? center.x - 28 : 0; y: center.y; width: ClaudeCode.working.length ? 28 : 0; height: ClaudeCode.working.length ? 44 : 0 }
    }
    mask: BarRegion {}
    BackgroundEffect.blurRegion: Theme.blurOn ? glassRegion : null
    BarRegion { id: glassRegion; rounded: true }

    IdleInhibitor { window: bar; enabled: Toggles.caffeine }
}
