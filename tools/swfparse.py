import zlib, struct, sys, collections, json

TAGS = {0:'End',1:'ShowFrame',2:'DefineShape',4:'PlaceObject',5:'RemoveObject',6:'DefineBits',7:'DefineButton',8:'JPEGTables',9:'SetBackgroundColor',10:'DefineFont',11:'DefineText',12:'DoAction',13:'DefineFontInfo',14:'DefineSound',15:'StartSound',17:'DefineButtonSound',18:'SoundStreamHead',19:'SoundStreamBlock',20:'DefineBitsLossless',21:'DefineBitsJPEG2',22:'DefineShape2',23:'DefineButtonCxform',24:'Protect',26:'PlaceObject2',28:'RemoveObject2',32:'DefineShape3',33:'DefineText2',34:'DefineButton2',35:'DefineBitsJPEG3',36:'DefineBitsLossless2',37:'DefineEditText',39:'DefineSprite',43:'FrameLabel',45:'SoundStreamHead2',46:'DefineMorphShape',48:'DefineFont2',56:'ExportAssets',57:'ImportAssets',58:'EnableDebugger',59:'DoInitAction',60:'DefineVideoStream',61:'VideoFrame',62:'DefineFontInfo2',64:'EnableDebugger2',65:'ScriptLimits',66:'SetTabIndex',69:'FileAttributes',70:'PlaceObject3',71:'ImportAssets2',73:'DefineFontAlignZones',74:'CSMTextSettings',75:'DefineFont3',76:'SymbolClass',77:'Metadata',78:'DefineScalingGrid',82:'DoABC',83:'DefineShape4',84:'DefineMorphShape2',86:'DefineSceneAndFrameLabelData',87:'DefineBinaryData',88:'DefineFontName'}

data = open(sys.argv[1],'rb').read()
sig = data[:3]
ver = data[3]
flen = struct.unpack('<I', data[4:8])[0]
body = zlib.decompress(data[8:]) if sig==b'CWS' else data[8:]
open('/home/claude/game.raw','wb').write(body)
nbits = body[0]>>3
rect_bytes = (5+4*nbits+7)//8
pos = rect_bytes
fps = struct.unpack('<H', body[pos:pos+2])[0]/256; pos+=2
frames = struct.unpack('<H', body[pos:pos+2])[0]; pos+=2
# rect
bits = int.from_bytes(body[:rect_bytes],'big')
tot = rect_bytes*8
vals=[]
off=5
for i in range(4):
    v=(bits>>(tot-off-nbits))&((1<<nbits)-1)
    if v>>(nbits-1): v-=1<<nbits
    vals.append(v//20); off+=nbits
print(f"version={ver} uncompressed_len={flen} fps={fps} frames={frames} stage(xmin,xmax,ymin,ymax)={vals}")

tags=[]
counts=collections.Counter(); sizes=collections.Counter()
def walk(buf,pos,end,depth,out):
    while pos<end:
        h=struct.unpack('<H',buf[pos:pos+2])[0]; pos+=2
        code=h>>6; ln=h&63
        if ln==63:
            ln=struct.unpack('<I',buf[pos:pos+4])[0]; pos+=4
        out.append((code,pos,ln,depth))
        if code==0 and depth==0: break
        pos+=ln
    return out
tl = walk(body,pos,len(body),0,[])
for code,p,ln,d in tl:
    counts[code]+=1; sizes[code]+=ln
print("\nTag summary (top-level):")
for c,n in sorted(counts.items(), key=lambda x:-sizes[x[0]]):
    print(f"  {c:3d} {TAGS.get(c,'?'):28s} count={n:5d} bytes={sizes[c]}")
import pickle
pickle.dump(tl,open('/home/claude/tags.pkl','wb'))
