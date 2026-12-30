.pragma library

// Saved metric order (comma-separated keys) merged with the default one.
// Metrics missing from a saved order go after their default neighbor.
function merge(savedText, defaultOrder) {
    const o = [...new Set(String(savedText || "").split(",").filter(k => defaultOrder.includes(k)))];
    defaultOrder.forEach((k, i) => {
        if (!o.includes(k))
            o.splice(i > 0 ? o.indexOf(defaultOrder[i - 1]) + 1 : 0, 0, k);
    });
    return o;
}
