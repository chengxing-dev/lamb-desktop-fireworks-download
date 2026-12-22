from pathlib import Path
import os
os.chdir(Path(__file__).resolve().parent.parent)
from layers import scene, Image
path=Path('build/Generated')
path.mkdir(parents=True,exist_ok=True)
D=[{} for i in range(9)];idx=[];centers=[94,285,486,682,893,1100,1289,1447,1628]
for t in range(240):
 row=[]
 for i,img in enumerate(scene(t/20)):
  x=centers[i];part=img.crop((x-142,0,x+142,310)).resize((170,186),1)
  key=part.tobytes()
  if key not in D[i]:D[i][key]=len(D[i])
  row.append(D[i][key])
 idx.append(row)
for i,v in enumerate(D):
 atlas=Image.new('RGBA',(170*10,186*((len(v)+9)//10)))
 for k,j in v.items():atlas.paste(Image.frombytes('RGBA',(170,186),k),(170*(j%10),186*(j//10)))
 atlas.save(path/f'{i}.png',compress_level=2)
print(list(map(len,D)))
import json
(path/'frames.json').write_text(json.dumps(idx))
