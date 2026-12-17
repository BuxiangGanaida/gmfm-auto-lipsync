-- Local English and mixed-language adapter. Lua 5.1, no external resources.
-- Each code describes one visible syllable, not a transcription.
-- A open, E mid, I spread, O rounded, U pursed, X weak, R rhotic,
-- Y eye, D day, W now, Q boy, G go. Lowercase marks consonant gestures.
local words = {}
for line in ([[
a X
an An
the dX
and An
or R
of Xv
at At
as Az
but bXt
by bY
for fR
in In
on On
to tU
from fRm
with wIs
without wI dWt
into In tU
out Wt
up Xp
down dWn
off Of
over G vR
under Xn dR
about X bWt
after Af tR
before bI fR
through rU
around X rWn
against X gEn
between bI tIn
like lYk
just jXs
even I vXn
right rYt
left lEf
here hIr
there dEr
now nW
then dEn
again X gEn
so sG
if If
because bI kOz
when wEn
where wEr
why wY
who hU
what wXt
how hW
which wIs
that dAt
this dIs
these dIz
those dGz
it It
its Its
it's Its
i Y
i'm Ym
i've Yv
i'll Yl
i'd Yd
my mY
mine mYn
me mI
myself mY sEf
you yU
your yR
yours yRz
you're yR
you'll yUl
you've yUv
he hI
him hIm
his hIz
he's hIz
she sI
her hR
she's sIz
we wI
our Wr
us Xs
we're wIr
we'll wIl
we've wIv
they dD
their dEr
them dEm
they're dEr
that's dAts
there's dErz
aunt Ant
uncle Xn kXl
dad dAd
mom mAm
mother mX dR
father fA dR
brother bX dR
sister sIs tR
baby bD bI
boy bQ
girl gRl
man mAn
men mEn
woman wU mXn
women wI mIn
kid kId
kids kIds
children sIl drXn
family fA mX lI
friend fEn
friends fEns
people pI pXl
person pR sXn
everyone Ev rI wXn
every Ev rI
everybody Ev rI bA dI
everything Ev rI sIn
any En I
anyone En I wXn
anything En I sIn
some sXm
something sXm sIn
someone sXm wXn
nothing nX sIn
nobody nG bA dI
all Ol
each Is
more mR
most mGs
other X dR
another X nX dR
same sDm
many mEn I
much mXs
such sXs
only Gn lI
also Ol sG
too tU
very vE rI
really rI lI
still sIl
well wEl
always Ol wDz
never nEv R
ever Ev R
often Of Xn
sometimes sXm tYmz
soon sUn
already Ol rE dI
today tX dD
tonight tX nYt
tomorrow tX mO rG
yesterday yEs tR dD
early R lI
late lDt
morning mR nIn
afternoon Af tR nUn
evening Iv nIn
day dD
night nYt
time tYm
year yIr
life lYf
live lIv
world wRld
earth Rs
sun sXn
moon mUn
star sAr
sky sY
water wO tR
fire fYr
air Er
light lYt
dark dArk
red rEd
blue bU
black bAk
white wYt
green gIn
big bIg
small sOl
little lI tXl
long lOn
short sRt
new nU
old Gld
high hY
low lG
true tU
real rIl
fine fYn
good gUd
great gDt
best bEs
bad bAd
happy hA pI
beautiful bU tI fXl
wonderful wXn dR fXl
awesome O sXm
perfect pR fEkt
nice nYs
cool kUl
fun fXn
funny fX nI
easy I zI
hard hArd
hot hAt
cold kGld
fast fAs
slow sG
ready rE dI
sure sR
safe sDf
wrong rOn
possible pA sX bXl
impossible Im pA sX bXl
different dI fR Xnt
special sE sXl
important Im pR tXnt
is Iz
am Am
are Ar
was wXz
were wR
be bI
been bIn
being bI In
have hAv
has hAz
had hAd
do dU
does dXz
did dId
doing dU In
done dXn
can kAn
could kUd
will wIl
would wUd
should sUd
must mXs
may mD
might mYt
shall sAl
need nId
not nAt
no nG
yes yEs
yeah yA
yep yEp
nope nGp
don't dGnt
doesn't dXz Xnt
didn't dId Xnt
can't kAnt
cannot kAn nAt
couldn't kUd Xnt
won't wGnt
wouldn't wUd Xnt
shouldn't sUd Xnt
isn't Iz Xnt
aren't Arnt
wasn't wXz Xnt
haven't hAv Xnt
let lEt
let's lEts
go gG
goes gGz
going gG In
gonna gX nX
gone gOn
come kXm
coming kX mIn
came kDm
get gEt
got gAt
gotta gA tX
give gIv
take tDk
put pUt
make mDk
made mDd
making mD kIn
keep kIp
find fYnd
found fWnd
look lUk
watch wAs
see sI
seen sIn
hear hIr
listen lI sXn
feel fIl
think sInk
thought sOt
know nG
knew nU
learn lRn
believe bX lIv
remember rI mEm bR
forget fR gEt
understand Xn dR sAnd
mean mIn
say sD
says sEz
said sEd
tell tEl
ask Ask
call kOl
talk tOk
speak sIk
speaking sI kIn
sing sIn
song sOn
read rId
write rYt
show sG
help hElp
try tY
start sArt
stop sAp
wait wDt
run rXn
walk wOk
move mUv
jump jXmp
turn tRn
stay sD
leave lIv
open G pXn
close kGz
bring bIn
buy bY
play pD
playing pD In
work wRk
works wRks
working wR kIn
use yUz
using yU zIn
test tEs
testing tEs tIn
change sDnj
save sDv
kill kIl
fly fY
fight fYt
win wIn
lose lUz
lost lOs
hope hGp
dream dIm
love lXv
hate hDt
want wAnt
wanna wA nX
miss mIs
wish wIs
thank sAnk
thanks sAnks
please pIz
sorry sA rI
excuse Ek sUz
welcome wEl kXm
back bAk
home hGm
house hWs
name nDm
meet mIt
hello hE lG
hi hY
hey hD
bye bY
goodbye gUd bY
goodnight gUd nYt
okay G kD
ok G kD
oh G
wow wW
ah A
uh X
hmm Xm
alright Ol rYt
maybe mD bI
later lD tR
first fRs
second sE kXnd
third sRd
last lAs
next nEks
once wXns
twice tYs
zero zI rG
one wXn
two tU
three sI
four fR
five fYv
six sIks
seven sE vXn
eight Dt
nine nYn
ten tEn
eleven I lE vXn
twelve tElv
hundred hXn dXd
thousand sW zXnd
million mIl yXn
number nXm bR
game gDm
games gDmz
player pD R
team tIm
mod mAd
movie mU vI
maker mD kR
garry gA rI
garry's gA rIz
gmod jI mAd
camera kA mX rX
action Ak sXn
cut kXt
scene sIn
record rI kRd
sound sWnd
audio O dI G
file fYl
video vI dI G
music mU zIk
voice vQs
speech sIs
text tEks
mouth mWs
face fDs
facial fD sXl
lip lIp
lips lIps
sync sInk
lipsync lIp sInk
automatic O tX mA tIk
auto O tG
animate A nX mDt
animation A nX mD sXn
character kA rXk tR
model mA dXl
editor E dI tR
timeline tYm lYn
frame fDm
plugin pXg In
software sOf wEr
computer kXm pU tR
phone fGn
message mE sIj
system sIs tXm
robot rG bAt
internet In tR nEt
online On lYn
english In gIs
chinese sY nIz
china sY nX
mandarin mAn dR In
language lAn wIj
word wRd
words wRdz
line lYn
dialogue dY X lOg
sentence sEn tXns
example Eg zAm pXl
quick wIk
brown bWn
fox fAks
jumps jXmps
lazy lD zI
dog dOg
cat kAt
fish fIs
bird bRd
food fUd
eat It
drink dInk
coffee kO fI
tea tI
apple A pXl
orange O rInj
banana bX nA nX
bread bEd
butter bX tR
pepper pE pR
pizza pI tX
peter pI tR
piper pY pR
picked pIkt
pack pAk
pop pAp
paper pD pR
purple pR pXl
flowers fW Rz
flower fW R
victory vIk tX rI
above X bXv
laugh lAf
enough I nXf
though dG
throughout rU Wt
thoughts sOts
eyes Yz
eye Y
hand hAnd
head hEd
heart hArt
money mX nI
school sUl
book bUk
city sI tI
car kAr
door dR
road rGd
room rUm
question kEs sXn
answer An sR
problem pA bXm
future fU sR
power pW R
together tX gE dR
away X wD
way wD
place pDs
greatest gD tXs
amazing X mD zIn
fantastic fAn tAs tIk
actually Ak sU X lI
probably pA bX bI
exactly Ig zAk lI
basically bD sI kX lI
usually yU sU X lI
mike mYk
michael mY kXl
john jAn
johnny jA nI
james jDmz
jack jAk
jane jDn
smith sIs
alice A lIs
bob bAb
ben bEn
tom tAm
tommy tA mI
sam sAm
samuel sA mU Xl
david dD vId
dave dDv
alex A lEks
alexander A lEk sAn dR
chris kIs
charlie sAr lI
lucy lU sI
sarah sEr X
mary mEr I
emma E mX
dan dAn
daniel dAn yXl
max mAks
leo lI G
joe jG
jason jD sXn
lily lI lI
lisa lI sX
rose rGz
jenny jE nI
london lXn dXn
york yRk
paris pEr Is
america X mEr I kX
american X mEr I kXn
british bI tIs
canada kA nX dX
australia O sD lI X
japan jX pAn
japanese jA pX nIz
korea kX rI X
germany jR mX nI
france fAns
friday fY dD
saturday sA tR dD
sunday sXn dD
monday mXn dD
tuesday tUz dD
wednesday wEnz dD
thursday sRz dD
week wIk
month mXns
summer sX mR
winter wIn tR
spring sIn
fall fOl
rain rDn
snow sG
wind wInd
storm sRm
cloud kWd
season sI zXn
weather wE dR
sunshine sXn sYn
sea sI
ocean G sXn
river rI vR
mountain mWn tXn
tree tI
openai G pXn D Y
chatgpt sAt jI pI tI
chat sAt
youtube yU tUb
google gU gXl
github gIt hXb
microsoft mY kG sOft
windows wIn dGz
android An dQd
iphone Y fGn
steam sIm
source sRs
engine En jIn
engineer En jI nIr
science sY Xns
scientist sY Xn tIst
interface In tR fDs
install In sOl
download dWn lGd
upload Xp lGd
update Xp dDt
version vR sXn
button bX tXn
click kIk
screen sIn
keyboard kI bRd
mouse mWs
control kXn tGl
server sR vR
client kY Xnt
error Er R
speed sId
smooth sUs
pause pOz
timing tY mIn
length lEns
duration dU rD sXn
speechless sIs lEs
silent sY lXnt
silence sY lXns
studio sU dI G
microphone mY kG fGn
mic mYk
broadcast bOd kAst
radio rD dI G
channel sA nXl
stream sIm
watching wA sIn
subscribe sXb sYb
recording rI kR dIn
speaker sI kR
loud lWd
quiet kY Xt
louder lW dR
faster fAs tR
slowly sG lI
laughter lAf tR
smile sYl
laughing lA fIn
cry kY
crazy kD zI
serious sIr I Xs
surprise sR pYz
shut sXt
attention X tEn sXn
danger dDn jR
dangerous dDn jR Xs
careful kEr fXl
care kEr
hurry hR I
follow fA lG
ahead X hEd
behind bI hYnd
outside Wt sYd
inside In sYd
near nIr
far fAr
side sYd
pass pAs
drive dYv
ride rYd
step sEp
stand sAnd
sit sIt
carry kEr I
build bIld
break bDk
pull pUl
push pUs
hold hGld
reach rIs
touch tXs
pick pIk
drop dAp
throw sG
catch kAs
send sEnd
receive rI sIv
search sRs
choice sQs
choose sUz
beat bIt
die dY
dead dEd
death dEs
alive X lYv
battle bA tXl
enemy E nX mI
gun gXn
weapon wE pXn
shoot sUt
shot sAt
attack X tAk
escape Es kDp
peace pIs
war wR
army Ar mI
police pX lIs
fastest fAs tEst
arrive X rYv
begin bI gIn
finish fI nIs
end End
continue kXn tIn yU
finally fY nX lI
runaway rXn X wD
goodbyes gUd bYz
honest A nXst
favorite fD vR It
favourite fD vR It
simple sIm pXl
silly sI lI
cute kUt
smart sArt
lucky lX kI
strange sDnj
boring bR In
rich rIs
poor pR
better bE tR
worse wRs
perfectly pR fEkt lI
totally tG tX lI
exact Ig zAkt
especially Es pE sX lI
honey hX nI
sweet sIt
dear dIr
dearest dIr Xst
kiss kIs
hugs hXgz
hug hXg
sweetheart sIt hArt
babe bDb
dearly dIr lI
loyal lQ Xl
memory mE mX rI
imagine I mA jIn
thankful sAnk fXl
told tGld
rumor rU mR
congratulations kXn gA sU lD sXnz
birthday bRs dD
birthday's bRs dDz
christmas kIs mXs
merry mE rI
party pAr tI
dance dAns
dancing dAn sIn
singer sIn R
singing sIn gIn
beautifully bU tI fX lI
guitar gI tAr
violin vY X lIn
piano pI A nG
flute fUt
eating I tIn
restaurant rEs tR Ant
dinner dI nR
lunch lXns
breakfast bEk fXst
milk mIlk
cake kDk
cookie kU kI
chicken sI kXn
hamburger hAm bR gR
ice Ys
cream kIm
candy kAn dI
chocolate sA kX lXt
vegetable vEj tX bXl
cheese sIz
sandwich sAn wIs
lemon lE mXn
mango mAn gG
potato pX tD tG
tomato tX mD tG
peach pIs
grape gDp
bear bEr
tiger tY gR
lion lY Xn
elephant E lX fXnt
panda pAn dX
rabbit rA bIt
horse hRs
duck dXk
monkey mXn kI
penguin pEn wIn
dragon dA gXn
thirteen sR tIn
fourteen fR tIn
fifteen fIf tIn
sixteen sIks tIn
seventeen sE vXn tIn
eighteen D tIn
nineteen nYn tIn
twenty tEn tI
thirty sR tI
forty fR tI
fifty fIf tI
sixty sIks tI
seventy sE vXn tI
eighty D tI
ninety nYn tI
trillion tI lI Xn
billion bIl yXn
]]):gmatch("[^\n]+") do
    local word,code = line:match("^(%S+) (.+)$")
    words[word] = code
