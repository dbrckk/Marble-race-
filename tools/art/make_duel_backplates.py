"""Marble Race 9:16 wordless duel-card art, originally authored in SVG.
Run from the checkout root: python tools/art/make_duel_backplates.py assets/ui/duel_cards
No fonts, bitmaps, effects, scripts or externally loaded content.
"""
from pathlib import Path
import math
import sys

PALETTE={
 'woodworks':('#122023','#1d2123','#282326','#49372d','#a77957','#c3a17b'),
 'glacier':('#101e2b','#142731','#172933','#26495d','#5f95aa','#8bb7c8'),
 'forge':('#1c2028','#281f25','#28232b','#4a3339','#ad785a','#c8a07f'),
}

def path(d,c,stroke=False,w=1):
 return f'<path d="{d}" '+(f'fill="none" stroke="{c}" stroke-width="{w}"' if stroke else f'fill="{c}"')+'/>'
def polygon(coords,c):
 return f'<polygon points="{coords}" fill="{c}"/>'
def circle(x,y,r,c):
 return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}"/>'
def group(text,transform):
 return f'<g transform="{transform}">{text}</g>'

def wood(dark,shade,base,edge,line,shine):
 a=path('M0 0H212L163 36H53L27 64V222L0 267Z',shade)+path('M0 0H158L130 17H41L15 43V173L0 194Z',base)
 a+=path('M7 177V50L40 17H132L161 1',line,True,2)
 a+=path('M13 180V61L47 28H144L176 3',edge,True,2)
 a+=path('M31 45h69l-12 8H40l-9 10z',edge)+path('M20 85l7-9v46l-7 11z',line)
 a+=circle(42,35,3.8,shine)+circle(40,35,1.3,base)
 out=a+group(a,'translate(576 0) scale(-1 1)')
 out+=path('M0 829L70 885H152L263 953H313L424 885H505L576 826V1024H0Z',shade)
 out+=path('M0 861L91 919H145L269 1000H307L432 919H486L576 859V1024H0Z',base)
 for s in (-1,1):
  wing=''
  for j,y in enumerate((837,857,877,897,917,937,957)):
   wing+=path(f'M0 {y}Q57 {y+52} {154+j*11} {y+66}L{263+j*4} 1038',edge,True,3 if j%2 else 1)
  wing+=path('M0 865Q63 918 149 924L241 989',line,True,2)
  wing+=path('M0 892Q71 955 156 970L219 1024',line,True,1.3)
  wing+=path('M37 928L44 925L67 942L59 944ZM89 957L96 953L118 965L110 969ZM144 982L151 977L172 990L164 994Z',line)
  out+=wing if s<0 else group(wing,'translate(576 0) scale(-1 1)')
 out+=path('M224 969L288 936L352 969L288 1004Z',edge)
 out+=path('M255 969L288 952L321 969L288 986Z',line)
 out+=path('M267 969L288 958L309 969L288 980Z',shade)
 return out

def glacier(dark,shade,base,edge,line,shine):
 a=polygon('0,0 221,0 171,21 116,59 43,71 0,162',shade)
 a+=polygon('0,0 140,0 110,37 42,44 9,93 0,100',base)
 a+=polygon('0,0 96,0 102,15 62,28 32,40 11,81 0,100',edge)
 a+=path('M2 91L37 39L70 28L103 13L96 0M36 40L42 61L116 59L171 21',line,True,1.45)
 a+=path('M42 61l24-14 40-7 21-19',shine,True,.9)
 out=a+group(a,'translate(576 0) scale(-1 1)')
 out+=polygon('0,835 77,881 139,864 214,905 286,915 364,891 445,861 517,885 576,831 576,1024 0,1024',shade)
 cuts=[
  ('0,854 77,881 71,925 0,948',base),('77,881 139,864 153,929 71,925',edge),
  ('139,864 214,905 190,957 153,929',base),('214,905 286,915 251,956 190,957',edge),
  ('286,915 364,891 337,946 251,956',base),('364,891 445,861 429,918 337,946',edge),
  ('445,861 517,885 490,928 429,918',base),('517,885 576,831 576,948 490,928',edge),
  ('0,948 71,925 105,1002 85,1024 0,1024',edge),('71,925 153,929 190,957 149,1024 85,1024 105,1002',base),
  ('190,957 251,956 297,1024 149,1024',edge),('251,956 337,946 417,1024 297,1024',base),
  ('337,946 429,918 490,928 559,1024 417,1024',edge),('490,928 576,948 576,1024 559,1024',base)]
 for pts,c in cuts:out+=polygon(pts,c)
 out+=path('M0 948L71 925L153 929L190 957L251 956L337 946L429 918L490 928L576 948',line,True,2)
 out+=path('M71 925L77 881M153 929L139 864M190 957L214 905M251 956L286 915M337 946L364 891M429 918L445 861M490 928L517 885',shine,True,1.18)
 out+=path('M0 982L46 975L105 1002L146 1024M417 1024L398 987L429 960L490 928L559 1024',line,True,1.5)
 return out

