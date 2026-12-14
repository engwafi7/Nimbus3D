import QtQuick
import QtQuick.Controls as C
import QtQuick.Layouts
import org.kde.kcmutils as KCM
KCM.SimpleKCM {
 ColumnLayout {
  anchors.fill: parent
  spacing: 16
  C.Label { text: "Nimbus 3D — Living Weather"; font.bold: true; font.pointSize: 16; Layout.fillWidth: true; wrapMode: Text.WordWrap }
  C.Label { text: "Created by engx. If you enjoy Nimbus 3D, you can support its continued development. Thank you!"; Layout.fillWidth: true; wrapMode: Text.WordWrap }
  C.Button { text: "Support on Ko-fi"; Layout.fillWidth: true; onClicked: Qt.openUrlExternally("https://ko-fi.com/engwafi") }
  C.Button { text: "Support on PayPal"; Layout.fillWidth: true; onClicked: Qt.openUrlExternally("https://paypal.me/AbdulmohsenAlwafi") }
  C.Label { text: "Weather data: Open-Meteo"; Layout.fillWidth: true; wrapMode: Text.WordWrap }
  Item { Layout.fillHeight: true }
 }
}
