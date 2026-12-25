# gen-ac.py OUTDIR: config copies for spec-ac.md (on top of built option A); the / block stays native unless frozen
import os,re,sys,json
R='/home/anatoly/projects/custom_barista'; H=os.path.expanduser('~'); O=sys.argv[1]
os.makedirs(O,exist_ok=True)
D='#777777'; dim=lambda s: f"<span color='{D}'>{s}</span>"
t=open(f'{R}/config.toml').read().replace('~/projects',H+'/projects')
h,*B=re.split(r'(?m)^(?=\[\[block\]\]$)',t); n=0
def blk(text,state='Idle',icon='',merge=True,extra=''):
    global n; n+=1; f=f'{O}/{n}.json'
    open(f,'w').write(json.dumps({'icon':icon,'state':state,'text':text},ensure_ascii=False))
    return f'[[block]]\nblock = "custom"\ncommand = "cat {f}"\njson = true\ninterval = 20\nhide_when_empty = true\nformat = "{{ $icon |}}$text.pango-str() "\n'+('merge_with_next = true\n' if merge else '')+extra+'\n'
BAR='$used.bar(v:true,max_value:1867000000000)'
def full(name,fmt,d2,main=None):
    out=[]
    for x in B:
        if 'block = "disk_space"' in x:
            y=re.sub(r'(?m)^format = .*$',lambda m:f'format = " $icon $available.eng(prefix:G,w:3){fmt} "',x)
            out.append(main or y)
        elif 'disk2.sh' in x: out+= [d2] if d2 else []
        elif 'disk-io.sh' in x: out.append(blk(f"{dim('R')} 0.0kB {dim('W')}  36kB",icon='disk_drive',merge=False,extra='[block.icons_overrides]\ndisk_drive = "\U000F04E2"\n'))
        else: out.append(x)
    open(f'{O}/{name}.toml','w').write(h+''.join(out))
# bar cell: dim fill on a dark track, so the empty part shows too
cell=lambda c,bg='#333333': f"<span color='{D}' background='{bg}'>{c}</span>"
main=cell(BAR)
full('ac-today','',None)
full('ac-pair','',blk(dim('1.7TB ')+cell('▅')+cell('▁')))      # rejected: both bars after the numbers
full('ac-plain',f"<span color='{D}'>{BAR}</span>",blk(dim('1.7TB▁'))) # rejected: no track, reads as 1.7TB_
full('ac-normal',main,blk(dim('1.7TB')+cell('▁')))             # chosen
full('ac-low',main,blk('data2 180GB'+cell('▇'),'Warning'))
full('ac-off',main,blk('data2 not mounted','Critical'))
full('ac-main-low',main,blk(dim('1.7TB')+cell('▁')),blk(' 95GB'+cell('▇'),'Warning','disk_drive'))
full('ac-d0',main,None)
