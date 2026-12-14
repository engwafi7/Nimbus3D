import QtQuick
import QtQuick.Layouts
import QtQuick3D
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
 id: root
 Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
 preferredRepresentation: fullRepresentation
 Layout.minimumWidth: 100
 Layout.minimumHeight: 45
 Layout.preferredWidth: 250
 Layout.preferredHeight: 100
 property string temperature: "--°"
 property int weatherCode: -1
 property bool daylight: true
 property bool busy: false
 property string latitude: Plasmoid.configuration.latitude
 property string longitude: Plasmoid.configuration.longitude
 property bool cloudy: weatherCode >= 1
 property bool stormy: weatherCode >= 95
 property bool animated: Plasmoid.configuration.animated
 property bool fahrenheit: Plasmoid.configuration.fahrenheit
 property real rawTemperature: NaN
 onFahrenheitChanged: updateTemperature()
 function updateTemperature() { temperature = isFinite(rawTemperature) ? Math.round(fahrenheit ? rawTemperature * 1.8 + 32 : rawTemperature) + "°" : "--°" }
 property bool rainy: (weatherCode >= 51 && weatherCode <= 67) || (weatherCode >= 80 && weatherCode <= 82) || weatherCode >= 95
 property bool snowy: (weatherCode >= 71 && weatherCode <= 77) || weatherCode === 85 || weatherCode === 86
 property bool foggy: weatherCode === 45 || weatherCode === 48
 property string locationMode: Plasmoid.configuration.locationMode
 property string autoLatitude: ""
 property string autoLongitude: ""
 property int generation: 0
 property bool locating: false
 function validCoordinates(a,b) { return a.trim() !== "" && b.trim() !== "" && isFinite(Number(a)) && isFinite(Number(b)) && Math.abs(Number(a)) <= 90 && Math.abs(Number(b)) <= 180 }
 function resolveLocation() {
  if (locationMode !== "auto") { refresh(); return }
  if (locating) return
  locating = true
  var token = generation
  var xhr = new XMLHttpRequest()
  xhr.onreadystatechange = function() {
   if (xhr.readyState !== XMLHttpRequest.DONE || token !== root.generation) return
   root.locating = false
   try { if (xhr.status === 200) { var d=JSON.parse(xhr.responseText); if (d.success !== false && typeof d.latitude === "number" && typeof d.longitude === "number" && root.validCoordinates(String(d.latitude),String(d.longitude))) { root.autoLatitude=String(d.latitude); root.autoLongitude=String(d.longitude) } } } catch(e) { console.warn("Nimbus location: "+e) }
   root.refresh()
  }
  xhr.open("GET", "https://ipwho.is/"); xhr.send()
 }
 function locationChanged() { generation++; busy=false; locating=false; rawTemperature=NaN; temperature="--°"; weatherCode=-1; locationTimer.restart() }
 function refresh() {
  if (busy) return
  var a=locationMode === "auto" ? autoLatitude : latitude
  var b=locationMode === "auto" ? autoLongitude : longitude
  if (!validCoordinates(a,b)) return
  var lat=Number(a), lon=Number(b), token=generation
  busy=true
  var xhr=new XMLHttpRequest()
  xhr.onreadystatechange=function() {
   if (xhr.readyState !== XMLHttpRequest.DONE || token !== root.generation) return
   root.busy=false
   if (xhr.status !== 200) return
   try { var c=JSON.parse(xhr.responseText).current; if (!c || typeof c.temperature_2m !== "number" || typeof c.weather_code !== "number") return; root.rawTemperature=c.temperature_2m; root.updateTemperature(); root.weatherCode=c.weather_code; root.daylight=c.is_day===1 } catch(e) { console.warn("Nimbus weather: "+e) }
  }
  xhr.open("GET", "https://api.open-meteo.com/v1/forecast?latitude="+lat+"&longitude="+lon+"&current=temperature_2m,weather_code,is_day&timezone=auto"); xhr.send()
 }
 Component.onCompleted: locationTimer.restart()
 onLocationModeChanged: locationChanged()
 onLatitudeChanged: locationChanged()
 onLongitudeChanged: locationChanged()
 Timer { id: locationTimer; interval: 500; onTriggered: root.resolveLocation() }
 Timer { interval: 600000; repeat: true; running: true; onTriggered: { if (root.locationMode === "auto" && !root.validCoordinates(root.autoLatitude,root.autoLongitude)) root.resolveLocation(); else root.refresh() } }
 Timer { interval: 3600000; repeat: true; running: root.locationMode === "auto"; onTriggered: root.resolveLocation() }
 fullRepresentation: Item {
  RowLayout {
   anchors.fill: parent
   spacing: 0
   Item {
    id: visual
    Layout.fillHeight: true
    Layout.preferredWidth: parent.width * 0.55
    Image {
     anchors.centerIn: parent
     width: Math.min(parent.width, parent.height) * 0.93
     height: width
     source: "../images/halo.png"
     visible: root.daylight && root.weatherCode >= 0 && root.weatherCode <= 2
     opacity: 0.65
     transform: Translate { x: root.cloudy ? -visual.width * 0.09 : 0; y: root.cloudy ? -visual.height * 0.15 : 0 }
    }
    View3D {
     id: scene
     anchors.fill: parent
     environment: SceneEnvironment { backgroundMode: SceneEnvironment.Transparent; antialiasingMode: SceneEnvironment.MSAA; antialiasingQuality: SceneEnvironment.Medium }
     OrthographicCamera { position: Qt.vector3d(0,0,500); horizontalMagnification: Math.max(0.08, Math.min(scene.width/245,scene.height/205)); verticalMagnification: horizontalMagnification }
     DirectionalLight { eulerRotation: Qt.vector3d(-35,-40,0); brightness: 0.95; color: root.daylight ? "#fff0d9" : "#e8edff"; ambientColor: "#33343b"; castsShadow: true }
     DirectionalLight { eulerRotation: Qt.vector3d(30,125,0); brightness: 0.32; color: "#ced8eb" }
     PrincipledMaterial { id: sunMat; baseColor: "#ffbd32"; roughness: 0.65; emissiveFactor: Qt.vector3d(0.42,0.19,0.025) }
     PrincipledMaterial { id: moonMat; baseColor: "#d8dce5"; roughness: 0.95; baseColorMap: Texture { source: "../images/moon.png" } }
     PrincipledMaterial { id: cloudMat; baseColor: root.rainy ? "#9295a1" : "#e4e4e5"; roughness: 1.0; specularAmount: 0.12 }
     PrincipledMaterial { id: dropMat; baseColor: root.snowy ? "#ffffff" : "#9cb8d1"; roughness: 0.4 }
     PrincipledMaterial { id: starMat; baseColor: "#fff2cf"; emissiveFactor: Qt.vector3d(0.55,0.48,0.3) }
     Node {
      visible: root.weatherCode >= 0 && root.weatherCode <= 2
      position: Qt.vector3d(root.cloudy ? -38 : 0,root.cloudy ? 35 : 0,-32)
      Model { source: "#Sphere"; scale: Qt.vector3d(1.05,1.05,1.05); materials: [root.daylight ? sunMat : moonMat] }
      NumberAnimation on eulerRotation.y { from: 0; to: 360; duration: 90000; loops: Animation.Infinite; running: root.animated && root.visible && !root.daylight && root.weatherCode >= 0 && root.weatherCode <= 2 }
     }
     Node {
      id: cloud
      visible: root.cloudy
      y: root.rainy || root.snowy || root.foggy ? 26 : -15
      Loader3D { id: smooth; source: "SmoothCloud.qml"; onLoaded: item.rainy = Qt.binding(function() { return root.rainy }) }
      Node {
       visible: !(smooth.item && smooth.item.ready)
      // Layered, irregular lobes with a rounded underside; no flat base disc.
      Model { source: "#Sphere"; position: Qt.vector3d(-58,-5,4); scale: Qt.vector3d(0.72,0.65,0.72); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(-34,13,-7); scale: Qt.vector3d(0.86,0.88,0.78); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(0,30,-8); scale: Qt.vector3d(1.04,1.04,0.95); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(38,17,-5); scale: Qt.vector3d(0.88,0.86,0.84); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(64,-5,0); scale: Qt.vector3d(0.64,0.65,0.64); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(-40,-22,15); scale: Qt.vector3d(0.79,0.51,0.67); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(0,-23,18); scale: Qt.vector3d(0.92,0.57,0.79); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(41,-22,12); scale: Qt.vector3d(0.78,0.54,0.7); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(-46,0,31); scale: Qt.vector3d(0.57,0.58,0.52); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(-16,9,37); scale: Qt.vector3d(0.67,0.68,0.6); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(17,5,40); scale: Qt.vector3d(0.66,0.69,0.63); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(48,-5,30); scale: Qt.vector3d(0.56,0.56,0.56); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(-23,-24,39); scale: Qt.vector3d(0.61,0.45,0.54); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(19,-24,40); scale: Qt.vector3d(0.66,0.45,0.55); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(-8,48,-4); scale: Qt.vector3d(0.49,0.49,0.48); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(22,36,10); scale: Qt.vector3d(0.57,0.57,0.57); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(-32,30,9); scale: Qt.vector3d(0.48,0.51,0.48); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(54,16,8); scale: Qt.vector3d(0.46,0.51,0.47); materials: [cloudMat] }
      Model { source: "#Sphere"; position: Qt.vector3d(-68,-13,9); scale: Qt.vector3d(0.42,0.43,0.43); materials: [cloudMat] }
      }
      SequentialAnimation on x { loops: Animation.Infinite; running: root.animated && root.visible && cloud.visible; NumberAnimation { to: 5; duration: 4200; easing.type: Easing.InOutSine } NumberAnimation { to: -5; duration: 4200; easing.type: Easing.InOutSine } }
     }
     Repeater3D {
      model: root.rainy || root.snowy ? 9 : 0
      delegate: Model {
       source: "#Sphere"; x: -67 + index * 16; z: 22; y: -45 - (index % 3)*15
       scale: root.snowy ? Qt.vector3d(0.07,0.07,0.07) : Qt.vector3d(0.045,0.18,0.045)
       eulerRotation.z: root.snowy ? 0 : -12
       materials: [dropMat]
       SequentialAnimation on y { loops: Animation.Infinite; running: root.animated && root.visible; PauseAnimation { duration: index * 67 } NumberAnimation { from: -24; to: -87; duration: root.snowy ? 1900 : 720 } }
      }
     }
     Repeater3D { model: root.foggy ? 3 : 0; delegate: Model { source: "#Sphere"; x: (index%2)*12-6; y: -43-index*15; scale: Qt.vector3d(1.45,0.045,0.12); materials: [cloudMat] } }
     Repeater3D { model: !root.daylight && root.weatherCode >= 0 && root.weatherCode <= 2 ? 4 : 0; delegate: Model { source: "#Sphere"; x: [-83,65,85,47][index]; y: [65,69,30,-62][index]; z: -5; scale: Qt.vector3d(0.045,0.045,0.045); materials: [starMat] } }
    }
    Canvas {
     id: lightning
     anchors.fill: parent
     visible: root.stormy
     opacity: 0.9
     onWidthChanged: requestPaint()
     onHeightChanged: requestPaint()
     onPaint: { var c=getContext("2d"); c.clearRect(0,0,width,height); var m=Math.min(width,height); c.fillStyle="#ffd66b"; c.beginPath(); c.moveTo(width/2+m*0.02,height/2); c.lineTo(width/2-m*0.10,height/2+m*0.23); c.lineTo(width/2+m*0.015,height/2+m*0.21); c.lineTo(width/2-m*0.04,height/2+m*0.39); c.lineTo(width/2+m*0.17,height/2+m*0.13); c.lineTo(width/2+m*0.05,height/2+m*0.15); c.closePath(); c.fill() }
     SequentialAnimation on opacity { running: root.animated && root.visible && root.stormy; loops: Animation.Infinite; NumberAnimation { to: 0.12; duration: 180 } PauseAnimation { duration: 2400 } NumberAnimation { to: 1; duration: 80 } PauseAnimation { duration: 150 } }
    }
   }
   Text {
    Layout.fillWidth: true
    Layout.fillHeight: true
    text: root.temperature
    color: "white"
    font.pixelSize: Math.max(12, Math.min(height * 0.64, width * 0.43))
    font.weight: Font.Light
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
    style: Text.Normal
   }
  }
 }
}
