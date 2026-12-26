"""Generate a local resource pack from the one supported user-supplied APK and JADX 1.5.2 output."""
import hashlib,json,pathlib,re,sys,zipfile
apk,src=map(pathlib.Path,sys.argv[1:])
if hashlib.sha256(apk.read_bytes()).hexdigest()!='329dc325e6e68897e02207c0da1299c9d4eda59b09481092ec92e9ee527cb862': sys.exit("Unsupported APK")
z=zipfile.ZipFile(apk)
pack={n:json.loads(z.read('assets/'+n+'.json')) for n in ('sprachen','sle-ref','live-standard','figuren')}
heroes=(src/'d3/AbstractC0969d.java').read_text()
roles=['Thrower','Tank','Assassin','AntiTank','Support','Sniper','Control']
pack['heroes']=[dict(id=k,name=n,role=roles[int(i or 1)-1],number=int(num)) for k,n,i,num in re.findall(r'new C0970e\("([^"]+)", "([^"]+)", fVar(\d?), (\d+)\)',heroes)]
pack['aliases']=dict(re.findall(r'new C1424f\("([^"]+)", "([^"]+)"\)',heroes.split('f7589a =')[1].split(';')[0]))
pack['maps']=[dict(id=k,name=n,mode=m) for k,n,m in re.findall(r'new i\(1000, "([^"]+)", "([^"]+)", "([^"]+)"\)',(src/'d3/q.java').read_text())]
print(len(pack['heroes']),len(pack['maps']))
assert len(pack['heroes'])==111 and len(pack['maps'])==32
dex=z.read('classes.dex')
import struct
count,base=struct.unpack_from('<II',dex,56)
strings=set()
for i in range(count):
 pos=struct.unpack_from('<I',dex,base+4*i)[0]
 while dex[pos]&128:pos+=1
 strings.add(dex[pos+1:dex.index(b'\0',pos+1)].decode('utf8','replace'))
ar=pack['sprachen']['ar']
print('Arabic',len(ar),'exact DEX string',sum(s in strings for s in ar),'empty',sum(not s for s in ar.values()))
print('Placeholder differences',[k for k,v in ar.items() if any(k.count(c)!=v.count(c) for c in '#$')])
assert all(list(v)==list(ar) or set(v)==set(ar) for v in pack['sprachen'].values())
out=pathlib.Path('Private')
out.mkdir(exist_ok=True)
(out/'Slengine.json').write_text(json.dumps(pack,ensure_ascii=False,separators=(',',':')))
(out/'Arabic.tsv').write_text('Source\tArabic\tExact DEX literal\tPlaceholders match\n'+''.join(f'{s}\t{t}\t{s in strings}\t{all(s.count(c)==t.count(c) for c in "#$")}\n' for s,t in ar.items()))
