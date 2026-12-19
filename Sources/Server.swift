import Foundation
import Network
final class OberonServer {
    private let queue = DispatchQueue(label: "gamebridge.network")
    private var listener: NWListener?
    private var peers: [UUID:NWConnection] = [:]
    private var packet = OberonPacket.encode([])
    var status: ((String,Int)->Void)?
    func update(_ data: Data) { queue.async { self.packet = data } }
    func start() { queue.async {
        guard self.listener == nil else { return }
        do {
            let options = NWProtocolWebSocket.Options(); options.autoReplyPing = true
            let params = NWParameters.tcp; params.defaultProtocolStack.applicationProtocols.insert(options, at: 0)
            let listener = try NWListener(using: params, on: NWEndpoint.Port(rawValue:26401)!)
            self.listener = listener
            listener.stateUpdateHandler = { [weak self] state in
                guard let self = self, self.listener === listener else { return }
                switch state { case .ready: self.report("Disponible"); case .failed(let error): self.report("Error: \(error)"); self.stop(); default: break }
            }
            listener.newConnectionHandler = { [weak self] c in self?.accept(c) }
            listener.start(queue:self.queue)
        } catch { self.report("Error: \(error)") }
    } }
    private func report(_ message:String) { status?(message,peers.count) }
    private func accept(_ c:NWConnection) {
        guard listener != nil, peers.count < 4 else { c.cancel(); return }
        let id = UUID(); peers[id] = c
        c.stateUpdateHandler = { [weak self, weak c] state in
            guard let self = self, let c = c, self.peers[id] != nil else { return }
            switch state {
            case .ready: self.report("Conectado"); self.send(OberonPacket.handshake("GameBridge iPhone"),c); self.receive(c,id)
            case .failed(_), .cancelled: self.remove(id)
            default: break
            }
        }
        c.start(queue:queue)
    }
    private func send(_ data:Data,_ c:NWConnection) {
        let meta = NWProtocolWebSocket.Metadata(opcode:.binary)
        let context = NWConnection.ContentContext(identifier:"oberon",metadata:[meta])
        c.send(content:data,contentContext:context,isComplete:true,completion:.contentProcessed { error in if error != nil { c.cancel() } })
    }
    private func receive(_ c:NWConnection,_ id:UUID) {
        c.receiveMessage { [weak self, weak c] data,context,_,error in
            guard let self = self, let c = c, self.peers[id] != nil else { return }
            if error != nil { self.remove(id); return }
            if let meta = context?.protocolMetadata(definition:NWProtocolWebSocket.definition) as? NWProtocolWebSocket.Metadata {
                if meta.opcode == .close { self.remove(id); return }
                if meta.opcode == .binary, data?.first == 0xFA { self.send(self.packet,c) }
            }
            self.receive(c,id)
        }
    }
    private func remove(_ id:UUID) { peers.removeValue(forKey:id)?.cancel(); report(peers.isEmpty ? "Disponible" : "Conectado") }
    func stop() { queue.async { self.listener?.cancel(); self.listener = nil; let old = self.peers; self.peers.removeAll(); old.values.forEach{$0.cancel()}; self.report("Detenido") } }
}
