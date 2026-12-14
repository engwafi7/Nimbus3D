import QtQuick3D
import QtQuick3D.AssetUtils
Node {
 property bool rainy: false
 readonly property bool ready: cloudAsset.status === RuntimeLoader.Success
 RuntimeLoader { id: cloudAsset; source: parent.rainy ? "../images/cloud-rain.glb" : "../images/cloud-white.glb" }
}
