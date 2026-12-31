import QtQuick 2.0
import calamares.slideshow 1.0
Presentation {
    Slide {
        Image {
            anchors.centerIn: parent
            width: parent.masterWidth * 0.95
            height: parent.masterHeight * 0.95
            fillMode: Image.PreserveAspectFit
            source: "slide.png"
        }
    }
}
