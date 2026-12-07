from PIL import Image, ImageDraw, ImageFilter
S=1024
img=Image.new('RGB',(S,S))
d=ImageDraw.Draw(img)
top=(0x2f,0x17,0x6a); bot=(0x0b,0x07,0x18)
for y in range(S):
    t=y/S
    d.line([(0,y),(S,y)],fill=tuple(int(top[i]*(1-t)+bot[i]*t) for i in range(3)))
pal={'K':(16,10,31),'W':(255,255,255),'A':(199,209,230),'a':(128,140,168),'Y':(255,209,46),'y':(204,140,20),
     'C':(46,237,255),'O':(255,148,46),'B':(168,112,56),'b':(115,71,36),'P':(255,69,173),'G':(82,255,133)}
knight=["....OO......","...KOOKKK...","..KAAAAAAK..","..KAKKKKAK..","..KAKCKCAK..","..KAKKKKAK..","...KAAAAK...",
"..KOAAAAOK..",".KOKAYYAKOK.",".KOKAaaAKOK.","..KKAAAAKK..","...KAaaAK...","...KaK.KaK..","..KKK..KKK.."]
book=[".KKKKK.KKKKK.","KWWWWWKWWWWWK","KWaaaWKWaaaWK","KWWWWWKWWWWWK","KWaaWWKWaaaWK","KWWWWWKWWWWWK","KKKKKKKKKKKKK",".KCCCCCCCCCK."]
star=[".....K.....","....KYK....","....KYK....","KKKKKYKKKKK","KYYYYYYYYYK",".KYYYYYYYK.","..KYYYYYK..","..KYYKYYK..",".KYYK.KYYK.",".KKK...KKK."]
def draw(sprite,px,ox,oy):
    for y,row in enumerate(sprite):
        for x,ch in enumerate(row):
            if ch in pal: d.rectangle([ox+x*px,oy+y*px,ox+(x+1)*px-1,oy+(y+1)*px-1],fill=pal[ch])
# glow
glow=Image.new('RGB',(S,S),(0,0,0)); gd=ImageDraw.Draw(glow); gd.ellipse([212,180,812,820],fill=(90,50,170))
glow=glow.filter(ImageFilter.GaussianBlur(120)); img=Image.blend(img,Image.eval(glow,lambda v:v),0.0)
img=Image.composite(glow,img,glow.convert('L').point(lambda v: int(v*0.6)))
d=ImageDraw.Draw(img)
px=46
draw(knight,px,(S-12*px)//2,120)
draw(book,30,(S-13*30)//2,120+14*px-40)
draw(star,22,S-11*22-60,70)
img.save('StudyQuest/Assets.xcassets/AppIcon.appiconset/AppIcon.png')
