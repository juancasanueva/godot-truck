"""fetch.py kind id res [fmt] -> downloads into $OUT/id/
fmt: map names for tex (Diffuse,arm), exr (default) or hdr for hdri; nothing else takes one"""
import json, sys, os, urllib.request
OUT=os.environ['OUT']
def get(u):
    return urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'asset-fetch/1.0'}),timeout=120).read()
kind,aid,res=sys.argv[1:4]
f=json.loads(get(f'https://api.polyhaven.com/files/{aid}'))
d=os.path.join(OUT,aid); os.makedirs(d,exist_ok=True)
def save(u,rel):
    p=os.path.normpath(os.path.join(d,rel)); assert p.startswith(d)
    os.makedirs(os.path.dirname(p),exist_ok=True)
    if not os.path.exists(p):
        data=get(u) # before the file exists, so a failed download leaves nothing behind
        with open(p+'.part','wb') as part: part.write(data)
        os.replace(p+'.part',p)
    return os.path.getsize(p)
if kind=='tex':
    want=sys.argv[4].split(',') if len(sys.argv)>4 else ['Diffuse','nor_gl','arm','Displacement']
    for w in want:
        if w not in f: print(aid,'no',w,list(f)); continue
        e=f[w][res]; e=e.get('jpg') or e.get('png'); print(aid,w,save(e['url'],os.path.basename(e['url'])))
elif kind=='model':
    e=f['gltf'][res]['gltf']; print(aid,save(e['url'],os.path.basename(e['url'])))
    print(sum(save(i['url'],r) for r,i in e['include'].items()))
elif kind=='hdri':
    if res=='tone': u=f['tonemapped']['url']
    else:
        fmt=sys.argv[4] if len(sys.argv)>4 else 'exr'
        if fmt not in ('exr','hdr'): sys.exit(f'unknown format {fmt}: use exr or hdr')
        u=f['hdri'][res][fmt]['url']
    print(aid,save(u,os.path.basename(u)))
