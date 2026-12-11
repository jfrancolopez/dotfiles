// Pure logic for the task switcher — no Quickshell imports so it stays testable.
.pragma library

// MRU order of newly fetched clients: the currently focused window (fhid 0,
// which is the one holding SUPER when the switcher opens) goes to the end so
// the cycle starts on the second-most-recent window, matching the macOS
// Cmd+Tab behavior. Everything else sorts ascending by focusHistoryID.
// Returns the flattened window list in cycle order.
function orderClients(clients) {
    const rest = [];
    let active = null;

    for (const c of clients) {
        if (c.pinned) continue;
        // Special workspaces (scratchpads) have negative ids; windows parked
        // there are hidden on purpose and must not show up in the switcher.
        if (!c.workspace || c.workspace.id < 0) continue;
        if (c.hidden || c.mapped === false) continue;
        const fhid = c.focusHistoryID === undefined ? 0 : c.focusHistoryID;
        if (fhid === 0) {
            active = c;
            continue;
        }
        rest.push(c);
    }

    rest.sort((a, b) => a.focusHistoryID - b.focusHistoryID);

    const ordered = rest;
    if (active) ordered.push(active);
    return ordered;
}

// Windows whose content must never be screen-captured into a preview card
// (password managers, auth prompts, private browsing). They get the icon
// fallback instead of a snapshot.
const SENSITIVE_CLASS = /keepass|1password|bitwarden|proton.?pass|enpass|pinentry|gcr-prompter|polkit|seahorse|kwallet|secrets|authenticator|signal|veracrypt/i;
const SENSITIVE_TITLE = /private browsing|incognito|inprivate|privates? fenster|privater modus|inkognito|password|passwort|kennwort/i;

function isSensitive(cls, title) {
    return SENSITIVE_CLASS.test(String(cls || "")) || SENSITIVE_TITLE.test(String(title || ""));
}

// Group the cycle-ordered windows by workspace (ascending id), preserving the
// global MRU order within each workspace. Returns [{ id, name, entries }].
function groupByWorkspace(ordered) {
    const groups = [];
    const map = {};

    for (const c of ordered) {
        const wsId = c.workspace.id;
        if (!(wsId in map)) {
            map[wsId] = { id: wsId, name: c.workspace.name, entries: [] };
            groups.push(map[wsId]);
        }
        map[wsId].entries.push(c);
    }

    groups.sort((a, b) => a.id - b.id);
    return groups;
}

// Resolve a desktop entry icon without returning a broken absolute path.
// Some web-app entries point at stale files while a matching themed icon still
// exists (for example ChatGPT). Try the basename in the active icon theme first.
function desktopIconPath(Quickshell, Util, icon) {
    const value = String(icon || "");
    if (!value) return "";
    if (value.indexOf("file://") === 0 || value.indexOf("image://") === 0)
        return value;

    if (value.charAt(0) === "/") {
        const fileName = value.substring(value.lastIndexOf("/") + 1);
        const base = fileName.replace(/\.[^.]+$/, "");
        for (const candidate of [base, base.toLowerCase()]) {
            if (!candidate) continue;
            const themed = Quickshell.iconPath(candidate, true);
            if (themed) return themed;
        }
        return Util && Util.fileUrl ? Util.fileUrl(value) : value;
    }

    return Quickshell.iconPath(value, "application-x-executable");
}

// Icon cascade: desktop entry by id variants -> StartupWMClass scan ->
// app Name-substring-of-title scan (Chrome PWAs) -> icon theme variants ->
// generic. Mirrors the icon resolution pattern used elsewhere in Omarchy.
function iconPathFor(DesktopEntries, Quickshell, Util, cls, title) {
    const clsString = String(cls || "");
    const clsLower = clsString.toLowerCase();
    for (const v of [clsString, clsLower, clsString.replace(/-/g, ""), clsString.split(".")[0]]) {
        if (!v) continue;
        const e = DesktopEntries.byId(v);
        if (e && e.icon) return desktopIconPath(Quickshell, Util, e.icon);
    }

    const all = DesktopEntries.applications.values;
    for (const e of all) {
        if (e.startupClass && e.startupClass.toLowerCase() === clsLower && e.icon)
            return desktopIconPath(Quickshell, Util, e.icon);
    }

    const titleLower = String(title || "").toLowerCase();
    if (titleLower) {
        for (const e of all) {
            const n = String(e.name || "").toLowerCase();
            if (n && titleLower.includes(n) && e.icon)
                return desktopIconPath(Quickshell, Util, e.icon);
        }
    }

    for (const v of [clsString, clsLower, clsString.split("-")[0], clsString.split(".").pop()]) {
        if (!v) continue;
        const p = Quickshell.iconPath(v, true);
        if (p) return p;
    }

    return Quickshell.iconPath("application-x-executable", true);
}
