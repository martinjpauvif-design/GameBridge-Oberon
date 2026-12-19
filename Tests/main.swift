import Foundation
let empty=OberonPacket.encode([])
assert(empty.count==100 && empty[0]==255 && empty[25]==0)
let p=Pad(axes:[1,1,-1,-1,0,1],first:0x81,second:0x42)
let d=OberonPacket.encode([p,nil,p,p])
assert(d[1]==255 && d[2]==127 && d[3]==1 && d[4]==128)
assert(d[13]==0x81 && d[14]==0x42 && d[25]==0 && d[50]==255 && d[75]==255)
assert(OberonPacket.handshake("X")==Data([10,88]))
print("Pruebas de paquetes superadas")