def forge(dark,shade,base,edge,line,shine):
 a=path('M0 0H188L156 30H63L35 58V143L0 177Z',base)
 a+=path('M0 0H161L140 20H51L23 47V139L0 160Z',edge)
 a+=path('M9 142V44L43 11H146L159 0',line,True,2)
 a+=path('M8 68L38 39H83L55 52H41L20 73Z',shade)
 for x,y in [(22,56),(48,24),(96,13),(15,112)]:
  a+=circle(x,y,4.2,line)+circle(x,y,2.1,dark)
 out=a+group(a,'translate(576 0) scale(-1 1)')
 out+=path('M0 841L97 893H479L576 841V1024H0Z',shade)
 out+=path('M0 884L99 927H477L576 884V1024H0Z',edge)
 out+=path('M0 899L101 949H474L576 899V1024H0Z',base)
 out+=path('M0 885L98 928H478L576 885M0 903L101 949H474L576 903',line,True,1.4)
 for i in range(13):
  x=95+i*30
  out+=path(f'M{x} 972L{x+18} 970L{x+29} 998L{x+11} 1000Z',dark)
  out+=path(f'M{x} 973L{x+18} 971L{x+29} 999',line,True,1.15)
 for x,y in [(29,967),(64,986),(97,1009),(547,967),(512,986),(479,1009)]:
  out+=circle(x,y,5.6,line)+circle(x,y,3.2,dark)
 return out

def build(theme):
 dark,shade,base,edge,line,shine=PALETTE[theme]
 art={'woodworks':wood,'glacier':glacier,'forge':forge}[theme](*PALETTE[theme])
 frame=path('M16 215V797L36 827M560 215V797L540 827',edge,True,1.25)
 frame+=path('M25 242V789M551 242V789',line,True,.8)
 frame+=path('M34 245V779M542 245V779',base,True,2)
 accents=path('M0 0h576v1024H0z','url(#wash)')
 # Deliberately subtle intersections in the central text-safe area; the
 # active visual weight remains concentrated on the corners and at the base.
 fill=path('M0 359L576 511V614L0 462Z',dark)
 return f'<svg xmlns="http://www.w3.org/2000/svg" width="576" height="1024" viewBox="0 0 576 1024"><defs><linearGradient id="wash" x1="0" x2="1" y1="0" y2="1" gradientUnits="objectBoundingBox"><stop stop-color="{dark}"/><stop offset="1" stop-color="{base}"/></linearGradient></defs>{accents}<g opacity=".17">{fill}</g>{frame}{art}</svg>\n'

if __name__=='__main__':
 path_out=Path(sys.argv[1]) if len(sys.argv)>1 else Path('assets/ui/duel_cards')
 path_out.mkdir(parents=True,exist_ok=True)
 for name in PALETTE:
  p=path_out/f'duel_backplate_{name}.svg'
  p.write_text(build(name))
  assert p.stat().st_size<10240
  print(f'DUEL_BACKPLATE_PASS {name}: {p.stat().st_size} bytes')
