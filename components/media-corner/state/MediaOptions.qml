pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common

// Persistent options, navigation history (< >), slide-over drawers, and private credential manager.
Singleton {
    id: root

    property bool open: false
    property string place: "home" // home | genres | movies | anime | live | manga | books | mylist | search | detail | settings
    property string settingsTab: "appearance" // appearance | performance | player | accessibility | sources
    property string query: ""
    property var activeDetail: null
    property bool watchSheetOpen: false
    property bool profileGateVisible: true
    property bool profileDrawerOpen: false
    property bool notificationsOpen: false
    property bool sidebarOpen: false
    property bool keyboardNavActive: false
    property string statusError: ""

    // Global floating 3D card showcase overlay state (renders above everything, never clipped!)
    property var showcaseItem: null
    property real showcaseX: 0
    property real showcaseY: 0
    property real showcaseW: 180
    property real showcaseH: 260
    property bool showcaseLandscape: false
    property bool showcaseHovered: false

    function openShowcase(item: var, gx: real, gy: real, gw: real, gh: real, isLandscape: bool): void {
        if (!item) return
        root.showcaseItem = item
        root.showcaseX = gx
        root.showcaseY = gy
        root.showcaseW = gw
        root.showcaseH = gh
        root.showcaseLandscape = isLandscape
    }
    function closeShowcase(): void {
        root.showcaseItem = null
        root.showcaseHovered = false
    }

    // Navigation history stack (< > buttons)
    property var backStack: []
    property var forwardStack: []
    readonly property bool canGoBack: root.backStack.length > 0
    readonly property bool canGoForward: root.forwardStack.length > 0

    // Cinematic transition request signal (handled by ThemeTransitionVeil in StudioBody)
    signal themeTransitionRequested(string headline, string subline, var applyFn)

    readonly property alias options: adapter
    readonly property string theme: adapter.theme
    readonly property string layoutMode: adapter.layoutMode
    readonly property string gridDensity: adapter.gridDensity
    readonly property string heroSize: adapter.heroSize
    readonly property string cardAspect: adapter.cardAspect
    readonly property bool liquidGlass: adapter.liquidGlass
    readonly property real glassOpacity: adapter.glassOpacity
    readonly property real glassBlur: adapter.glassBlur
    readonly property bool glassRim: adapter.glassRim
    readonly property string cornerStyle: adapter.cornerStyle
    readonly property string customThemeJson: adapter.customThemeJson
    readonly property string userPresetsJson: adapter.userPresetsJson
    readonly property string detailTransition: adapter.detailTransition
    readonly property string cardMotion: adapter.cardMotion
    readonly property int cardHoverDelayMs: adapter.cardHoverDelayMs
    readonly property bool autoPreview: adapter.autoPreview
    readonly property bool ambientGlow: adapter.ambientGlow
    readonly property bool soundEffects: adapter.soundEffects
    readonly property real soundVolume: adapter.soundVolume
    readonly property bool showMatchPercent: adapter.showMatchPercent
    readonly property bool showProfileGate: adapter.showProfileGate

    // Performance options
    readonly property bool perfAnimations: adapter.perfAnimations
    readonly property bool perfGlassEffects: adapter.perfGlassEffects
    readonly property bool perfHeroAutoplay: adapter.perfHeroAutoplay
    readonly property bool perfSkeletonShimmer: adapter.perfSkeletonShimmer
    readonly property bool perfLowResArt: adapter.perfLowResArt
    readonly property int perfSkeletonDelayMs: adapter.perfSkeletonDelayMs

    // Player & subtitles options
    readonly property string defaultPlayer: adapter.defaultPlayer
    readonly property string subtitleLanguage: adapter.subtitleLanguage
    readonly property bool subtitleAutoSelect: adapter.subtitleAutoSelect
    readonly property string playerMaxQuality: adapter.playerMaxQuality
    readonly property bool playerAutoNext: adapter.playerAutoNext
    readonly property int playerIntroSkipSec: adapter.playerIntroSkipSec
    readonly property bool playerMpvHwdec: adapter.playerMpvHwdec
    readonly property string playerSubSize: adapter.playerSubSize
    readonly property string playerSubBackdrop: adapter.playerSubBackdrop

    // Accessibility options
    readonly property int a11yTextScale: adapter.a11yTextScale
    readonly property bool a11yHighContrast: adapter.a11yHighContrast
    readonly property bool a11yReduceMotion: adapter.a11yReduceMotion
    readonly property bool a11yKeyboardFocus: adapter.a11yKeyboardFocus

    // Reader options
    readonly property string mangaReadMode: adapter.mangaReadMode
    readonly property string bookTheme: adapter.bookTheme
    readonly property int bookFontScale: adapter.bookFontScale

    property var secretStatus: ({
        youtubeApiKey: false,
        twitchClientId: false,
        twitchToken: false,
        kickToken: false,
        openSubtitlesKey: false
    })
    property string _pendingSecretPayload: ""
    signal secretsUpdated()

    function set(key: string, value: var): void {
        if (adapter[key] === value) return
        adapter[key] = value
    }

    function applyWithTransition(headline: string, subline: string, applyFn: var): void {
        root.themeTransitionRequested(headline, subline, applyFn)
    }

    function _snapshot(): var {
        return { place: root.place, detail: root.activeDetail, query: root.query, settingsTab: root.settingsTab }
    }

    function _pushHistory(): void {
        root.backStack = root.backStack.concat([root._snapshot()]).slice(-30)
        root.forwardStack = []
    }

    readonly property var customThemeObj: {
        try { return JSON.parse(adapter.customThemeJson || "{}") } catch (e) { return {} }
    }
    readonly property var userPresets: {
        try {
            const arr = JSON.parse(adapter.userPresetsJson || "[]")
            return Array.isArray(arr) ? arr : []
        } catch (e) { return [] }
    }

    function updateCustomTheme(patch: var): void {
        const next = Object.assign({ dark: true }, root.customThemeObj, patch)
        adapter.customThemeJson = JSON.stringify(next)
        adapter.theme = "custom"
    }

    function saveAppearancePreset(name: string): void {
        const clean = String(name || "").trim().slice(0, 32)
        if (!clean) return
        const snap = {
            id: "pr_" + Date.now(),
            name: clean,
            theme: adapter.theme,
            customThemeJson: adapter.customThemeJson,
            layoutMode: adapter.layoutMode,
            liquidGlass: adapter.liquidGlass,
            glassOpacity: adapter.glassOpacity,
            glassBlur: adapter.glassBlur,
            glassRim: adapter.glassRim,
            cornerStyle: adapter.cornerStyle,
            cardMotion: adapter.cardMotion,
            gridDensity: adapter.gridDensity,
            heroSize: adapter.heroSize,
            cardAspect: adapter.cardAspect,
            ambientGlow: adapter.ambientGlow,
            soundEffects: adapter.soundEffects
        }
        const next = root.userPresets.filter(p => p.name.toLowerCase() !== clean.toLowerCase()).concat([snap]).slice(-12)
        adapter.userPresetsJson = JSON.stringify(next)
    }

    function applyAppearancePreset(preset: var): void {
        if (!preset) return
        root.applyWithTransition(String(preset.name || "Preset"), Translation.tr("Applying your preset"), () => {
            if (preset.customThemeJson) adapter.customThemeJson = preset.customThemeJson
            if (preset.theme) adapter.theme = preset.theme
            if (preset.layoutMode) adapter.layoutMode = preset.layoutMode
            if (preset.liquidGlass !== undefined) adapter.liquidGlass = Boolean(preset.liquidGlass)
            if (preset.glassOpacity !== undefined) adapter.glassOpacity = Number(preset.glassOpacity)
            if (preset.glassBlur !== undefined) adapter.glassBlur = Number(preset.glassBlur)
            if (preset.glassRim !== undefined) adapter.glassRim = Boolean(preset.glassRim)
            if (preset.cornerStyle) adapter.cornerStyle = preset.cornerStyle
            if (preset.cardMotion) adapter.cardMotion = preset.cardMotion
            if (preset.gridDensity) adapter.gridDensity = preset.gridDensity
            if (preset.heroSize) adapter.heroSize = preset.heroSize
            if (preset.cardAspect) adapter.cardAspect = preset.cardAspect
            if (preset.ambientGlow !== undefined) adapter.ambientGlow = Boolean(preset.ambientGlow)
            if (preset.soundEffects !== undefined) adapter.soundEffects = Boolean(preset.soundEffects)
        })
    }

    function deleteAppearancePreset(id: string): void {
        adapter.userPresetsJson = JSON.stringify(root.userPresets.filter(p => p.id !== id))
    }

    function navigate(target: string): void {
        if (target === "sources" || target === "customize") {
            root.openSettings(target === "sources" ? "sources" : "appearance")
            return
        }
        if (root.place !== target || root.activeDetail !== null) root._pushHistory()
        root.closeShowcase()
        root.watchSheetOpen = false
        root.profileDrawerOpen = false
        root.notificationsOpen = false
        root.sidebarOpen = false
        root.activeDetail = null
        root.place = target
        if (target !== "search") root.query = ""
    }

    function openSettings(tab: string): void {
        if (root.place !== "settings") root._pushHistory()
        root.settingsTab = tab || "appearance"
        root.watchSheetOpen = false
        root.profileDrawerOpen = false
        root.notificationsOpen = false
        root.activeDetail = null
        root.place = "settings"
    }

    function openSearch(text: string): void {
        if (root.place !== "search") root._pushHistory()
        root.query = String(text || "")
        root.activeDetail = null
        root.watchSheetOpen = false
        root.profileDrawerOpen = false
        root.place = "search"
    }

    // Full-screen in-place detail navigation (never stacks a modal over another screen)
    function openDetail(item: var): void {
        if (!item) return
        root._pushHistory()
        root.watchSheetOpen = false
        root.profileDrawerOpen = false
        root.notificationsOpen = false
        root.activeDetail = item
        root.place = "detail"
    }

    function closeDetail(): void {
        if (root.canGoBack) root.goBack()
        else { root.activeDetail = null; root.place = "home" }
    }

    function goBack(): bool {
        if (root.backStack.length === 0) return false
        root.forwardStack = root.forwardStack.concat([root._snapshot()]).slice(-30)
        const prev = root.backStack[root.backStack.length - 1]
        root.backStack = root.backStack.slice(0, -1)
        root.watchSheetOpen = false
        root.activeDetail = prev.detail || null
        root.query = prev.query || ""
        root.settingsTab = prev.settingsTab || "appearance"
        root.place = prev.place || "home"
        return true
    }

    function goForward(): bool {
        if (root.forwardStack.length === 0) return false
        root.backStack = root.backStack.concat([root._snapshot()]).slice(-30)
        const next = root.forwardStack[root.forwardStack.length - 1]
        root.forwardStack = root.forwardStack.slice(0, -1)
        root.watchSheetOpen = false
        root.activeDetail = next.detail || null
        root.query = next.query || ""
        root.settingsTab = next.settingsTab || "appearance"
        root.place = next.place || "home"
        return true
    }

    function scriptPath(name: string): string {
        return decodeURIComponent(Qt.resolvedUrl("../scripts/" + name).toString().replace(/^file:\/\//, ""))
    }

    function refreshSecretStatus(): void {
        if (!root.open || secretReader.running) return
        secretReader.running = true
    }

    function saveSecret(name: string, value: string): void {
        if (!root.open || secretWriter.running) return
        root._pendingSecretPayload = JSON.stringify({ key: String(name), value: String(value || "") })
        secretWriter.running = true
    }

    onOpenChanged: {
        if (root.open) {
            root.profileGateVisible = adapter.showProfileGate
            root.profileDrawerOpen = false
            root.notificationsOpen = false
            root.refreshSecretStatus()
        } else {
            root.watchSheetOpen = false
            root.profileDrawerOpen = false
            root.notificationsOpen = false
            secretReader.running = false
            secretWriter.running = false
            root._pendingSecretPayload = ""
        }
    }

    Process {
        id: secretReader
        command: ["python3", root.scriptPath("save_secrets.py"), "--status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text)
                    if (parsed && typeof parsed === "object") root.secretStatus = parsed
                } catch (e) {}
            }
        }
    }

    Process {
        id: secretWriter
        stdinEnabled: true
        command: ["python3", root.scriptPath("save_secrets.py"), "--set"]
        onStarted: {
            secretWriter.write(root._pendingSecretPayload + "\n")
            secretWriter.stdinEnabled = false
        }
        onExited: code => {
            root._pendingSecretPayload = ""
            secretWriter.stdinEnabled = true
            if (code === 0) {
                root.statusError = ""
                root.refreshSecretStatus()
                root.secretsUpdated()
            } else {
                root.statusError = Translation.tr("Could not save credentials")
            }
        }
    }

    FileView {
        id: file
        path: Directories.pluginFile("media-corner")
        watchChanges: true
        onFileChanged: file.reload()
        onAdapterUpdated: file.writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) file.writeAdapter() }
        JsonAdapter {
            id: adapter
            property string theme: "vision-glass"
            property string layoutMode: "vision-glass"
            property string gridDensity: "comfortable"
            property string heroSize: "cinematic"
            property string cardAspect: "auto"
            property bool liquidGlass: true
            property real glassOpacity: 0.80
            property real glassBlur: 0.45
            property bool glassRim: true
            property string cornerStyle: "balanced"
            property string customThemeJson: "{\"dark\":true}"
            property string userPresetsJson: "[]"
            property string detailTransition: "cinema"
            property string cardMotion: "flip-step"
            property int cardHoverDelayMs: 3000
            property bool autoPreview: true
            property bool ambientGlow: true
            property bool soundEffects: true
            property real soundVolume: 0.45
            property bool showMatchPercent: true
            property bool showProfileGate: true

            property bool perfAnimations: true
            property bool perfGlassEffects: true
            property bool perfHeroAutoplay: true
            property bool perfSkeletonShimmer: true
            property bool perfLowResArt: false
            property int perfSkeletonDelayMs: 1000

            property string defaultPlayer: "builtin"
            property string subtitleLanguage: "eng"
            property bool subtitleAutoSelect: true
            property string playerMaxQuality: "auto"
            property bool playerAutoNext: true
            property int playerIntroSkipSec: 85
            property bool playerMpvHwdec: true
            property string playerSubSize: "md"
            property string playerSubBackdrop: "translucent"

            property int a11yTextScale: 100
            property bool a11yHighContrast: false
            property bool a11yReduceMotion: false
            property bool a11yKeyboardFocus: true

            property string cliEnabled: "{}"
            property string sourcesJson: "{\"schemaVersion\":1,\"sources\":[]}"
            property string mangaReadMode: "webtoon"
            property string bookTheme: "dark"
            property int bookFontScale: 100
        }
    }
}
