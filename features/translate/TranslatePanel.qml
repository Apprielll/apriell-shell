import QtQuick
import Quickshell
import Quickshell.Wayland
import "../.." as Apriell

PanelWindow {
    id: panelWindow

    required property var modelData
    readonly property string screenName: modelData ? modelData.name : "screen"
    readonly property bool opened: Apriell.Translate.opened && Apriell.Translate.screenName === screenName
    property bool closing: false
    property bool panelShown: false
    property string picker: ""
    property var matches: []
    property string languageQuery: ""

    screen: modelData
    anchors { top: true; left: true; bottom: true }
    implicitWidth: opened || closing ? screen.width : 1
    margins.top: Apriell.Theme.retroBarHeight
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"
    visible: true
    WlrLayershell.namespace: "apriell-translate"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function findLanguages() {
        const query = languageQuery.toLowerCase().trim();
        matches = Apriell.Translate.languages.filter(item => !query || (item.name + " " + item.code).toLowerCase().includes(query)).slice(0, 80);
    }

    function showPicker(kind) {
        picker = kind;
        languageField.text = "";
        languageQuery = "";
        findLanguages();
        Qt.callLater(() => languageField.forceActiveFocus());
    }

    function chooseLanguage(code) {
        if (picker === "source") Apriell.Translate.source = code;
        else Apriell.Translate.target = code;
        picker = "";
        Apriell.Translate.clearResult();
        Qt.callLater(() => sourceField.forceActiveFocus());
    }

    function cycleProvider() {
        const values = ["auto", "mymemory", "apertium"];
        Apriell.Translate.provider = values[(values.indexOf(Apriell.Translate.provider) + 1) % values.length];
        Apriell.Translate.clearResult();
    }

    function toggleMode() {
        Apriell.Translate.mode = Apriell.Translate.mode === "translation" ? "dictionary" : "translation";
        Apriell.Translate.clearResult();
    }

    function handleKey(event) {
        if (event.key === Qt.Key_Escape) {
            if (picker) picker = "";
            else Apriell.Translate.close();
            event.accepted = true;
        } else if (event.modifiers & Qt.ControlModifier) {
            if (event.key === Qt.Key_S) showPicker("target");
            else if (event.key === Qt.Key_D) toggleMode();
            else if (event.key === Qt.Key_O) cycleProvider();
            else if (event.key === Qt.Key_W) Apriell.Translate.replaceSelection();
            else return;
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (picker) {
                if (matches.length) chooseLanguage(matches[0].code);
                else if (/^[a-z]{2,3}([-_][a-z]{2,12})?$/i.test(languageQuery)) chooseLanguage(languageQuery.toLowerCase());
            } else if (Apriell.Translate.resultText) Apriell.Translate.copyResult();
            else Apriell.Translate.lookup();
            event.accepted = true;
        }
    }

    onOpenedChanged: {
        if (opened) {
            closeTimer.stop();
            closing = false;
            panelShown = true;
            picker = "";
            sourceField.text = Apriell.Translate.sourceText;
            Qt.callLater(() => sourceField.forceActiveFocus());
        } else {
            closing = true;
            panelShown = false;
            closeTimer.restart();
        }
    }

    Component.onCompleted: Apriell.Translate.registerScreen(screenName)

    Timer { id: closeTimer; interval: 220; onTriggered: panelWindow.closing = false }

    Item {
        anchors.fill: parent
        visible: panelWindow.opened
        MouseArea { anchors.fill: parent; onClicked: Apriell.Translate.close() }
    }

    Rectangle {
        x: frame.x + 3
        y: frame.y + 3
        width: frame.width
        height: frame.height
        color: Apriell.Theme.retroHighlight
        visible: panelWindow.opened || panelWindow.closing
        opacity: panelWindow.panelShown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
    }

    Rectangle {
        id: frame
        width: Math.min(690, panelWindow.screen.width * 0.94)
        height: Math.min(488, panelWindow.screen.height * 0.78)
        x: (panelWindow.width - width) / 2
        y: (panelWindow.height - height) / 2
        color: Qt.rgba(46 / 255, 45 / 255, 42 / 255, 0.96)
        border.width: 2
        border.color: Apriell.Theme.retroHighlight
        visible: panelWindow.opened || panelWindow.closing
        opacity: panelWindow.panelShown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180 } }

        Column {
            anchors.fill: parent
            anchors.margins: 2
            spacing: 0

            Item {
                width: parent.width
                height: 34
                Text {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "TRANSLATE / DICTIONARY"
                    color: Apriell.Theme.retroText
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 13
                    font.bold: true
                    font.letterSpacing: 0.7
                }
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: Apriell.Translate.busy ? "WORKING..." : Apriell.Translate.detected ? "DETECTED: " + Apriell.Translate.languageName(Apriell.Translate.detected).toUpperCase() : "SOURCE: AUTO"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 11
                }
            }

            Rectangle { width: parent.width; height: 1; color: Apriell.Theme.retroSecondary; opacity: 0.3 }

            Item {
                width: parent.width
                height: 85
                Text {
                    x: 12
                    y: 8
                    text: "SELECTED TEXT / EDIT TO TRANSLATE"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 10
                }
                Rectangle {
                    x: 12
                    y: 28
                    width: parent.width - 24
                    height: 49
                    color: Qt.rgba(0, 0, 0, 0.18)
                    border.width: 1
                    border.color: sourceField.activeFocus ? Apriell.Theme.retroHighlight : Apriell.Theme.retroSecondary
                    Flickable {
                        anchors.fill: parent
                        anchors.margins: 7
                        clip: true
                        contentWidth: width
                        contentHeight: Math.max(height, sourceField.implicitHeight)
                        TextEdit {
                            id: sourceField
                            width: parent.width
                            height: Math.max(parent.height, implicitHeight)
                            color: Apriell.Theme.retroText
                            selectionColor: Apriell.Theme.retroHighlight
                            selectedTextColor: Apriell.Theme.retroBackground
                            font.family: "Noto Sans"
                            font.pixelSize: 14
                            wrapMode: TextEdit.WrapAnywhere
                            Keys.priority: Keys.BeforeItem
                            Keys.onPressed: event => panelWindow.handleKey(event)
                            onTextChanged: {
                                if (Apriell.Translate.sourceText !== text) {
                                    Apriell.Translate.sourceText = text;
                                    Apriell.Translate.clearResult();
                                    Apriell.Translate.detected = "";
                                }
                            }
                        }
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: Apriell.Theme.retroSecondary; opacity: 0.3 }

            Item {
                width: parent.width
                height: 50
                Row {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    Repeater {
                        model: ["source", "arrow", "target", "mode", "provider"]
                        delegate: Rectangle {
                            required property string modelData
                            width: modelData === "provider" ? 138 : modelData === "mode" ? 112 : modelData === "arrow" ? 21 : 127
                            height: 30
                            color: modelData === "arrow" ? "transparent" : Qt.rgba(0, 0, 0, 0.16)
                            border.width: modelData === "arrow" ? 0 : 1
                            border.color: Apriell.Theme.retroSecondary
                            Text {
                                anchors.centerIn: parent
                                width: parent.width - 8
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: modelData === "source" ? Apriell.Translate.languageName(Apriell.Translate.source) + " ▾" : modelData === "target" ? Apriell.Translate.languageName(Apriell.Translate.target) + " ▾" : modelData === "mode" ? (Apriell.Translate.mode === "translation" ? "Translation ▾" : "Dictionary ▾") : modelData === "provider" ? (Apriell.Translate.provider === "auto" ? "Auto provider ▾" : Apriell.Translate.provider === "mymemory" ? "MyMemory ▾" : "Apertium ▾") : "→"
                                color: Apriell.Theme.retroText
                                font.family: Apriell.Theme.retroFontFamily
                                font.pixelSize: 11
                            }
                            MouseArea {
                                anchors.fill: parent
                                enabled: modelData !== "arrow"
                                onClicked: {
                                    if (modelData === "source" || modelData === "target") panelWindow.showPicker(modelData);
                                    else if (modelData === "mode") panelWindow.toggleMode();
                                    else panelWindow.cycleProvider();
                                }
                            }
                        }
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: Apriell.Theme.retroSecondary; opacity: 0.3 }

            Flickable {
                id: resultFlick
                width: parent.width
                height: Math.max(120, frame.height - 251)
                clip: true
                contentWidth: width
                contentHeight: resultColumn.implicitHeight + 24
                Column {
                    id: resultColumn
                    x: 13
                    y: 11
                    width: resultFlick.width - 26
                    spacing: 9
                    Text {
                        width: parent.width
                        text: Apriell.Translate.mode === "translation" ? "TRANSLATION" : "DICTIONARY"
                        color: Apriell.Theme.retroSecondary
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 10
                        font.letterSpacing: 0.8
                    }
                    Text {
                        width: parent.width
                        text: Apriell.Translate.busy ? "Contacting free provider..." : Apriell.Translate.error ? Apriell.Translate.error : Apriell.Translate.resultText ? Apriell.Translate.resultText : "Press Enter to look up this text"
                        color: Apriell.Translate.error ? Apriell.Theme.retroHighlight : Apriell.Theme.retroText
                        font.family: "Noto Sans"
                        font.pixelSize: Apriell.Translate.resultText ? 20 : 13
                        wrapMode: Text.WrapAnywhere
                        horizontalAlignment: /^(ar|he|fa|ur|ps|sd|yi)(-|$)/.test(Apriell.Translate.target) && Apriell.Translate.mode === "translation" ? Text.AlignRight : Text.AlignLeft
                    }
                    Text {
                        width: parent.width
                        text: Apriell.Translate.phonetic
                        visible: !!text
                        color: Apriell.Theme.retroSecondary
                        font.family: "Noto Sans"
                        font.pixelSize: 13
                    }
                    Repeater {
                        model: Apriell.Translate.definitions
                        delegate: Text {
                            required property var modelData
                            width: resultColumn.width
                            text: (modelData.partOfSpeech ? modelData.partOfSpeech + " · " : "") + modelData.definition + (modelData.example ? "\n  “" + modelData.example + "”" : "")
                            color: Apriell.Theme.retroText
                            font.family: "Noto Sans"
                            font.pixelSize: 13
                            wrapMode: Text.WrapAnywhere
                        }
                    }
                    Text {
                        width: parent.width
                        text: Apriell.Translate.synonyms.length ? "Synonyms: " + Apriell.Translate.synonyms.join(", ") : ""
                        visible: !!text
                        color: Apriell.Theme.retroSecondary
                        font.family: "Noto Sans"
                        font.pixelSize: 12
                        wrapMode: Text.WrapAnywhere
                    }
                    Text {
                        width: parent.width
                        text: Apriell.Translate.antonyms.length ? "Antonyms: " + Apriell.Translate.antonyms.join(", ") : ""
                        visible: !!text
                        color: Apriell.Theme.retroSecondary
                        font.family: "Noto Sans"
                        font.pixelSize: 12
                        wrapMode: Text.WrapAnywhere
                    }
                    Text {
                        width: parent.width
                        text: Apriell.Translate.usedProvider ? "via " + Apriell.Translate.usedProvider : Apriell.Translate.notice
                        color: Apriell.Theme.retroSecondary
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 11
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: Apriell.Theme.retroSecondary; opacity: 0.3 }

            Item {
                width: parent.width
                height: 37
                Text {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 24
                    text: "ONLINE · Text is sent to MyMemory or Apertium; dictionary to Dictionary API or Wiktionary"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }
            Rectangle { width: parent.width; height: 1; color: Apriell.Theme.retroSecondary; opacity: 0.3 }
            Item {
                width: parent.width
                height: 32
                Text {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "↵ look up / copy    ctrl+w replace    ctrl+s target    ctrl+d mode    ctrl+o provider    esc close"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 10
                }
            }
        }
    }

    Rectangle {
        id: pickerFrame
        x: frame.x + 12
        y: frame.y + 131
        width: Math.min(360, frame.width - 24)
        height: 270
        visible: panelWindow.opened && !!panelWindow.picker
        color: Apriell.Theme.retroBackground
        border.width: 2
        border.color: Apriell.Theme.retroHighlight
        Column {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 5
            Text {
                text: panelWindow.picker === "source" ? "SOURCE LANGUAGE" : "TARGET LANGUAGE"
                color: Apriell.Theme.retroText
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 11
            }
            TextInput {
                id: languageField
                width: parent.width
                height: 29
                color: Apriell.Theme.retroText
                font.family: "Noto Sans"
                font.pixelSize: 13
                verticalAlignment: TextInput.AlignVCenter
                leftPadding: 7
                onTextChanged: { panelWindow.languageQuery = text; panelWindow.findLanguages(); }
                Keys.priority: Keys.BeforeItem
                Keys.onPressed: event => panelWindow.handleKey(event)
                Rectangle { anchors.fill: parent; z: -1; color: "transparent"; border.width: 1; border.color: Apriell.Theme.retroSecondary }
                Text { x: 7; anchors.verticalCenter: parent.verticalCenter; text: "Search name or code"; color: Apriell.Theme.retroMuted; font: languageField.font; visible: !languageField.text }
            }
            Flickable {
                width: parent.width
                height: 185
                contentWidth: width
                contentHeight: languageColumn.implicitHeight
                clip: true
                Column {
                    id: languageColumn
                    width: parent.width
                    Repeater {
                        model: panelWindow.picker === "source" ? [{code: "auto", name: "Auto detect"}].concat(panelWindow.matches) : panelWindow.matches
                        delegate: Rectangle {
                            required property var modelData
                            width: languageColumn.width
                            height: 29
                            color: mouse.containsMouse ? Apriell.Theme.retroHighlight : "transparent"
                            Text {
                                x: 6
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 12
                                text: modelData.name + "  [" + modelData.code + "]"
                                color: mouse.containsMouse ? Apriell.Theme.retroBackground : Apriell.Theme.retroText
                                font.family: "Noto Sans"
                                font.pixelSize: 12
                                elide: Text.ElideRight
                            }
                            MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: panelWindow.chooseLanguage(modelData.code) }
                        }
                    }
                }
            }
            Text {
                text: Apriell.Translate.staleLanguages ? "Cached/offline list · enter a code if missing" : "Enter a language code if missing from list"
                color: Apriell.Theme.retroSecondary
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 10
            }
        }
    }
}
