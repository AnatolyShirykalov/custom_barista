# gen.py OUTDIR: temporary config copies per option/state (frozen fake disk values; nothing real is changed)
import os,re,sys,json
R='/home/anatoly/projects/custom_barista'; H=os.path.expanduser('~'); O=sys.argv[1]
os.makedirs(O,exist_ok=True)
D,Y,X='#777777','#dddd66','#dd6666'
rd=lambda f: open(f'{R}/{f}').read().replace('~/projects',H+'/projects')
def parts(t): h,*b=re.split(r'(?m)^(?=\[\[block\]\]$)',t); return h,b
def blk(text,state='Idle',icon='',merge=True,extra=''):
    j=json.dumps({'icon':icon,'state':state,'text':text},ensure_ascii=False)
    open(f'{O}/{blk.n}.json','w').write(j)
    s=f'[[block]]\nblock = "custom"\ncommand = "cat {O}/{blk.n}.json"\njson = true\ninterval = 20\nhide_when_empty = true\nformat = "{{ $icon |}}$text.pango-str() "\n'+('merge_with_next = true\n' if merge else '')+extra+'\n'
    blk.n+=1; return s
blk.n=0
dim=lambda s: f"<span color='{D}'>{s}</span>"
def io(r,w):
    b=blk(f"{dim('R')} {r} {dim('W')} {w}",icon='disk_drive',merge=False,extra='[block.icons_overrides]\ndisk_drive = "\U000F04E2"\n')
    return b
def full(name,d2,iov=('0.0kB',' 36kB'),swap=None):
    h,b=parts(rd('config.toml')); out=[]
    for x in b:
        if 'block = "disk_space"' in x: out+= [x]+([d2] if d2 else [])
        elif 'block = "disk_iostats"' in x: out.append(io(*iov))
        else: out.append(x)
    t=h+''.join(out)
    open(f'{O}/{name}.toml','w').write(t)
def comp(name,d2):
    h,b=parts(rd('compact.toml')); out=[]
    for x in b:
        out.append(x)
        if d2 and 'block = "memory"' in x: out.append(d2)
    open(f'{O}/{name}.toml','w').write(h+''.join(out))
P='\U000F104B'
full('today',None)
full('a-normal',blk(dim('1.7TB'))); full('a-low',blk('data2 180GB','Warning'))
full('a-off',blk('data2 not mounted','Critical')); full('a-ro',blk('data2 read-only','Critical'))
full('b-normal',blk(dim(P))); full('b-low',blk(P+' data2 180GB','Warning'))
full('c-normal',blk(dim('▆▂'))); full('c-low',blk('<span color="#777777">▆</span>█ data2 180GB','Warning'))
full('io-main',blk(dim('1.7TB')),('512MB','0.0kB')); full('io-both',blk(dim('1.7TB')),('512MB','498MB'))
comp('s-today',None)
comp('s-low',blk('data2 180GB','Warning','disk_drive',False)); comp('s-off',blk('data2 not mounted','Critical','disk_drive',False))
