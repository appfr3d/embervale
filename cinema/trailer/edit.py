from PIL import Image,ImageDraw,ImageFont,ImageFilter
import math,random,subprocess as sp,numpy as np,wave
random.seed(11)
gold='#ffda84'
ink='#100e1c'
crown=Image.open('art/crown.png').convert('RGBA').resize((136,104),0)
def title(im,txt,y,size,color=gold,font='art/display.ttf'):
 d=ImageDraw.Draw(im)
 f=ImageFont.truetype(font,size)
 for dy,c,b in [(4,ink,4),(0,color,2)]:
  d.text((640,y+dy),txt,font=f,fill=c,anchor='mm',stroke_width=b,stroke_fill=ink)
def rule(im,y,w):
 d=ImageDraw.Draw(im)
 for k in [-1,1]:d.line((640+k*16,y,640+k*w,y),gold,2)
 d.polygon([(640,y-7),(648,y),(640,y+7),(632,y)],gold)
def card(txt,y):
 im=Image.new('RGBA',(1280,720))
 for j in range(720):
  a=int(214*math.exp(-((j-y)/98)**2))
  ImageDraw.Draw(im).line((0,j,1280,j),(6,10,23,a))
 title(im,txt,y,58)
 rule(im,y+55,218)
 return im
cards=[(a,b,card(s,y)) for a,b,s,y in [
 (0,2,'Can you hold the Crown?',578),(2.1,5.93,'Gather your resources',194),(6,10.7,'Grow your village',595),(11,14.8,'Rally your army',592),(15,18.75,'Break their lines',586),(19,22.85,'Storm the Bastion',596),(23,25.9,'Bring the Crown home',574),(26,30.8,'Hold for five minutes',599)]]
# Layer original impact and tap sounds over the game score.
sr=48000
audio=np.zeros(40*sr)
def hit(t,f,l,v,sweep):
 t+=2
 x=np.arange(int(sr*l))/sr
 y=np.sin(2*np.pi*f*(x+sweep*.045*(1-np.exp(-x/.045))))*np.exp(-5*x/l)*np.minimum(1,x*500)
 audio[round(t*sr):round(t*sr)+len(x)]+=v*y
for t in [-2,0,2,6,11,13,15,17,19,23,26,31,33]:
 hit(t,54,1.4,.52,3)
 hit(t,89,.6,.22,1)
for t in [2.46,3]:hit(t,570,.14,.2,1)
for t in [3.8,4.5,5.2]:hit(t,162,.14,.23,2)
for t in [15.3,16.2,17.2,18.4,21.3,22.6,27,28.5,29.5]:
 hit(t,120,.35,.3,2)
 for f in [862,1280,2311]:hit(t,f,.45,.034,.04)
with wave.open('build/trailer/hits.wav','wb') as w:
 w.setparams((1,2,sr,0,'NONE','NONE'));w.writeframes((audio*28000).astype('<i2').tobytes())
mix='[1:a]volume=11dB,afade=t=out:st=32:d=1.3[m];[2:a]volume=10dB,adelay=33000:all=1,afade=t=out:st=38:d=2[v];[m][v][3:a]amix=inputs=3:normalize=0,alimiter=limit=0.93:latency=1[a]'
out=sp.Popen('ffmpeg -loglevel error -y -f rawvideo -pix_fmt rgb24 -s 1280x720 -r 24 -i - -i audio/battle.ogg -i audio/victory.ogg -i build/trailer/hits.wav -filter_complex'.split()+[mix]+ '-map 0:v -map [a] -t 40 -c:v libx264 -preset veryfast -crf 16 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart build/trailer/Embervale.mp4'.split(),stdin=sp.PIPE)
def read(name,start,count):
 p=sp.Popen(f'ffmpeg -loglevel error -ss {start} -i build/trailer/{name}.avi -frames:v {count} -pix_fmt rgb24 -f rawvideo -'.split(),stdout=sp.PIPE)
 for _ in range(count):yield Image.frombytes('RGB',(1280,720),p.stdout.read(2764800))
 assert p.wait()==0
def frames():
 yield from read('start',7,48)
 yield from read('war',5,48)
 yield from read('start',0,216)
 yield from read('rally',0,96)
 yield from read('war',4,96)
 yield from read('end',0,336)
 yield from read('start',4,120)
sparks=[(random.randrange(1280),random.randrange(720),random.randrange(14,55),random.choice([1,1,2])) for _ in range(90)]
for i,im in enumerate(frames()):
 i-=48  # Timeline zero is the battle hook after the logo.
 t=i/24
 for a,b,c in cards:
  if a<=t<b:
   k=min(1,(t-a)*6 if a else 1,(b-t)*6)
   overlay=c.copy()
   overlay.putalpha(c.getchannel('A').point(lambda x:x*k))
   im.paste(overlay,(0,round(18*(1-k))),overlay)
 for x,y,at in [(515,467,2.42),(333,313,2.96)]:
  u=(t-at)*2.6
  if 0<=u<1:
   r=int(16+50*u)
   d=ImageDraw.Draw(im,'RGBA')
   d.ellipse((x-r,y-r,x+r,y+r),(255,216,130,int(95*(1-u))),(255,250,221,int(255*(1-u))),6)
 if t<0 or t>=33:
  u=t+2 if t<0 else t-33
  im=Image.blend(im.filter(ImageFilter.GaussianBlur(5)),Image.new('RGB',im.size,'#070e1c'),.77)
  d=ImageDraw.Draw(im,'RGBA')
  for x,y,v,r in sparks:
   y=(y-v*u)%720;x+=12*math.sin(u+y)
   d.ellipse((x-r,y-r,x+r,y+r),(255,180,76,int(120+95*math.sin(x+u*3))))
  offset=round(82+12*math.exp(-4*u)) if t<0 else 0
  im.paste(crown,(572,round(offset+109+4*math.sin(u*3))),crown)
  title(im,'EMBERVALE',offset+295,115)
  rule(im,offset+394,374)
 if t>=33:
  title(im,'Play the free beta now',478,54,'#fff6df')
  title(im,'appfr3d.github.io/embervale',562,36,gold,'DejaVuSans-Bold.ttf')
 if i in [0,48,144,264,360,456,552,744,792,793]:
  im=Image.blend(im,Image.new('RGB',im.size,'#ffdc96'),.32 if i!=793 else .14)
 out.stdin.write(im.tobytes())
out.stdin.close()
assert out.wait()==0
