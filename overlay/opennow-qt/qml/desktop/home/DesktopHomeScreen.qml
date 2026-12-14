pragma ComponentBehavior: Bound

import QtQuick
import QtCore as Core
import QtQuick.Controls
import OpenNOW

FocusScope {
    id: root
    objectName: "desktopHomeScreen"

    readonly property string pageTitle: "Juegos"
    readonly property string pageSubtitle: ShellStore.catalogTotalCount
        ? qsTr("%1 games").arg(ShellStore.catalogTotalCount)
        : qsTr("Your library")
    property int focusZone: 0
    property int focusIndex: 0
    property bool active: true

    Core.Settings { id: profiles; category: "MacViewController"; property string saved: "{}" }
    property var profileGame: null
    readonly property string profileKey: JSON.stringify([String(ShellStore.authSession?.user?.userId || ""), ShellStore.gameIdentity(profileGame)])
    readonly property var profileMap: {
        try { return JSON.parse(profiles.saved) || {} } catch (e) { return {} }
    }
    function normalizePad(s) {
        function clamp(v, max, fallback) {
            return Number.isFinite(v) ? Math.min(max, Math.max(0, Math.round(v))) : fallback
        }
        return {
            swapControllerAB: s.swapControllerAB === true,
            controllerLeftStickDeadzone: clamp(s.controllerLeftStickDeadzone, 50, 5),
            controllerRightStickDeadzone: clamp(s.controllerRightStickDeadzone, 50, 5),
            controllerVibrationIntensity: clamp(s.controllerVibrationIntensity, 100, 100)
        }
    }
    function saveProfile(remove) {
        const all = Object.assign({}, profileMap)
        if (remove) delete all[profileKey]
        else all[profileKey] = normalizePad(ShellStore.settings)
        profiles.saved = JSON.stringify(all)
    }
    function applyProfile() {
        const entry = profileMap[profileKey]
        if (!entry) return
        const safe = normalizePad(entry)
        for (const k of Object.keys(safe)) {
            if (ShellStore.settings[k] === safe[k]) continue
            ShellStore.applySetting(k, safe[k])
            ShellStore.setSetting(k, safe[k])
        }
    }
    Menu {
        id: padMenu
        width: 340
        MenuItem { text: "Guardar ajustes de mando para este juego"; onTriggered: root.saveProfile(false) }
        MenuItem { text: "Aplicar perfil a los ajustes globales"; enabled: !!root.profileMap[root.profileKey]; onTriggered: root.applyProfile() }
        MenuItem { text: "Borrar perfil guardado"; enabled: !!root.profileMap[root.profileKey]; onTriggered: root.saveProfile(true) }
    }
    signal routeRequested(string route)
    signal gameRequested(var game)
    signal playRequested(var game)

    anchors.fill: parent
    focus: active
    clip: true
    Accessible.role: Accessible.Pane
    Accessible.name: pageTitle

    readonly property var games: (ShellStore.catalogGames || []).filter(game => !ShellStore.isHidden(game))
    readonly property bool catalogLoading: ShellStore.catalogInitialLoading
    readonly property var heroSlides: (newGames.length ? newGames : games).slice(0,6).map(game => ({
        kind: "game",
        title: String(game.title || ""),
        body: String(game.publisherName || ""),
        image: DesktopTokens.artworkUrl(game, true),
        game: game
    }))
    readonly property var newGames: (ShellStore.newlyAddedGames || []).filter(g => !ShellStore.isHidden(g))
    readonly property var maintenance: games.filter(g => {
        const v = (g.variants || [])[Number(g.selectedVariantIndex || 0)]
        return v && v.stateDetails && v.stateDetails.__typename === "VariantGfnMaintenanceMetadata"
    })
    readonly property var jumpGames: root.games.filter(game => Boolean(game.lastPlayed))
        .sort((left, right) => String(right.lastPlayed).localeCompare(String(left.lastPlayed)))

    readonly property var favoriteGames: root.games.filter(game => ShellStore.isFavorite(game))

    readonly property var libraryGames: root.games
    readonly property var rows: [heroRow, newRail, libraryRail, jumpRail, favoriteRail, maintenanceRail]
    readonly property int railGap: 10
    readonly property int homeTileCount: Math.max(1, Math.min(7, Math.floor((contentFlick.width - 48) / 230)))
    readonly property int homeTileWidth: Math.max(140, Math.floor((contentFlick.width - 48) / (homeTileCount + 0.25)) - railGap)
    readonly property int homeTileHeight: Math.round(homeTileWidth * 9 / 16)

    function zoneGames(zone) {
        const row = root.rows[zone]
        return row && row.games ? row.games : []
    }

    component GameShelf: Column {
        id: rail
        required property int zone
        required property string title
        required property var games
        property bool loading: false
        property string libraryAction: "Ver todo  ›"
        visible: games.length > 0 || loading
        width: parent.width
        spacing: 8

        Item {
            width: parent.width
            height: Math.max(shelfTitle.implicitHeight, seeAll.implicitHeight)
            Text {
                id: shelfTitle
                width: Math.max(0, seeAll.x - 12)
                anchors.verticalCenter: parent.verticalCenter
                text: rail.title
                elide: Text.ElideRight
                color: DesktopTokens.text
                font.family: Theme.displayFont
                font.pixelSize: DesktopTokens.headingSize
                font.weight: Font.DemiBold
            }
            Text {
                id: seeAll
                visible: rail.libraryAction !== ""
                x: parent.width - width
                anchors.verticalCenter: parent.verticalCenter
                text: rail.libraryAction
                color: seeAllHover.hovered ? DesktopTokens.text : DesktopTokens.textMuted
                font.family: Theme.bodyFont
                font.pixelSize: DesktopTokens.smallSize
                font.weight: Font.Bold
                Accessible.role: Accessible.Link
                Accessible.onPressAction: root.routeRequested(rail.zone === 1 ? "store" : "library")
                HoverHandler { id: seeAllHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.routeRequested(rail.zone === 1 ? "store" : "library") }
            }
        }

        function reveal(i) {
            if (i >= 0 && i < list.count) list.positionViewAtIndex(i, ListView.Contain)
        }
        ListView {
            id: list
            width: parent.width
            height: root.homeTileHeight + 16
            clip: true
            orientation: ListView.Horizontal
            boundsBehavior: Flickable.StopAtBounds
            spacing: root.railGap
            model: rail.loading && !rail.games.length ? root.homeTileCount : rail.games.length
            ScrollBar.horizontal: ScrollBar { policy: ScrollBar.AsNeeded }
            delegate: Item {
                id: slot
                required property int index
                readonly property var game: rail.games[index] || null
                width: root.homeTileWidth
                height: root.homeTileHeight + 16
                DesktopHomePoster {
                    y: 6
                    visible: !!slot.game
                    game: slot.game || ({})
                    tileWidth: root.homeTileWidth
                    tileHeight: root.homeTileHeight
                    current: root.focusZone === rail.zone && root.focusIndex === slot.index
                    onActivated: root.openGame(slot.game)
                    onPlayRequested: root.playRequested(slot.game)
                }
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    enabled: !!slot.game && !!ShellStore.gameIdentity(slot.game)
                    onTapped: { root.profileGame = slot.game; padMenu.popup() }
                }
                Rectangle { visible: !slot.game; y: 6; width: parent.width; height: root.homeTileHeight; color: "#292929" }
            }
        }
    }

    function setSelection(zone, index) {
        root.focusZone = Math.max(0, Math.min(root.rows.length - 1, zone))
        const count = root.focusZone === 0 ? (heroRow.visible ? 2 : 0) : root.zoneGames(root.focusZone).length
        root.focusIndex = Math.max(0, Math.min(Math.max(0, count - 1), index))
        root.ensureSelectionVisible()
    }

    function ensureSelectionVisible() {
        const row = root.rows[root.focusZone]
        if (root.focusZone > 0) row.reveal(root.focusIndex)
        const top = row.y + homeColumn.y
        const bottom = top + row.height
        const maximum = Math.max(0, contentFlick.contentHeight - contentFlick.height)
        if (top < contentFlick.contentY)
            contentFlick.contentY = Math.min(maximum, top)
        else if (bottom > contentFlick.contentY + contentFlick.height)
            contentFlick.contentY = Math.min(maximum, Math.max(0, bottom - contentFlick.height + 12))
    }

    function moveHorizontal(delta) {
        if (!root.rows[root.focusZone].visible) { root.moveVertical(1); return }
        const count = root.focusZone === 0 ? (heroRow.visible ? 2 : 0) : root.zoneGames(root.focusZone).length
        if (count <= 0)
            return
        if (root.focusZone === 0 && (root.focusIndex + delta < 0 || root.focusIndex + delta > 1)) {
            heroRow.currentSlide = (heroRow.currentSlide + delta + heroRow.slides.length) % heroRow.slides.length
            return
        }
        root.setSelection(root.focusZone, Math.max(0, Math.min(count - 1, root.focusIndex + delta)))
    }

    function moveVertical(delta) {
        let nextZone = root.focusZone + delta
        while (nextZone >= 0 && nextZone < root.rows.length
                && !(nextZone === 0 ? heroRow.visible : root.zoneGames(nextZone).length))
            nextZone += delta
        if (nextZone < 0 || nextZone >= root.rows.length)
            return
        let nextIndex = root.focusIndex
        if (nextZone === 0)
            nextIndex = Math.min(1, Math.round(root.focusIndex / 4))
        else if (root.focusZone === 0)
            nextIndex = Math.min(8, root.focusIndex * 2)
        root.setSelection(nextZone, nextIndex)
    }

    function openGame(game) {
        if (!game)
            return
        root.gameRequested(game)
    }

    function activateSelection() {
        if (!root.rows[root.focusZone].visible) { root.moveVertical(1); return }
        if (root.focusZone === 0) {
            if (heroRow.slideGame && root.focusIndex === 0)
                root.playRequested(heroRow.slideGame)
            else if (root.focusIndex === 1)
                root.openGame(heroRow.slideGame)
            return
        }
        const selectedGames = root.zoneGames(root.focusZone)
        if (selectedGames.length > root.focusIndex)
            root.openGame(selectedGames[root.focusIndex])
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Left) {
            root.moveHorizontal(-1)
        } else if (event.key === Qt.Key_Right) {
            root.moveHorizontal(1)
        } else if (event.key === Qt.Key_Up) {
            root.moveVertical(-1)
        } else if (event.key === Qt.Key_Down) {
            root.moveVertical(1)
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            root.activateSelection()
        } else {
            return
        }
        event.accepted = true
    }

    Rectangle { anchors.fill: parent; color: Theme.lightMode ? "#f5f5f5" : "#1a1a1a" }
    Flickable {
        id: contentFlick
        anchors.fill: parent
        contentWidth: width
        contentHeight: Math.max(height, homeColumn.implicitHeight + 28)
        clip: true
        interactive: true
        boundsBehavior: Flickable.StopAtBounds
        flickDeceleration: 5200
        maximumFlickVelocity: 2200
        Accessible.role: Accessible.Pane
        ScrollBar.vertical: ScrollBar {}

        Column {
            id: homeColumn
            x: 24
            y: 0
            width: contentFlick.width - 48
            spacing: 16

            DesktopGameCarousel {
                id: heroRow
                objectName: "desktopHomeNewGames"
                visible: slides.length > 0
                x: -24
                width: contentFlick.width
                height: Math.max(260, Math.min(520, width * 0.32))
                slides: root.heroSlides
                gameLabel: "GEFORCE NOW"
                autoAdvance: root.active && !contentFlick.moving
                    && contentFlick.contentY < y + homeColumn.y + height
                selectedAction: root.focusZone === 0 && AppController.inputMode !== "pointer" ? root.focusIndex : -1
                onPlayRequested: game => root.playRequested(game)
                onDetailsRequested: game => root.openGame(game)
            }

            GameShelf { id: newRail; zone: 1; title: "GFN Thursday · Novedades"; games: root.newGames; libraryAction: "Tienda  ›" }
            GameShelf { id: libraryRail; zone: 2; title: "Mi biblioteca"; games: root.libraryGames; loading: root.catalogLoading }
            GameShelf { id: jumpRail; zone: 3; title: "Seguir jugando"; games: root.jumpGames; libraryAction: "" }
            GameShelf { id: favoriteRail; zone: 4; title: "Favoritos"; games: root.favoriteGames; libraryAction: "" }
            GameShelf { id: maintenanceRail; zone: 5; title: "En mantenimiento"; games: root.maintenance; libraryAction: "" }
        }
    }

    function loadNewlyAdded() {
        if (active)
            ShellStore.ensureNewlyAdded()
    }

    onActiveChanged: loadNewlyAdded()
    Connections {
        target: ShellStore
        function onReadyChanged() { root.loadNewlyAdded() }
        function onStoreSessionReset() { root.loadNewlyAdded() }
    }

    Component.onCompleted: {
        root.loadNewlyAdded()
        root.focusZone = 0
        root.focusIndex = Math.max(0, Math.min(1, ShellStore.focusIndex("desktop-home")))
        if (root.active)
            Qt.callLater(root.forceActiveFocus)
    }
    onFocusIndexChanged: ShellStore.rememberFocus("desktop-home", focusIndex)
}
