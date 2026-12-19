import Foundation
struct Pad {
    var axes: [Float] = Array(repeating: 0, count: 6)
    var first: UInt8 = 0
    var second: UInt8 = 0
}
enum OberonPacket {
    static func handshake(_ name: String) -> Data { Data([10] + Array(name.utf8)) }
    static func encode(_ pads: [Pad?]) -> Data {
        var bytes = [UInt8](repeating: 0, count: 100)
        for i in 0..<min(4,pads.count) {
            guard let p = pads[i] else { continue }
            let o = i * 25; bytes[o] = 255
            for j in 0..<6 {
                let v = p.axes[j].isFinite ? p.axes[j] : 0
                let x = min(1,max(j >= 4 ? 0 : -1,v)) * (j == 1 || j == 3 ? -32767 : 32767)
                let n = UInt16(bitPattern: Int16(x.rounded(.down)))
                bytes[o+1+j*2] = UInt8(truncatingIfNeeded:n)
                bytes[o+2+j*2] = UInt8(n >> 8)
            }
            bytes[o+13] = p.first; bytes[o+14] = p.second
        }
        bytes[0] = 255
        return Data(bytes)
    }
}
