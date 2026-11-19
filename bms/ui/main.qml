import QtQuick 2.9
import QtGraphicalEffects 1.0
import CrowbarCollective 1.0

Item {
    id: root

    // QtGraphicalEffects' blurs (GaussianBlur, DropShadow...) get their shaders from a shared
    // builder that, when the first blur is made, queries the GPU through a GL context of its
    // own, made current on this thread: the engine's main thread. On Linux that thread draws
    // with the engine's GL context, which Qt doesn't know about, so the query left no context
    // current and the game's frames stopped reaching the screen (Steam Deck, main menu).
    // Made here, the query runs while this file is created, and BlackMesaUIInstance::
    // startInstance makes the engine's context current again right after. The theme below
    // loads later, without that safeguard, so it must not be the first to use a blur.
    GaussianBlur {
        width: 0
        height: 0
        visible: false
    }

    Loader {
        id: contentLoader
        anchors.fill: parent
        asynchronous: false
        source: BlackMesaEngine.currentScenePath
        // A Loader is a focus scope: without this the theme never gets the keys.
        focus: true

        // Whether a theme was loaded before this one, i.e. this load is a theme switch.
        property bool hasLoadedTheme: false

        // Switching themes makes the Loader hide the old theme's root before destroying it,
        // and its onVisibleChanged tells the engine to hide the whole UI panel. The new root
        // starts visible, so it never reports back: resync the engine with it.
        // A switch made from the console also destroys it while open, and the new theme's
        // starts closed; the engine still has it open, and its next toggle would only
        // close it. Close it in the engine too.
        onLoaded: {
            BlackMesaEngine.rootPanelVisibility = item.visible;

            if (hasLoadedTheme) {
                BlackMesaEngine.executeClientCommandUnrestricted("hideconsole");
            }

            hasLoadedTheme = true;
        }
    }
}
