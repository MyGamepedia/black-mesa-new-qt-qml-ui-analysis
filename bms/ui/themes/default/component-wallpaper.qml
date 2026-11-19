import QtQuick 2.9
import QtGraphicalEffects 1.0
import CrowbarCollective 1.0

Item { id: wallpaper
    property alias backgroundImageUrl: backgroundImage.source
    property bool showImage: true
    property bool showExtras: false
    property bool showSkrim: false
    // Over the (blurred) game, rather than the menu's background.
    property bool isOverGame: false
    property bool suppressAnimations: false
    // How far the level image has faded in over what was shown before it (main.qml
    // animates it for a load picked in the menu). The menu's still stays under it until
    // it is all in.
    property real imageFadeIn: 1.0
    // The Black Mesa mark in the bottom right corner.
    property bool showMark: true
    // On, the mark fades out when hidden even while animations are suppressed: main.qml
    // turns it on while a load ends, when the two change together, so the loading
    // screen's mark always fades out on the way back to the menu.
    property bool forceMarkFadeOut: false
    // A still image over the level image and the background level (Theme.overrides),
    // and whether it is shown. On the main menu it shows without the shading.
    property string menuBackgroundSource: ""
    // The thumbnail of the save being loaded ("" for none), shown blurred over the level image.
    property string saveThumbnailSource: ""
    property bool showMenuBackground: false
    property bool isMainMenu: false
    // Whether the level image is a menu background's (the background level is loading).
    readonly property bool isMenuBackgroundLevel: _isMenuBackground(_mapname)
    // Whether an image is up behind the loading screen (the level's, or a save's
    // thumbnail), rather than plain black.
    readonly property bool hasLoadingImage: (backgroundImage.source != "" && backgroundImage.status === Image.Ready)
        || saveThumbnailLayer.visible

    // The level image fades in over the game (imageFadeIn): the skrim goes from the
    // in-game one to the loading screen's with it.
    property bool fadesInOverGame: false

    property real _skrimOpacity: isOverGame ? Theme.opacity.pageSkrimInGame
        : fadesInOverGame ? Theme.opacity.pageSkrimInGame + (Theme.opacity.pageSkrimLight - Theme.opacity.pageSkrimInGame) * imageFadeIn
        : Theme.opacity.pageSkrimLight
    property string _mapname

    // Menu background levels (backgroundNN) show their still from materials/console,
    // backgroundNN.vtf or backgroundNN_widescreen.vtf. Other levels are found by
    // _findLevelImage.
    function _isMenuBackground(mapname) {
        return /^background\d+$/.test(mapname || "");
    }

    // The image of a level that is not a menu background, chosen once per level:
    // { mapImagePath } for a multiplayer map, { backgroundMap } or { url } for a
    // campaign chapter.
    property var _levelImage: null

    // Shown instead when the image for this screen's shape is missing.
    property string _fallbackUrl: ""

    // No image until the next level names its own.
    function clearBackgroundImage() {
        _mapname = "";
        _levelImage = null;
        _fallbackUrl = "";
        backgroundImageUrl = "";
    }

    function updateBackgroundImage(mapname) {
        if (mapname && mapname !== _mapname) {
            _mapname = mapname;
            _levelImage = _isMenuBackground(mapname) ? null : _findLevelImage(mapname);
        }

        var url = _isMenuBackground(_mapname) ? _menuBackgroundUrl(_mapname) : _levelImageUrl();

        if (url && backgroundImageUrl !== url) {
            backgroundImageUrl = url;
        }
    }

    // A multiplayer map shows one of its own loading images (maps/<map>.txt), a
    // campaign map the image of its chapter (campaigns/*.json).
    function _findLevelImage(mapname) {
        const mapInfo = BlackMesaUtils.readMapInfo(mapname);

        if (mapInfo.images.length) {
            const image = mapInfo.images[Math.floor(Math.random() * mapInfo.images.length)];

            // The server puts a joining player at the camera this image was taken from
            // (info_observer_menu with this id), as the old loading screen did, so the
            // load ends on the same view. The team page opens on this image too.
            BlackMesaEngine.setConsoleVariableAsString("bm_loading_screen_index", image.key);

            return { mapImagePath: image.path };
        }

        // A chapter shows the still of its menu background level, as the menu does after
        // a save; else its full-size loading image, or its (smaller) New Game card image.
        const chapter = BlackMesaUtils.chapterOfMap(mapname);

        if (chapter && _isMenuBackground(chapter.backgroundMap)) {
            return { backgroundMap: chapter.backgroundMap };
        }

        const url = chapter ? chapter.loadingImageSource || chapter.imageSource : "";

        return url ? { url: url } : null;
    }

    function _levelImageUrl() {
        if (!_levelImage) {
            return "";
        }

        if (_levelImage.backgroundMap) {
            return _menuBackgroundUrl(_levelImage.backgroundMap);
        }

        if (!_levelImage.mapImagePath) {
            _fallbackUrl = "";
            return _levelImage.url;
        }

        // Full screen: the version made for this screen's shape, as the old loading
        // screen picked it, or else the plain one.
        const suffix = BlackMesaUtils.mapImageSuffix(appRoot.width, appRoot.height);

        _fallbackUrl = suffix !== "" ? BlackMesaUtils.mapImageUrl(_levelImage.mapImagePath, "") : "";

        return BlackMesaUtils.mapImageUrl(_levelImage.mapImagePath, suffix);
    }

    // Wide screens get the widescreen still, or the plain one if it's missing.
    function _menuBackgroundUrl(mapname) {
        const url = "image://game/materials/console/" + mapname;

        if (appRoot.width / appRoot.height >= 1.586) {
            _fallbackUrl = url + ".vtf";
            return url + "_widescreen.vtf";
        }

        _fallbackUrl = "";
        return url + ".vtf";
    }

    // The shape of the picture in the level image, 0 to stretch it over the screen as is.
    // Menu background stills are 512x512 textures holding a 16:9 (_widescreen) or 4:3
    // picture; the chapter images (JPGs) are their own size. Multiplayer map images
    // (other VTFs) are stretched, as they always were.
    function _pictureAspect(url, image) {
        const path = String(url);

        if (/\/materials\/console\/background\d+_widescreen\.vtf$/i.test(path)) {
            return 16 / 9;
        }

        if (/\/materials\/console\/background\d+\.vtf$/i.test(path)) {
            return 4 / 3;
        }

        if (!/\.vtf$/i.test(path) && image.implicitWidth > 0 && image.implicitHeight > 0) {
            return image.implicitWidth / image.implicitHeight;
        }

        return 0;
    }

    Image { id: backgroundImage
        // The game shows the same height on any screen, just more or less at the sides,
        // so the picture fits the screen's height with its sides cropped (wider screens
        // crop the top and bottom instead): it lines up with the level it fades into.
        readonly property real pictureAspect: _pictureAspect(source, backgroundImage)
        readonly property real screenAspect: wallpaper.height > 0 ? wallpaper.width / wallpaper.height : 0

        anchors.centerIn: parent
        width: pictureAspect > 0 && screenAspect < pictureAspect ? wallpaper.height * pictureAspect : wallpaper.width
        height: pictureAspect > 0 && screenAspect > pictureAspect ? wallpaper.width / pictureAspect : wallpaper.height
        opacity: showImage ? imageFadeIn : 0.0
        // Under a save's thumbnail it isn't seen, but fading the whole screen out (main.qml,
        // loadFadeOut) fades each item on its own, and it showed through the thumbnail.
        visible: !saveThumbnailLayer.visible

        onStatusChanged: {
            if (status === Image.Error && _fallbackUrl !== "") {
                const fallbackUrl = _fallbackUrl;

                _fallbackUrl = "";
                source = fallbackUrl;
            }
        }

        Behavior on opacity {
            enabled: !suppressAnimations
            NumberAnimation { target: backgroundImage; property: "opacity"; duration: 1250 }
        }
    }

    // A save's own thumbnail over the level image while it loads, blurred so its low
    // resolution doesn't show. Blurred 640 wide in the screen's shape and scaled up evenly,
    // so it costs one small pass. If it can't be read, the level image shows instead.
    Item { id: saveThumbnailLayer
        anchors.fill: parent
        opacity: backgroundImage.opacity
        visible: saveThumbnailSource !== "" && saveThumbnail.status === Image.Ready

        // 180x100 thumbnails come from builds before 640x360 (and the Linux one still), with
        // the HUD in them: more blur, and their edges (where the HUD is) cropped off. They
        // hold the whole screen squeezed into that size, whatever its shape (a Steam Deck
        // save is 16:10), so they are stretched back over the screen rather than fitted as
        // 16:9. Only right for the screen shape they were taken on; for now the size is all
        // that tells them apart.
        readonly property bool isSmall: saveThumbnail.implicitHeight > 0 && saveThumbnail.implicitHeight < 200

        // The screen's shape. Thumbnails are 360 tall in the shape of the screen they were
        // taken on (client.dll), and the game shows the same height on any screen, just
        // more or less at the sides: one from a wider screen (a 16:9 PC's on the Steam
        // Deck's 16:10) fits the height with its sides cropped, so it lines up with the
        // game it fades into; one from a narrower screen crops its top and bottom.
        Item { id: saveThumbnailFrame
            width: 640
            height: saveThumbnailLayer.width > 0
                ? Math.ceil(width * saveThumbnailLayer.height / saveThumbnailLayer.width) : 360
            clip: true
            visible: false

            Image { id: saveThumbnail
                anchors.centerIn: parent
                width: parent.width * (saveThumbnailLayer.isSmall ? 1.25 : 1.0)
                height: parent.height * (saveThumbnailLayer.isSmall ? 1.25 : 1.0)
                fillMode: saveThumbnailLayer.isSmall ? Image.Stretch : Image.PreserveAspectCrop
                source: saveThumbnailSource
                // A save written again keeps its file name.
                cache: false
                asynchronous: false
            }
        }

        GaussianBlur {
            width: saveThumbnailFrame.width
            height: saveThumbnailFrame.height
            source: saveThumbnailFrame
            radius: saveThumbnailLayer.isSmall ? 16 : 8
            samples: radius * 2 + 1
            cached: true
            transformOrigin: Item.TopLeft
            // Evenly: the frame already has the screen's shape.
            transform: Scale {
                xScale: saveThumbnailLayer.width / saveThumbnailFrame.width
                yScale: xScale
            }
        }
    }

    Image { id: menuBackground
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        source: menuBackgroundSource
        visible: showMenuBackground && source != ""
        // Under the level image while it fades in over it.
        z: imageFadeIn < 1.0 ? -1 : 0
    }

    Item {
        id: bottomLeftMesaLogo

        // Its size at 1920x1080, scaled by the screen's height like the footer
        // (component-footer.qml), so the inner corner of its square lines up with the
        // footer's top on any screen shape. Narrower screens show more of its width.
        width: Math.ceil(750 * Theme.heightScale)
        height: Math.ceil(738 * Theme.heightScale)

        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.margins: 0

        opacity: 0.0
        visible: opacity > 0.0

        // Fades in like the grey skrim, a little after it, and out quicker than it (at once
        // on loading screens).
        states: State {
            name: "shown"
            when: showMark
            PropertyChanges { target: bottomLeftMesaLogo; opacity: 1.0 }
        }

        transitions: [
            Transition {
                to: "shown"
                enabled: !suppressAnimations

                SequentialAnimation {
                    PauseAnimation { duration: 150 }
                    NumberAnimation { property: "opacity"; duration: 600 }
                }
            },
            Transition {
                from: "shown"
                enabled: !suppressAnimations || forceMarkFadeOut

                NumberAnimation { property: "opacity"; duration: 300 }
            }
        ]

        // The mark's shape, plain white, rendered at the size it is drawn so it stays sharp.
        Image { id: markShape
            anchors.fill: parent
            visible: false
            source: "image://game/ui/themes/default/images/logo-mark.svg"
            sourceSize: Qt.size(width, height)
        }

        // Its fade, left to right: grey #b3b3b3 at 0.32% opacity to #f5f5f5 at 26.2%. That
        // faint a fade has only some 67 8-bit opacity levels across the screen, which showed
        // as wide bands, so the opacity is dithered by half a level. Less so towards zero
        // opacity, where the blit's sqrt (BlitFrameBufferFragmentShader.glsl) would turn
        // the noise into visible specks over a bright scene.
        ShaderEffect {
            anchors.fill: parent
            // With the level image it sits on.
            opacity: imageFadeIn

            property variant shape: markShape

            fragmentShader: "
                varying highp vec2 qt_TexCoord0;
                uniform lowp float qt_Opacity;
                uniform sampler2D shape;

                void main() {
                    highp float x = qt_TexCoord0.x;
                    highp float coverage = texture2D(shape, qt_TexCoord0).a;
                    highp float alpha = mix(0.0032, 0.262, x) * coverage;
                    highp float grey = mix(179.0, 245.0, x) / 255.0;

                    // Interleaved gradient noise, -0.5 to 0.5; full strength from 4/255 opacity.
                    highp float noise = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
                    alpha = clamp(alpha + noise / 255.0 * clamp(alpha * 64.0, 0.0, 1.0), 0.0, 1.0);

                    gl_FragColor = vec4(grey * alpha, grey * alpha, grey * alpha, alpha) * qt_Opacity;
                }
            "
        }
    }

    // Shading behind the menu: a dark layer tinted orange towards the left, and the grey
    // skrim over it (pages other than the main menu, and in-game). The UI reaches the
    // screen through an 8-bit texture whose alpha is stretched on the way (see
    // BlitFrameBufferFragmentShader.glsl), so a layer whose alpha fades towards 0 shows
    // vertical lines however it is dithered. The dark layer's alpha is flat, so the orange
    // fades in its colour instead, where the steps are too small to see.
    Item { id: backgroundShading
        anchors.fill: parent

        property real extras: showExtras && !(menuBackground.visible && isMainMenu) ? 1.0 : 0.0
        property real skrimOpacity: showSkrim ? _skrimOpacity : 0.0

        Behavior on extras {
            enabled: !suppressAnimations
            NumberAnimation { duration: 1250 }
        }

        Behavior on skrimOpacity {
            enabled: !suppressAnimations
            NumberAnimation { duration: 600 }
        }

        visible: extras > 0.0 || skrimOpacity > 0.0

        // 35% dark, its colour orange at the left fading to plain dark at the right. The
        // orange makes up 13% of the screen at the left edge. It fades out as the skrim
        // comes up, where it was barely seen, and a theme can leave it out
        // (Theme.overrides.menuTint). Rectangle gradients are vertical only in Qt 5.9,
        // hence the shader. At 35% the colour has only a few dozen 8-bit levels across the
        // screen, which showed as wide faint bands, so it is dithered by half a level.
        ShaderEffect {
            anchors.fill: parent

            property color darkColor: Theme.colors.subNavBackground
            property color accentColor: Theme.colors.highlight
            property real darkStrength: 0.35 * backgroundShading.extras
            property real accentMix: (Theme.overrides.menuTint ? 0.13 / 0.35 : 0.0)
                * Math.max(0.0, 1.0 - backgroundShading.skrimOpacity / _skrimOpacity)

            fragmentShader: "
                varying highp vec2 qt_TexCoord0;
                uniform lowp float qt_Opacity;
                uniform highp vec4 darkColor;
                uniform highp vec4 accentColor;
                uniform highp float darkStrength;
                uniform highp float accentMix;

                void main() {
                    highp vec3 color = mix(darkColor.rgb, accentColor.rgb, accentMix * (1.0 - qt_TexCoord0.x));
                    // Interleaved gradient noise, -0.5 to 0.5.
                    highp float noise = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
                    // Premultiplied: the colour stays within the alpha.
                    highp vec3 premultiplied = clamp(color * darkStrength + noise / 255.0, 0.0, darkStrength);
                    gl_FragColor = vec4(premultiplied, darkStrength) * qt_Opacity;
                }
            "
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.colors.skrim
            opacity: backgroundShading.skrimOpacity
        }
    }
}
