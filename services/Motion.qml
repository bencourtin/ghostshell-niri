pragma Singleton
import QtQuick
import Quickshell

// (pragma e imports van primero, antes de cualquier comentario: ver Config.qml)

// Motion: la entrada escalonada del mockup (".in > *"): los bloques de un
// contenido aparecen subiendo uno tras otro, 45 ms aparte, con rebote.
//
//   Motion.stagger(item)   justo después de crear o mostrar el contenido
//
// Si el contenido es un solo envoltorio, se baja hasta encontrar los bloques.
// El desplazamiento usa transform, así no pelea con los Layouts. Respeta
// Ajustes > Avanzado > Animaciones (Theme.anim.scale = 0 no hace nada).

Singleton {
    id: root

    function stagger(container) {
        if (container && Theme.anim.scale > 0)
            Qt.callLater(() => root.run(container));
    }

    function run(container) {
        const visibleKids = item => Array.from(item?.children ?? []).filter(c => c.visible && c.width > 0 && c.height > 0);
        let kids = visibleKids(container);
        while (kids.length === 1 && visibleKids(kids[0]).length > 0)
            kids = visibleKids(kids[0]);
        kids.forEach((item, i) => {
            if (item.transform.length === 0 && item.opacity > 0)
                rise.createObject(item, {target: item, order: Math.min(i, 5)}).start();
        });
    }

    Component {
        id: rise
        SequentialAnimation {
            id: anim
            property Item target
            property int order
            property real rest: 1
            property Translate shift: Translate {}
            function start() {
                rest = target.opacity;
                target.opacity = 0;
                shift.y = 12;
                target.transform = [shift];
                running = true;
            }
            PauseAnimation { duration: (80 + anim.order * 45) * Theme.anim.scale }
            ParallelAnimation {
                NumberAnimation { target: anim.target; property: "opacity"; to: anim.rest; duration: Theme.anim.enter; easing.type: Easing.OutCubic }
                NumberAnimation { target: anim.shift; property: "y"; to: 0; duration: Theme.anim.spring; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
            }
            onFinished: {
                target.transform = [];
                destroy();
            }
        }
    }
}
