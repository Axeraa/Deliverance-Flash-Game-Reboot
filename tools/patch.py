import struct, zlib, pickle, sys
raw=open('game.raw','rb').read()
hdr=open('/mnt/user-data/uploads/fcda4d6a.swf','rb').read()[:8]
assert hdr[:3]==b'CWS'
payload=open('cheat_full.bin','rb').read()
def walk(b,pos):
    out=[]
    while pos<len(b):
        h=struct.unpack('<H',b[pos:pos+2])[0]; code=h>>6; ln=h&63; hp=2
        if ln==63: ln=struct.unpack('<I',b[pos+2:pos+6])[0]; hp=6
        out.append((code,pos,hp,ln)); pos+=hp+ln
        if code==0: break
    return out,pos
# skip header: RECT, fps(2), frames(2)
nb=raw[0]>>3; rl=(5+4*nb+7)//8
fpspos=rl; start=rl+4
tags,end=walk(raw,start); assert end==len(raw)
first=[t for t in tags if t[0]==1][0]
tag=struct.pack('<HI',(12<<6)|63,len(payload)+1)+payload+b'\0'
def build(fps=None):
    r=raw[:first[1]]+tag+raw[first[1]:]
    if fps: r=r[:fpspos]+bytes([0,fps])+r[fpspos+2:]
    h=hdr[:4]+struct.pack('<I',len(r)+8)
    return h+zlib.compress(r,9)
open('/mnt/user-data/outputs/Deliverance_cheat.swf','wb').write(build())
open('/mnt/user-data/outputs/Deliverance_cheat_fast.swf','wb').write(build(30))
print('fps orig',raw[fpspos:fpspos+2].hex(), 'tags',len(tags))
