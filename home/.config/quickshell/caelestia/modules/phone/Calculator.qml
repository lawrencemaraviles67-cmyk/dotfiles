// Calculator
pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.services

Rectangle {
    id: root

    property string expression
    property bool done // "=" was just pressed

    readonly property string result: evaluate(expression)

    signal closed

    color: Colours.palette.m3surfaceContainerLow
    focus: true

    function format(value: real): string {
        if (!isFinite(value))
            return "Can't divide by zero";
        return String(parseFloat(value.toPrecision(12)));
    }

    // Small parser: + - * / with the usual order, brackets, percent and minus signs
    function evaluate(text: string): string {
        let pos = 0;
        let ok = true;
        // Brackets left open are closed for you
        let source = text;
        for (let open = (text.match(/\(/g)?.length ?? 0) - (text.match(/\)/g)?.length ?? 0); open > 0; open--)
            source += ")";

        function sum() {
            let value = product();
            while (source[pos] === "+" || source[pos] === "-") {
                const op = source[pos++];
                const next = product();
                value = op === "+" ? value + next : value - next;
            }
            return value;
        }
        function product() {
            let value = factor();
            while (source[pos] === "*" || source[pos] === "/" || source[pos] === "(") {
                const op = source[pos] === "(" ? "*" : source[pos++];
                const next = factor();
                value = op === "*" ? value * next : value / next;
            }
            return value;
        }
        function factor() {
            if (source[pos] === "-") {
                pos++;
                return -factor();
            }
            let value = 0;
            if (source[pos] === "(") {
                pos++;
                value = sum();
                if (source[pos] === ")")
                    pos++;
                else
                    ok = false;
            } else {
                const match = /^(\d+\.?\d*|\.\d+)(e[+-]?\d+)?/.exec(source.slice(pos));
                if (!match) {
                    ok = false;
                    return 0;
                }
                pos += match[0].length;
                value = Number(match[0]);
            }
            while (source[pos] === "%") {
                pos++;
                value /= 100;
            }
            return value;
        }

        if (!source)
            return "";
        const value = sum();
        return ok && pos === source.length ? format(value) : "";
    }

    function press(key: string): void {
        if (key === "C") {
            expression = "";
        } else if (key === "del") {
            expression = done ? "" : expression.slice(0, -1);
        } else if (key === "=") {
            if (result && !/[a-z]{3}/.test(result)) {
                expression = result;
                done = true;
            }
            return;
        } else if (key === "()") {
            const open = (expression.match(/\(/g)?.length ?? 0) - (expression.match(/\)/g)?.length ?? 0);
            expression += open > 0 && /[\d.)%]$/.test(expression) ? ")" : "(";
        } else if ("+-*/".includes(key)) {
            // A second operator replaces the first, except for a minus sign after * or /
            if (key === "-" && /[*/(]$/.test(expression))
                expression += key;
            else if (expression || key === "-")
                expression = expression.replace(/[+\-*/]+$/, "") + key;
        } else {
            expression = (done && key !== "%" ? "" : expression) + key;
        }
        done = false;
    }

    function pretty(text: string): string {
        return text.replace(/\*/g, "×").replace(/\//g, "÷").replace(/-/g, "−");
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            press("=");
        else if (event.key === Qt.Key_Backspace)
            press("del");
        else if (event.key === Qt.Key_Escape)
            closed();
        else if (event.text && "0123456789.+-*/%=".includes(event.text))
            press(event.text);
        else if (event.text === "(" || event.text === ")") {
            expression += event.text;
            done = false;
        } else
            return;
        event.accepted = true;
    }

    Component.onCompleted: forceActiveFocus()

    MouseArea {
        anchors.fill: parent
        onClicked: root.forceActiveFocus()
        onWheel: wheel => wheel.accepted = true
    }

    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: pad.top
        anchors.margins: 14

        Text {
            anchors.left: parent.left
            text: "Calculator"
            color: Colours.palette.m3primary
            font: Tokens.font.body.medium
        }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 6

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignRight
                wrapMode: Text.WrapAnywhere
                maximumLineCount: 3
                elide: Text.ElideLeft
                text: root.pretty(root.expression) || "0"
                color: Colours.palette.m3onSurface
                font.pixelSize: 34
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
                text: root.done || !root.result || root.result === root.expression ? " " : `= ${root.pretty(root.result)}`
                color: Colours.palette.m3outline
                font.pixelSize: 20
            }
        }
    }

    Grid {
        id: pad

        readonly property real cell: (width - 3 * spacing) / 4

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 12
        columns: 4
        spacing: 8

        Repeater {
            model: ["C", "()", "%", "/", "7", "8", "9", "*", "4", "5", "6", "-", "1", "2", "3", "+", "0", ".", "del", "="]

            Rectangle {
                id: key

                required property string modelData

                readonly property bool operator: "+-*/=".includes(modelData)

                width: pad.cell
                height: Math.min(pad.cell, (root.height - 150) / 5 - pad.spacing)
                radius: tap.pressed ? 12 : height / 2
                color: modelData === "=" ? Colours.palette.m3primary : operator ? Colours.palette.m3secondaryContainer : modelData === "C" ? Colours.palette.m3tertiaryContainer : Colours.palette.m3surfaceContainerHighest

                Behavior on radius {
                    NumberAnimation {
                        duration: 150
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: key.modelData === "del" ? "⌫" : root.pretty(key.modelData)
                    color: key.modelData === "=" ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                    font.pixelSize: 22
                }

                MouseArea {
                    id: tap

                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.forceActiveFocus();
                        root.press(key.modelData);
                    }
                }
            }
        }
    }
}
