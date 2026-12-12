// Gramática aritmética con precedencia y consumo completo de la entrada.
function result(input) {
    if (input.length > 256 || !/[+*/()-]/.test(input)) return null;
    const tokens = input.replace(/,/g, ".").match(/(?:\d+(?:\.\d*)?|\.\d+)|[^\s]/g) || [];
    let index = 0;
    function factor() {
        const token = tokens[index++];
        if (token === "-") return -factor();
        if (token === "+") return factor();
        if (token === "(") {
            const value = sum();
            return tokens[index++] === ")" ? value : NaN;
        }
        return /^(?:\d+(?:\.\d*)?|\.\d+)$/.test(token) ? Number(token) : NaN;
    }
    function product() {
        let value = factor();
        while (tokens[index] === "*" || tokens[index] === "/") {
            const op = tokens[index++];
            const next = factor();
            value = op === "*" ? value * next : value / next;
        }
        return value;
    }
    function sum() {
        let value = product();
        while (tokens[index] === "+" || tokens[index] === "-") {
            const op = tokens[index++];
            const next = product();
            value += op === "+" ? next : -next;
        }
        return value;
    }
    const value = sum();
    return index === tokens.length && Number.isFinite(value) ? String(Number(value.toPrecision(12))).replace(".", ",") : null;
}
