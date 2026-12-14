import QtQuick
import QtQuick.Controls as C
import QtQuick.Layouts
import org.kde.kcmutils as KCM
KCM.SimpleKCM {
 id: page
 property string cfg_locationMode: "auto"
 property alias cfg_cityName: city.text
 property alias cfg_latitude: lat.text
 property alias cfg_longitude: lon.text
 property alias cfg_animated: anim.checked
 property alias cfg_fahrenheit: fahr.checked
 property int searchSerial: 0
 property string status: ""
 ListModel { id: results }
 ColumnLayout {
 width: page.width
 spacing: 10
 C.Label { text: "Location method"; font.bold: true }
 C.ComboBox { id: method; Layout.fillWidth: true; model: ["Automatic Location", "Search City", "Manual Location"]; currentIndex: page.cfg_locationMode === "city" ? 1 : page.cfg_locationMode === "manual" ? 2 : 0; onActivated: page.cfg_locationMode = ["auto", "city", "manual"][currentIndex] }
 C.Label { visible: page.cfg_locationMode === "auto"; text: "Approximate location using your public IP (ipwho.is). VPNs may affect accuracy. Coordinates are sent to Open-Meteo for weather."; wrapMode: Text.WordWrap; Layout.fillWidth: true }
 RowLayout {
  visible: page.cfg_locationMode === "city"
  C.TextField { id: city; Layout.fillWidth: true; placeholderText: "City name"; onTextEdited: { page.searchSerial++; results.clear(); page.status = "" }
  onAccepted: page.search() }
  C.Button { text: "Search"; onClicked: page.search() }
 }
 C.ComboBox { id: matches; visible: page.cfg_locationMode === "city" && results.count > 0; Layout.fillWidth: true; model: results; textRole: "label"; onActivated: { var r = results.get(currentIndex); city.text = r.label; lat.text = r.lat; lon.text = r.lon; page.status = "Selected. Click Apply." } }
 C.Label { visible: page.cfg_locationMode === "city"; text: page.status; wrapMode: Text.WordWrap; Layout.fillWidth: true }
 C.Label { visible: page.cfg_locationMode !== "auto"; text: "Latitude" }
 C.TextField { id: lat; visible: page.cfg_locationMode !== "auto"; readOnly: page.cfg_locationMode === "city"; Layout.fillWidth: true; validator: DoubleValidator { bottom: -90; top: 90; locale: "C"; notation: DoubleValidator.StandardNotation } }
 C.Label { visible: page.cfg_locationMode !== "auto"; text: "Longitude" }
 C.TextField { id: lon; visible: page.cfg_locationMode !== "auto"; readOnly: page.cfg_locationMode === "city"; Layout.fillWidth: true; validator: DoubleValidator { bottom: -180; top: 180; locale: "C"; notation: DoubleValidator.StandardNotation } }
 C.Label { text: "Display"; font.bold: true; Layout.topMargin: 12 }
 C.CheckBox { id: anim; text: "Enable animations"; checked: true }
 C.CheckBox { id: fahr; text: "Use Fahrenheit" }
 }
 function search() {
  var q = city.text.trim(); if (q.length < 2) { status = "Enter a city name."; return }
  var serial = ++searchSerial; results.clear(); status = "Searching..."
  var xhr = new XMLHttpRequest(); xhr.onreadystatechange = function() {
   if (xhr.readyState !== XMLHttpRequest.DONE || serial !== page.searchSerial) return
   if (xhr.status !== 200) { page.status = "Search unavailable. Try again."; return }
   try { var items = JSON.parse(xhr.responseText).results || []; for (var i=0;i<items.length;i++) { var r=items[i]; results.append({label:[r.name,r.admin1,r.country].filter(function(x){return !!x}).join(", "),lat:String(r.latitude),lon:String(r.longitude)}) } matches.currentIndex = -1; page.status = items.length ? "Select a matching city." : "No cities found." } catch(e) { page.status = "Invalid search response." }
  }; xhr.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=10&language=en&format=json&name="+encodeURIComponent(q)); xhr.send()
 }
}
