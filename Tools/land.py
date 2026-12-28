# Natural Earth, public domain, 1:110m. Scan lines on an equal spacing sphere.
from math import *
import struct, json, pathlib
root=pathlib.Path(__file__).resolve().parents[1]
parts=[f['geometry']['coordinates'] for f in json.loads((root/'Tools/land.geojson').read_text())['features']]
edges=[(a,b) for p in parts for ring in p for a,b in zip(ring,ring[1:]) if a[1]!=b[1]]
pts=[]
for row in range(198):
    lat=90.-(row+0.5)*180/198
    xs=sorted(a[0]+(b[0]-a[0])*(lat-a[1])/(b[1]-a[1]) for a,b in edges if min(a[1],b[1])<=lat<max(a[1],b[1]))
    n=round(396*cos(radians(lat)))
    for left,right in zip(xs[::2],xs[1::2]):
        for i in range(ceil((left+180)*n/360-.5),ceil((right+180)*n/360-.5)):
            pts.append((radians((i+.5)*360/n-180),radians(lat)))
print(len(pts))
(root/'Resources/Earth.bin').write_bytes(b''.join(struct.pack('<ff',*p) for p in pts))

