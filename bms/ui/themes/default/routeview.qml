import QtQuick 2.9
import CrowbarCollective 1.0

FocusScope {
    // No anchors here: route views live in the router's StackView, which positions
    // its items itself and warns about anchored items ("conflicting anchors").
    // parent is null once the StackView has popped this view.
    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    // signal that allows any child of the route view to make a route request
    signal routeRequest(string routeName)

    // signal that the child route wants to load a savegame file
    signal loadGameRequest(var savegame);

    // signal that the child route wants to load a map
    signal loadMapRequest(string filename, string mapname);

    // signal that the child route wants to save the game.
    // if savegame is null, a new save should be created
    signal saveGameRequest(string filename);

    // this is a hack so that we can find out what route we are at
    // after blindly popping the current route
    property string routeName

    property bool isInGame

    // Set by the router once it has connected the request signals above; a page
    // that becomes current again (e.g. going back to the menu) is not reconnected.
    property bool isConnectedToRouter: false

    opacity: 0
}
