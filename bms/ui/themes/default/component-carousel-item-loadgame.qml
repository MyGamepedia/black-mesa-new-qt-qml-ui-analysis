import QtQuick 2.9
import CrowbarCollective 1.0

// Save game card: date and save type under the title.
CarouselItem {
    property string saveType
    property string date

    readonly property string saveTypeLabel: {
        var labels = {
            autosave: L10n.strings.labels.autoSave,
            quick: L10n.strings.labels.quickSave,
            manual: L10n.strings.labels.manualSave
        };

        return labels[saveType] || "";
    }

    // Saving again rewrites the screenshot under the same file name.
    cacheThumbnail: false

    captionLabel: saveTypeLabel
    captionLabelIconSource: "image://game/ui/themes/default/images/save-file-icon.png"
    subtitle: date
}
