const fs=require('fs')
const hz=48000, tau=Math.PI*2
let seed=4800
function rand(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/2147483648-1}
function render(name,sec,mode){
const count=hz*sec,raw=Buffer.alloc(count*4),mix=new Float32Array(count*2)
let peak=0
for (let side=0;side<2;side++){
let foam=0,water=0,wind=0,deep=0,dc=0,phase=0
for(let i=0;i<count;i++){
let t=i/hz,l=t+side*0.154,noise=rand()
foam+=.38*(noise-foam); water+=.076*(foam-water);wind+=.014*(water-wind);deep+=.005*(wind-deep);dc+=.002*(deep-dc)
let surge=(.5+.5*Math.sin(l*1.86+Math.sin(l*1.1)+mode))**1.8
let gust=.5+.5*Math.sin(l*1.23+side*.7)
let puff=Math.exp(-(((t%8-1.9)/1.28)**2))
let x=(deep-dc)*2.6+(.54+surge*.28)*wind+water*(.09+surge*.2)+foam*(.017+.045*surge)
x+=puff*(mode===1?.46:.19)*(water+wind*.85)
let toll=t-(mode===0?.7:mode===2?1.45:3.25)-side*.00054
if(toll>=0){
 let bell=0
 for(const [f,a,r] of [[73.4,.88,.29],[147.1,1,.42],[175.7,.53,.51],[219.1,.33,.72],[295.2,.36,.74],[405.1,.22,.94],[611,.15,1.66],[1032,.074,2.38]]){
 bell+=Math.sin(tau*f*toll)*a*Math.exp(-toll*r)*(1+.14*Math.cos(5*toll))
 }
 x+=bell*(1-Math.exp(-toll*36))*(mode===2?.09:mode===0?.067:.025)
}
phase+=tau*(51+7*Math.sin(t*.88)+3*Math.cos(t*1.38))/hz
x+=(Math.sin(phase)+.25*Math.sin(phase*2.015))*(.026+.04*gust)*(mode===1?1.4:.8)
x*=Math.min(1,t*2.8,(sec-t)*1.1)
peak=Math.max(peak,Math.abs(x));mix[2*i+side]=x
}}
for(let i=0;i<mix.length;i++)raw.writeInt16LE(Math.round(24900*mix[i]/peak),2*i)
fs.writeFileSync(name+'.pcm',raw)
}
render('shore',11,0);render('flight',10,1);render('bell',8,2)
