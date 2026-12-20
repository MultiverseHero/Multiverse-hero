import struct,base64,hashlib,pathlib
src=open("old.pck","rb").read()
base,idx=struct.unpack_from("<QQ",src,24)
def build(probe):
 out=bytearray(src[:base])
 directory=bytearray(src[idx:])
 p=4
 for _ in range(struct.unpack_from("<I",directory)[0]):
  n=struct.unpack_from("<I",directory,p)[0]
  p+=4
  name=directory[p:p+n].strip(b'\0').decode()
  p+=n
  start,size=struct.unpack_from("<QQ",directory,p)
  data=src[base+start:base+start+size]
  if name in ("sanctuary.gd","spectral_fan.gd","placeholder_controller.gd"):
   if probe!=2: data=pathlib.Path("foundation/v113",name).read_bytes()
   if probe and name=="sanctuary.gd":
    data=data.replace(b' print("SANCTUARY_READY")',b' print("SANCTUARY_READY")\n gear_probe.call_deferred()')+b'\n'+pathlib.Path('oldtest.txt' if probe==2 else 'probe.txt').read_bytes()
  struct.pack_into("<QQ",directory,p,len(out)-base,len(data))
  directory[p+16:p+32]=hashlib.md5(data).digest()
  out.extend(data)
  out.extend(bytes(-len(out)%32))
  p+=36
 assert p==len(directory)
 struct.pack_into("<Q",out,32,len(out))
 out.extend(directory)
 return out
open("baseline.pck","wb").write(build(2))
prod=build(False)
open("release.pck","wb").write(prod)
open("probe.pck","wb").write(build(True))
encoded=base64.b64encode(prod).decode()
print("SIZE",len(prod))
for i in range(0,len(encoded),800): print("PACK="+encoded[i:i+800])