end

local letters = {
    a="D",b="bI",c="sI",d="dI",e="I",f="Ef",g="jI",h="Ds",i="Y",
    j="jD",k="kD",l="El",m="Em",n="En",o="G",p="pI",q="kU",r="Ar",
    s="Es",t="tI",u="yU",v="vI",w="dX bXl yU",x="Eks",y="wY",z="zI"
}
local numbers = {"zero","one","two","three","four","five","six","seven","eight","nine"}
local initials = {}
for name in ("AI API CPU GPU GPT GMFM NPC PC WAV MP3 TV USA UK EU USB VR UI FAQ ID DVD CD FPS HTML HTTP BBC FBI VIP"):gmatch("%S+") do
    initials[name]=true
end
local vowels = {
    air="E",ear="I",eer="I",igh="Y",eigh="D",ough="G",oor="R",our="W",
    ai="D",ay="D",aw="O",au="O",ea="I",ee="I",ei="D",ey="D",ew="U",
    ie="I",oa="G",oe="G",oo="U",ou="W",ow="W",oi="Q",oy="Q",ue="U",
    ar="A",er="R",ir="R",ur="R",a="A",e="E",i="I",o="O",u="X",y="I"
}
vowels["or"]="R"
local long = {a="D",e="I",i="Y",o="G",u="U"}
local function spell(word)
    local result = {}
    for c in word:gmatch("%a") do result[#result+1]=letters[c] end
    return table.concat(result," ")
end
-- Unknown words use vowel groups, a few productive endings and visible
-- onset/ending consonants. Keep a syllable for a final consonant + le.
local function guess(word)
    if not word:find("[aeiouy]") then return spell(word) end
    local w = word:gsub("ph","f"):gsub("^kn","n"):gsub("^wr","r")
        :gsub("tion","shun"):gsub("sion","zhun"):gsub("ture$","cher")
        :gsub("que$","k"):gsub("qu","kw"):gsub("([bcdfgkmnptvz])le$","%1ul")
    if w:match("[^td]ed$") and w:sub(1,-3):find("[aeiouy]") then w=w:sub(1,-3).."d" end
    local endE = w:match("[^aeiouy]e$") and w:sub(1,-2):find("[aeiouy]")
    if endE then w=w:sub(1,-2) end
    local i,parts = 1,{}
    if w:match("^y[aeiou]") then i=2 end
    while i<=#w do
        local found
        for width=math.min(4,#w-i+1),1,-1 do
            local key=w:sub(i,i+width-1)
            local code=vowels[key]
            if code then
                if endE and i==#w-1 then code=long[key] or code end
                if key=="y" and i==#w and #parts==0 then code="Y" end
                if key=="ow" and i+1==#w and #parts>0 then code="G" end
                if key=="a" and i==#w and #parts>0 then code="X" end
                parts[#parts+1]={a=i,b=i+width-1,code=code}
                i=i+width
                found=true
                break
            end
        end
        if not found then i=i+1 end
    end
    if #parts==0 then return spell(word) end
    local sequence,previous={},0
    for k,p in ipairs(parts) do
        local head=w:sub(previous+1,p.a-1)
        local initial=head:match("[bpmfv]") or head:match("[wszcjx]") or head:sub(-1)
        local tail=k==#parts and w:sub(p.b+1) or ""
        tail=tail:match("[bpmfv]") or tail:sub(-1)
        sequence[k]=initial..p.code..tail
        previous=p.b
    end
    return table.concat(sequence," ")
end
local function english(raw)
    local w=raw:lower()
    if initials[raw] then return spell(w) end
    if words[w] then return words[w] end
    if #w==1 or (#w<=5 and raw:match("^[A-Z]+$")) then return spell(w) end
    local base,suffix=w:match("^([a-z]+)'([a-z]+)$")
    if base then
        local extra=({s="z",d="d",m="m",ve="v",ll="l",re="r"})[suffix]
        if extra then return (words[base] or guess(base))..extra end
    end
    if w:match("[a-z]s$") and words[w:sub(1,-2)] then
        local stem=w:sub(1,-2)
        return words[stem]..(stem:match("[sxz]$") and " Iz" or "z")
    end
    return guess((w:gsub("'","")))
end

local proxy={A="a",E="e",I="yi",U="wu",O="o",X="en",R="er",Y="ai",D="ei",W="ao",Q="ou",G="ou"}
local function addEnglish(out,seq)
    for code in seq:gmatch("%S+") do
        local v=code:match("[A-Z]")
        local weight=(v=="X" and .61 or .86)+math.min(.27,(#code-1)*.085)
        if v:find("[YDWQG]") then weight=weight+.11 end
        out[#out+1]={py=proxy[v],weight=weight,en=code}
    end
end

local accent={}
for c in ("āáǎàĀÁǍÀēéěèêĒÉĚÈÊīíǐìĪÍǏÌōóǒòŌÓǑÒūúǔùŪÚǓÙüǖǘǚǜÜǕǗǙǛḿḾńňǹŃŇǸ"):gmatch("[^\128-\191][\128-\191]*") do
    accent[c]=true
end
local braces={"{","}","｛","｝","﹛","﹜","︷","︸"}
local function scan(base,text,lang)
    if type(text)~="string" then return nil,"Expected text" end
    for _,sign in ipairs(braces) do
        if text:find(sign,1,true) then return nil,"Timing tags must be processed first / 请先解析时间标记" end
    end
    if text:find("[%z\1-\8\11\12\14-\31\127]") then return nil,"Unexpected control character" end
    if lang=="pinyin" then return base.parse(text) end
    text=text:gsub("’","'")
    local chars,i={},1
    while i<=#text do
        local b=text:byte(i)
        local n=b<128 and 1 or b<224 and 2 or b<240 and 3 or 4
        local c=text:sub(i,i+n-1)
        if #c~=n or b>=245 or (b>=128 and b<194)
            or (n>1 and c:sub(2):find("[^\128-\191]")) then return nil,"Invalid UTF-8 at byte "..i end
        chars[#chars+1]=c
        i=i+n
    end
    local function letter(c)
        return c and (c:find("^[A-Za-z]$") or accent[c] or c:find("^\204[\128\129\132\136\140]$"))
    end
    local units={}
    i=1
    while i<=#chars do
        local a=i
        local unit={}
        if letter(chars[i]) then
            local tone=false
            while i<=#chars do
                local c=chars[i]
                if letter(c) then
                    if #c>1 then tone=true end
                elseif c=="'" and letter(chars[i+1]) then
                    -- Apostrophes may mark pinyin boundaries or contractions.
                elseif c==":" and i>=a+2 and chars[i-1]:lower()=="u" and chars[i-2]:lower():match("^[nljqxy]$") and lang=="auto" then tone=true
                else break end
                i=i+1
            end
            local word=table.concat(chars,"",a,i-1)
            local py=lang=="auto" and base.parse(word)
            local lower=word:lower()
            if tone and not py then return nil,"Invalid pinyin: "..word end
            if py and not initials[word] and chars[i] and chars[i]:find("^[0-5]$")
                and not (chars[i+1] and chars[i+1]:match("^%d$")) then
                tone=true
                i=i+1
            end
            unit.word,unit.py=word,py
            if not py or initials[word] then unit.kind="en"
            elseif tone or not words[lower] then unit.kind="py"
            else unit.kind="either" end
        elseif chars[i]:match("^%d$") then
            repeat i=i+1 until not chars[i] or not chars[i]:match("^%d$")
            unit.number=table.concat(chars,"",a,i-1)
        else
            repeat i=i+1 until not chars[i] or letter(chars[i]) or chars[i]:match("^%d$")
            unit.other=table.concat(chars,"",a,i-1)
        end
        units[#units+1]=unit
    end
    local function adjacent(k,step)
        local neighbour=units[k+step]
        if neighbour and neighbour.other and neighbour.other:match("^[ \t]+$") then
            neighbour=units[k+step*2]
        end
        return neighbour and neighbour.kind
    end
    local out,spoken={},false
    local function append(tokens,lo,hi)
        for k=lo,hi do
            local t=tokens[k]
            if t.py then spoken=true end
            if t.pause and out[#out] and out[#out].pause then
                out[#out].pause=math.max(out[#out].pause,t.pause)
            else out[#out+1]=t end
        end
    end
    for k,u in ipairs(units) do
        if u.kind=="either" then
            local left,right=adjacent(k,-1),adjacent(k,1)
            local pin=left=="py" or right=="py"
            u.kind=(pin and left~="en" and right~="en") and "py" or "en"
        end
        if u.kind=="en" then
            addEnglish(out,english(u.word))
            spoken=true
        elseif u.kind=="py" then
            append(u.py,1,#u.py)
        elseif u.number and (lang=="en" or adjacent(k,-1)=="en" or adjacent(k,1)=="en") then
            for digit in u.number:gmatch("%d") do addEnglish(out,words[numbers[tonumber(digit)+1]]) end
            spoken=true
        else
            -- The sentinel vowels preserve pauses around clipped text chunks.
            local list,err=base.parse("a "..(u.number or u.other).." a")
            if not list then return nil,err end
            append(list,2,#list-1)
        end
    end
    if not spoken then return nil,"Enter Chinese, English or pinyin / 请输入中文、英文或拼音" end
    return out
end

-- Seven visible controls, ordered A I U E O, closure and teeth on lip.
local shapes={
    A={.92,.05,0,.08,0,0,0}, E={.38,.22,0,.65,0,0,0},
    I={.10,.86,0,.11,0,0,0}, O={.29,0,.12,0,.78,0,0},
    U={.04,0,.89,0,.14,0,0}, X={.20,.09,.01,.35,.05,0,0},
    R={.11,.04,.33,.31,.19,0,0}, M={0,0,0,0,0,.99,0},
    F={.03,.09,0,.03,0,0,.94}, S={.04,.43,.04,.13,0,0,0},
    N={.07,.11,0,.21,.04,0,0}, T={.08,.06,.02,.08,.04,0,0},
    Z={0,0,0,0,0,0,0}
}
local glide={Y="AI",D="EI",W="AU",Q="OI",G="OU"}
local function gesture(cluster)
    if cluster:find("[bmp]") then return shapes.M end
    if cluster:find("[fv]") then return shapes.F end
    if cluster:find("w") then return shapes.U end
    if cluster:find("[szxjc]") then return shapes.S end
    if cluster:find("n") then return shapes.N end
    if cluster:find("r") then return shapes.R end
    if cluster:find("y") then return shapes.I end
    return shapes.T
end
local function blend(a,b,x)
    x=math.min(1,math.max(0,x))
    x=x*x*(3-2*x)
    local row={}
    for j=1,7 do row[j]=a[j]+(b[j]-a[j])*x end
    return row
end
local function render(base,tokens,fps,n,smooth,spans)
    local rows,err=base.frames(tokens,fps,n,smooth,spans)
    if not rows then return nil,err end
    local englishFound=false
    for _,t in ipairs(tokens) do if t.en then englishFound=true break end end
    if not englishFound then return rows end
    local total,cursor,speech=base.duration(tokens),0,0
    local raw={}
    for _,t in ipairs(tokens) do
        local finish=cursor+base.duration({t})
        if t.py then speech=speech+1 end
        if t.en then
            if type(t.en)~="string" or not t.py then return nil,"Invalid English syllable" end
            local head,v,tail=t.en:match("^([a-z]*)([A-Z])([a-z]*)$")
            if not proxy[v] then return nil,"Unknown English viseme" end
            local pair=glide[v] or v..v
            local peak,endV=shapes[pair:sub(1,1)],shapes[pair:sub(2)]
            local attack=gesture(head)
            local release=tail=="" and endV or gesture(tail)
            local a=spans and spans[speech].first or n*(cursor/total)
            local b=spans and spans[speech].last or n*(finish/total)
            local hold=(attack==shapes.M or attack==shapes.F) and .16 or .05
            for f=math.max(1,math.ceil(a)),math.min(n-1,math.floor(b)) do
                local x=a==b and .5 or (f-a)/(b-a)
                local value
                if x<.45 then
                    value=blend(attack,peak,(x-hold)/(.45-hold))
                elseif x<.77 then value=blend(peak,endV,(x-.45)/.32)
                else value=blend(endV,release,(x-.77)/.23) end
                raw[f]=raw[f] and blend(raw[f],value,.5) or value
            end
        end
        cursor=finish
    end
    smooth=smooth or .5
    local radius=math.min(8,math.max(1,math.floor(fps*.035+.5)))
    for f,v in pairs(raw) do
        if smooth>0 then
            local acc={0,0,0,0,0,0,0}
            local sum=0
            for offset=-radius,radius do
                local other=raw[f+offset] or rows[f+offset] or shapes.Z
                local w=radius+1-math.abs(offset)
                for j=1,7 do acc[j]=acc[j]+w*other[j] end
                sum=sum+w
            end
            for j=1,7 do acc[j]=acc[j]/sum end
            rows[f]=blend(v,acc,smooth)
        else rows[f]=v end
    end
    return rows
end

return function(mandarin,lang)
    lang=lang or "auto"
    if lang~="auto" and lang~="en" and lang~="pinyin" then return nil,"Invalid speech language" end
    return {
        parse=function(text) return scan(mandarin,text,lang) end,
        duration=mandarin.duration,
        frames=function(...) return render(mandarin,...) end
    }
end

