pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import qs.config

Singleton {
    id: root

    readonly property string homeDir: Quickshell.env("HOME") || ""
    readonly property string usageDir: homeDir + "/.local/share/quickshell"
    readonly property string usagePath: usageDir + "/launcher-usage.json"

    // Retain DesktopEntries model so applications stay populated immediately
    readonly property var _appsModel: DesktopEntries.applications

    property var usageMap: ({})
    property int usageVersion: 0
    property int appsVersion: 0
    property bool usageLoaded: false
    property string _pendingWriteJson: ""
    property bool _hasPendingWrite: false

    readonly property int usageCount: {
        const _ = usageVersion
        return Object.keys(usageMap).length
    }

    function normalizeText(value) {
        return String(value || "")
            .toLowerCase()
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .trim()
    }

    function _fuzzyScore(queryNorm, targetNorm) {
        if (queryNorm === "" || targetNorm === "") return -1
        const qLen = queryNorm.length
        const tLen = targetNorm.length
        if (qLen > tLen) return -1

        let qi = 0
        let score = 0
        let prevMatch = -2

        for (let ti = 0; ti < tLen && qi < qLen; ti++) {
            if (targetNorm.charCodeAt(ti) === queryNorm.charCodeAt(qi)) {
                score += 10
                if (ti === prevMatch + 1) {
                    score += 15
                }
                if (ti === 0) {
                    score += 20
                } else {
                    const prevCh = targetNorm.charAt(ti - 1)
                    if (prevCh === " " || prevCh === "-" || prevCh === "_" || prevCh === ".") {
                        score += 12
                    }
                }
                prevMatch = ti
                qi++
            }
        }
        return qi === qLen ? Math.max(1, score - (tLen - qLen)) : -1
    }

    function _compareEntries(a, b, sortMode, nowMs) {
        if (sortMode === "recent") {
            if (a.lastUsed !== b.lastUsed) {
                if (a.lastUsed === 0) return 1
                if (b.lastUsed === 0) return -1
                return b.lastUsed - a.lastUsed
            }
            return a.sortName.localeCompare(b.sortName, undefined, { sensitivity: "base" })
        }

        if (sortMode === "frecency") {
            const aUsed = a.count > 0
            const bUsed = b.count > 0
            if (aUsed !== bUsed) {
                return aUsed ? -1 : 1
            }
            if (aUsed && bUsed) {
                const daysA = Math.max(0, (nowMs - a.lastUsed) / 86400000)
                const daysB = Math.max(0, (nowMs - b.lastUsed) / 86400000)
                const scoreA = a.count * (1.0 / (1.0 + daysA * 0.15))
                const scoreB = b.count * (1.0 / (1.0 + daysB * 0.15))
                if (Math.abs(scoreB - scoreA) > 0.000001) {
                    return scoreB - scoreA
                }
                if (a.lastUsed !== b.lastUsed) {
                    return b.lastUsed - a.lastUsed
                }
            }
            return a.sortName.localeCompare(b.sortName, undefined, { sensitivity: "base" })
        }

        // "alpha"
        return a.sortName.localeCompare(b.sortName, undefined, { sensitivity: "base" })
    }

    function filterAndSortApps(queryText) {
        const _u = usageVersion
        const _a = appsVersion
        const sortMode = Config.launcherSortMode
        const prioritizeName = Config.launcherPrioritizeNameMatch
        const useFuzzy = Config.launcherFuzzySearch
        const searchDesc = Config.launcherSearchDescriptions
        const showTerminal = Config.launcherShowTerminalApps

        const q = normalizeText(queryText)
        const all = DesktopEntries.applications ? DesktopEntries.applications.values : []
        const nowMs = Date.now()
        const matches = []

        for (let i = 0; i < all.length; i++) {
            const app = all[i]
            if (!app || app.noDisplay) continue
            if (app.runInTerminal && !showTerminal) continue

            const appId = String(app.id || app.name || "")
            const rawName = String(app.name || app.id || "")
            const nameNorm = normalizeText(rawName)
            const stats = usageMap[appId]
            const count = stats && stats.count > 0 ? Number(stats.count) : 0
            const lastUsed = stats && stats.lastUsed > 0 ? Number(stats.lastUsed) : 0

            if (q === "") {
                matches.push({
                    entry: app,
                    tier: 0,
                    sortName: nameNorm,
                    count: count,
                    lastUsed: lastUsed
                })
                continue
            }

            let tier = -1
            if (nameNorm === q || nameNorm.startsWith(q)) {
                tier = 0
            } else if (nameNorm.indexOf(q) !== -1) {
                tier = 1
            } else if (useFuzzy && _fuzzyScore(q, nameNorm) >= 0) {
                tier = 1
            } else if (searchDesc) {
                const genericNorm = normalizeText(app.genericName || "")
                const commentNorm = normalizeText(app.comment || "")
                const kwList = app.keywords || []
                let kwNorm = ""
                for (let k = 0; k < kwList.length; k++) {
                    kwNorm += " " + normalizeText(kwList[k])
                }
                const combined = (genericNorm + " " + commentNorm + " " + kwNorm).trim()
                if (combined !== "") {
                    if (combined.indexOf(q) !== -1 || (useFuzzy && _fuzzyScore(q, combined) >= 0)) {
                        tier = 2
                    }
                }
            }

            if (tier !== -1) {
                matches.push({
                    entry: app,
                    tier: tier,
                    sortName: nameNorm,
                    count: count,
                    lastUsed: lastUsed
                })
            }
        }

        matches.sort((a, b) => {
            if (q !== "" && prioritizeName && a.tier !== b.tier) {
                return a.tier - b.tier
            }
            return _compareEntries(a, b, sortMode, nowMs)
        })

        const out = []
        for (let i = 0; i < matches.length; i++) {
            out.push(matches[i].entry)
        }
        return out
    }

    function _stripFieldCodes(str) {
        return String(str || "").replace(/%[fFuUdDnNickvm]/g, "").trim()
    }

    function _buildCleanCommand(app) {
        const rawCmd = app.command || []
        const out = []
        for (let i = 0; i < rawCmd.length; i++) {
            const part = _stripFieldCodes(rawCmd[i])
            if (part !== "") {
                out.push(part)
            }
        }
        if (out.length > 0) return out

        const execStr = _stripFieldCodes(app.execString || "")
        if (execStr === "") return []
        return ["sh", "-c", execStr]
    }

    function _scheduleWrite() {
        if (homeDir === "") return
        const payload = JSON.stringify(usageMap, null, 2) + "\n"
        if (writeProc.running) {
            _pendingWriteJson = payload
            _hasPendingWrite = true
            return
        }
        _hasPendingWrite = false
        _pendingWriteJson = ""
        writeProc.command = [
            "sh", "-c",
            "mkdir -p \"$1\" && tmp=\"$(mktemp \"$1/.launcher-usage.XXXXXX\")\" && printf '%s' \"$2\" > \"$tmp\" && mv -f \"$tmp\" \"$3\"",
            "_",
            usageDir,
            payload,
            usagePath
        ]
        writeProc.running = true
    }

    function recordLaunch(appId) {
        const key = String(appId || "").trim()
        if (key === "") return
        const next = Object.assign({}, usageMap)
        const prev = next[key]
        const prevCount = prev && prev.count > 0 ? Number(prev.count) : 0
        next[key] = {
            count: prevCount + 1,
            lastUsed: Date.now()
        }
        usageMap = next
        usageVersion++
        _scheduleWrite()
    }

    function clearUsageHistory() {
        usageMap = ({})
        usageVersion++
        _scheduleWrite()
    }

    function reloadApps() {
        appsVersion++
    }

    function launchApp(app) {
        if (!app) return false
        const appId = String(app.id || app.name || "")
        recordLaunch(appId)

        if (app.runInTerminal) {
            const cmdArgs = _buildCleanCommand(app)
            if (cmdArgs.length > 0) {
                const term = Config.sysTerminalApp || "foot"
                Quickshell.execDetached([
                    "sh", "-c",
                    't="$1"; shift; if command -v "$t" >/dev/null 2>&1; then exec "$t" -e "$@"; else exec foot -e "$@"; fi',
                    "sh", term
                ].concat(cmdArgs))
                return true
            }
        }

        try {
            app.execute()
            return true
        } catch (e) {
            const cleaned = _stripFieldCodes(app.execString || "")
            if (cleaned !== "") {
                Hyprland.dispatch(
                    Hyprland.usingLua
                        ? `hl.dsp.exec_cmd(${JSON.stringify(cleaned)})`
                        : `exec ${cleaned}`
                )
                return true
            }
        }
        return false
    }

    function _parseUsageJson(rawText) {
        const txt = String(rawText || "").trim()
        if (txt === "") {
            usageMap = ({})
            usageVersion++
            return
        }
        try {
            const parsed = JSON.parse(txt)
            if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
                usageMap = ({})
                usageVersion++
                return
            }
            const clean = {}
            const keys = Object.keys(parsed)
            for (let i = 0; i < keys.length; i++) {
                const k = keys[i]
                const item = parsed[k]
                if (!item || typeof item !== "object") continue
                const cnt = Number(item.count)
                const ts = Number(item.lastUsed)
                if (cnt > 0 && isFinite(cnt)) {
                    clean[k] = {
                        count: Math.floor(cnt),
                        lastUsed: isFinite(ts) && ts > 0 ? Math.floor(ts) : 0
                    }
                }
            }
            usageMap = clean
            usageVersion++
        } catch (e) {
            console.warn("LauncherService: failed to parse usage JSON:", e)
        }
    }

    FileView {
        id: usageFile
        path: root.usagePath
        preload: true
        watchChanges: false
        printErrors: false
        onLoaded: {
            root._parseUsageJson(usageFile.text())
            root.usageLoaded = true
        }
        onLoadFailed: {
            root.usageLoaded = true
        }
    }

    Process {
        id: writeProc
        onExited: {
            if (root._hasPendingWrite) {
                const nextJson = root._pendingWriteJson
                root._hasPendingWrite = false
                root._pendingWriteJson = ""
                writeProc.command = [
                    "sh", "-c",
                    "mkdir -p \"$1\" && tmp=\"$(mktemp \"$1/.launcher-usage.XXXXXX\")\" && printf '%s' \"$2\" > \"$tmp\" && mv -f \"$tmp\" \"$3\"",
                    "_",
                    root.usageDir,
                    nextJson,
                    root.usagePath
                ]
                writeProc.running = true
            }
        }
    }
}
