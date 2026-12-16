pragma Singleton
import QtQuick
import Quickshell
import qs.components
import "Srs.js" as Srs

// Hsk: tarjetas de vocabulario con repetición espaciada.
//   deck.json      tu mazo: [{h, p, es, lv}] (se crea con una muestra; edítalo)
//   progress.json  intervalo y facilidad de cada tarjeta, y los repasos de hoy

Singleton {
    id: root

    readonly property bool enabled: Prefs.value("hsk.on")
    readonly property int goal: Prefs.value("hsk.goal")
    property var deck: []
    property var progress: ({cards: {}, day: "", done: 0})
    property real now: Date.now()
    property bool revealed: false

    readonly property var card: enabled ? (Srs.due(deck, progress.cards, now)[0] ?? null) : null
    readonly property int done: progress.day === today() ? progress.done : 0

    // Tarjeta en reposo: "alterna" = unos 10 s de cada minuto.
    readonly property bool resting: card !== null && !GameMode.active
        && (Prefs.value("hsk.rest") === "siempre" || (Prefs.value("hsk.rest") === "alterna" && showing))
    property bool showing: false

    onCardChanged: revealed = false

    function today(): string {
        return Qt.formatDate(new Date(), "yyyy-MM-dd");
    }
    function next(g: int): string {
        return card ? Srs.label(progress.cards[card.h], g) : "";
    }
    function grade(g: int) {
        if (!card)
            return;
        const cards = Object.assign({}, progress.cards);
        cards[card.h] = Srs.grade(cards[card.h], g, Date.now());
        progress = {cards: cards, day: today(), done: done + 1};
        now = Date.now();
        store.save(progress);
    }
    // "Guardar en HSK" desde el traductor. Devuelve false si ya estaba.
    function add(h: string, p: string, es: string): bool {
        if (!deckStore.ready || deck.some(c => c.h === h))
            return false;
        deck = deck.concat([{h: h, p: p, es: es, lv: 0}]);
        deckStore.save(deck);
        return true;
    }
    readonly property string deckPath: deckStore.path

    Timer {
        interval: 10000
        repeat: true
        running: root.enabled
        triggeredOnStart: true
        onTriggered: {
            root.now = Date.now();
        }
    }
    // Ciclo de un minuto: 50 s reloj, 10 s tarjeta.
    Timer {
        interval: root.showing ? 10000 : 50000
        repeat: true
        running: root.enabled && Prefs.value("hsk.rest") === "alterna"
        onTriggered: root.showing = !root.showing
    }

    JsonStore {
        id: deckStore
        file: "hsk-deck.json"
        watch: true
        fallback: [
            {h: "学习", p: "xuéxí", es: "estudiar", lv: 1},
            {h: "朋友", p: "péngyou", es: "amigo", lv: 1},
            {h: "喜欢", p: "xǐhuan", es: "gustar", lv: 1},
            {h: "工作", p: "gōngzuò", es: "trabajo", lv: 1},
            {h: "问题", p: "wèntí", es: "pregunta, problema", lv: 2},
            {h: "旅游", p: "lǚyóu", es: "viajar", lv: 2},
            {h: "习惯", p: "xíguàn", es: "hábito, costumbre", lv: 3},
            {h: "经验", p: "jīngyàn", es: "experiencia", lv: 4}
        ]
        onLoaded: data => root.deck = Array.isArray(data) ? data.filter(c => c && c.h) : []
    }
    JsonStore {
        id: store
        file: "hsk-progress.json"
        fallback: ({cards: {}, day: "", done: 0})
        onLoaded: data => root.progress = {cards: data.cards ?? {}, day: data.day ?? "", done: data.done ?? 0}
    }
}
