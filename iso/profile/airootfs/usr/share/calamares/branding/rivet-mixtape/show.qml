// The picture while Rivet Mixtape installs: the live session, as the README shows it
// (build.sh copies docs/live-session.jpg in), fitted whole into the slideshow area at its own
// shape, on the sidebar's color, however big the installer's window is.
import QtQuick 2.15
import calamares.slideshow 1.0

Presentation {
    id: presentation

    Rectangle {
        anchors.fill: parent
        color: "#21191c"
    }

    Slide {
        anchors.fill: parent

        Image {
            anchors.fill: parent
            anchors.margins: 12
            source: "live-session.jpg"
            fillMode: Image.PreserveAspectFit
            horizontalAlignment: Image.AlignHCenter
            verticalAlignment: Image.AlignVCenter
            smooth: true
            mipmap: true
        }
    }
}
