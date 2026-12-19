import SwiftUI
import GameController
import UIKit
import Darwin
func localIP() -> String {
    var list: UnsafeMutablePointer<ifaddrs>?; guard getifaddrs(&list)==0 else{return "No disponible"}; defer{freeifaddrs(list)}
    var p=list; while let q=p { defer{p=q.pointee.ifa_next}; guard let a=q.pointee.ifa_addr, a.pointee.sa_family==UInt8(AF_INET), String(cString:q.pointee.ifa_name)=="en0" else{continue}; var host=[CChar](repeating:0,count:Int(NI_MAXHOST)); if getnameinfo(a,socklen_t(a.pointee.sa_len),&host,socklen_t(host.count),nil,0,NI_NUMERICHOST)==0{return String(cString:host)} };return "Sin Wi-Fi"
}
final class Bridge: ObservableObject {
    @Published var status = "Detenido"
    @Published var clients = 0
    @Published var running = false
    @Published var names = Array(repeating:"Sin mando",count:4)
    @Published var diagnostics = Array(repeating:"",count:4)
    @Published var deadZone: Float = 0.08
    @Published var swapAB = false
    private let server = OberonServer()
    private var slots = [GCController?](repeating:nil,count:4)
    private var timer: Timer?
    init() {
        server.status = { [weak self] s,n in DispatchQueue.main.async { self?.status=s; self?.clients=n; if s == "Detenido" || s.hasPrefix("Error") { self?.running=false; UIApplication.shared.isIdleTimerDisabled=false } } }
        timer = Timer.scheduledTimer(withTimeInterval:1.0/60,repeats:true){[weak self] _ in self?.poll()}
    }
    func start() { running=true; UIApplication.shared.isIdleTimerDisabled=true; server.start() }
    func stop() { running=false; UIApplication.shared.isIdleTimerDisabled=false; server.stop() }
    func poll() {
        let connected=GCController.controllers().filter{$0.extendedGamepad != nil}
        for i in slots.indices { if let c=slots[i], !connected.contains(where:{$0 === c}) { slots[i]=nil } }
        for c in connected where !slots.contains(where:{$0 === c}) { if let i=slots.firstIndex(where:{$0 == nil}) { slots[i]=c } }
        var pads=[Pad?](); var newNames=[String](); var newDiagnostics=[String]()
        func mask(_ b:[Bool])->UInt8 { b.enumerated().reduce(0){$0 | ($1.element ? UInt8(1 << (7-$1.offset)) : 0)} }
        func axis(_ v:Float)->Float { abs(v)<deadZone ? 0 : v }
        for c in slots {
            guard let c=c, let g=c.extendedGamepad else { pads.append(nil); newNames.append("Sin mando"); newDiagnostics.append(""); continue }
            let a=swapAB ? g.buttonB.isPressed : g.buttonA.isPressed
            let b=swapAB ? g.buttonA.isPressed : g.buttonB.isPressed
            let p=Pad(axes:[axis(g.leftThumbstick.xAxis.value),axis(g.leftThumbstick.yAxis.value),axis(g.rightThumbstick.xAxis.value),axis(g.rightThumbstick.yAxis.value),g.leftTrigger.value,g.rightTrigger.value],first:mask([a,b,g.buttonX.isPressed,g.buttonY.isPressed,g.leftShoulder.isPressed,g.rightShoulder.isPressed,g.buttonMenu.isPressed,g.buttonOptions?.isPressed ?? false]),second:mask([false,g.leftThumbstickButton?.isPressed ?? false,g.rightThumbstickButton?.isPressed ?? false,g.dpad.up.isPressed,g.dpad.down.isPressed,g.dpad.left.isPressed,g.dpad.right.isPressed,false]))
            pads.append(p); newNames.append(c.vendorName ?? "Mando Bluetooth"); newDiagnostics.append(String(format:"Botones %02X %02X · L %.2f / %.2f",p.first,p.second,p.axes[0],p.axes[1]))
        }
        if names != newNames { names=newNames }; if diagnostics != newDiagnostics { diagnostics=newDiagnostics }
        if running { server.update(OberonPacket.encode(pads)) }
    }
}
@main struct GameBridgeApp: App {
    @StateObject private var bridge=Bridge()
    @Environment(\.scenePhase) private var phase
    var body: some Scene { WindowGroup { NavigationStack { List {
        Section("OberonRemote") { LabeledContent("IP del iPhone",value:localIP()); LabeledContent("Puerto",value:"26401"); LabeledContent("Estado",value:bridge.status); LabeledContent("Conexiones",value:String(bridge.clients)); Button(bridge.running ? "Detener servidor" : "Iniciar servidor") { if bridge.running { bridge.stop() } else { bridge.start() } } }
        Section("Mandos · \(bridge.names.filter{$0 != "Sin mando"}.count)/4") { ForEach(0..<4,id:\.self){i in VStack(alignment:.leading){Label("J\(i+1) · \(bridge.names[i])",systemImage:"gamecontroller"); Text(bridge.diagnostics[i]).font(.caption.monospaced())}} }
        Section("Ajustes") { Toggle("Intercambiar A y B",isOn:$bridge.swapAB); Text("Zona muerta: \(Int(bridge.deadZone*100)) %"); Slider(value:$bridge.deadZone,in:0...0.3) }
        Section("Conexión") { Text("Empareja los mandos por Bluetooth, inicia el servidor y añade la IP del iPhone en OberonRemote de Xbox. Mantén esta aplicación abierta. El receptor original admite cuatro mandos remotos."); Text("Protocolo sin cifrado ni autenticación: utiliza una red privada de confianza.").font(.caption) }
    }.navigationTitle("GameBridge") }.preferredColorScheme(.dark).onChange(of:phase){p in if p == .background { bridge.stop() }} } }
}
