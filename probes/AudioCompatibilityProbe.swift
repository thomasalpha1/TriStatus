// Standalone GUI read-only probe. No audio setter or production backend is linked.
import AppKit
import CoreAudio
import AudioToolbox
struct Finding: Codable {
 let property: String; let scope: String; let element: UInt32
 let exists: Bool; let settable: Bool; let settableStatus: Int32?
 let readStatus: Int32?; let value: Float?
}
@main struct Probe {
 static func main() {
  let app = NSApplication.shared
  app.setActivationPolicy(.accessory)
  DispatchQueue.global(qos: .utility).async {
   var a = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: 0)
   var device: UInt32 = 0, size: UInt32 = 4
   let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &size, &device)
   var findings = [Finding]()
   let selectors: [(String, UInt32)] = [("scalar",kAudioDevicePropertyVolumeScalar), ("virtualMain",kAudioHardwareServiceDeviceProperty_VirtualMainVolume), ("virtualBalance",kAudioHardwareServiceDeviceProperty_VirtualMainBalance), ("mute",kAudioDevicePropertyMute)]
   for (name, selector) in selectors {
    for (scopeName, scope) in [("output",kAudioDevicePropertyScopeOutput), ("global",kAudioObjectPropertyScopeGlobal)] {
     for element in UInt32(0)...2 {
      var address = AudioObjectPropertyAddress(mSelector: selector,mScope:scope,mElement:element)
      let exists = AudioObjectHasProperty(device,&address)
      var writable: DarwinBoolean = false
      let ws = exists ? AudioObjectIsPropertySettable(device,&address,&writable) : nil
      var bytes: UInt32 = 4, v: Float = 0, mute: UInt32 = 0
      let rawStatus: Int32? = exists ? (name == "mute" ? AudioObjectGetPropertyData(device,&address,0,nil,&bytes,&mute) : AudioObjectGetPropertyData(device,&address,0,nil,&bytes,&v)) : nil
      let rs = rawStatus == 0 && bytes != 4 ? kAudioHardwareBadPropertySizeError : rawStatus
      findings.append(Finding(property:name,scope:scopeName,element:element,exists:exists,settable:ws == 0 && writable.boolValue,settableStatus:ws,readStatus:rs,value:rs == 0 ? (name == "mute" ? Float(mute) : v) : nil))
     }
    }
   }
   let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted,.sortedKeys]
   struct Report: Codable { let defaultStatus:Int32; let device:UInt32; let findings:[Finding] }
   if let data = try? encoder.encode(Report(defaultStatus:status,device:device,findings:findings)) {
    try? data.write(to:Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("compatibility-properties.json"))
   }
   DispatchQueue.main.async { NSApplication.shared.terminate(nil) }
  }
  // The main run loop remains responsive if a driver blocks a background read.
  DispatchQueue.main.asyncAfter(deadline: .now() + 6) { NSApplication.shared.terminate(nil) }
  app.run()
 }
}
