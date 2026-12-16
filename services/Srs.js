.pragma library
// Repetición espaciada, estilo SM-2 simplificado.
// card: {ease, reps, interval (días), due (ms)}; nota: 0 otra vez, 1 bien, 2 fácil.

var MINUTE = 60000;
var DAY = 86400000;

function grade(card, g, now) {
    var ease = card && card.ease ? card.ease : 2.5;
    var reps = card && card.reps ? card.reps : 0;
    var interval = card && card.interval ? card.interval : 0;
    if (g === 0)
        return {ease: Math.max(1.3, ease - 0.2), reps: 0, interval: 0, due: now + 10 * MINUTE};
    if (g === 1) {
        interval = reps === 0 ? 1 : Math.max(interval + 1, Math.round(interval * ease));
    } else {
        ease += 0.15;
        interval = reps === 0 ? 4 : Math.max(interval + 2, Math.round(interval * ease * 1.3));
    }
    return {ease: ease, reps: reps + 1, interval: interval, due: now + interval * DAY};
}

function label(card, g) {
    var next = grade(card, g, 0);
    return next.interval === 0 ? "10 min" : next.interval + " d";
}

// Primero las ya vistas que vencieron (la más atrasada antes), luego las nuevas.
function due(deck, progress, now) {
    var seen = [], fresh = [];
    for (var i = 0; i < deck.length; i++) {
        var p = progress[deck[i].h];
        if (!p)
            fresh.push(deck[i]);
        else if (p.due <= now)
            seen.push(deck[i]);
    }
    seen.sort(function (a, b) { return progress[a.h].due - progress[b.h].due; });
    return seen.concat(fresh);
}
