const puppeteer=require('puppeteer-core'),fs=require('fs');
(async()=>{
const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--enable-unsafe-swiftshader','--no-sandbox']});
try{
const p=await b.newPage(), wait=t=>new Promise(r=>setTimeout(r,t));
const logs=[];
p.on("console",m=>{logs.push(m.text());console.log(m.text().slice(0,160))});
p.on("pageerror",e=>console.log("ERROR",e.message));
await p.setViewport({width:390,height:844,isMobile:true,hasTouch:true});
if(!process.env.PUBLIC){
await p.setRequestInterception(true);p.on("request",r=>{if(r.url().includes("training.html"))return r.respond({status:200,contentType:"text/html",body:fs.readFileSync("training.html")});if(r.url().endsWith("training144.pck"))return r.respond({status:200,contentType:"application/octet-stream",body:fs.readFileSync("sun.pck")});r.continue()})}
await p.goto("https://multiversehero.github.io/Multiverse-hero/fan-trial/training.html");
const until=async s=>{for(let i=0;i<120;i++){if(logs.some(l=>l.includes(s)))return;await wait(500)}throw Error(s)};
await until("LAB_READY");await wait(1200);
const shot=async n=>{for(const line of (await p.screenshot({type:"jpeg",quality:82,encoding:"base64"})).match(/.{1,640}/g))console.log("SHOT"+n+"="+line)};
await shot(1);
const tap=async (x,y)=>{await p.touchscreen.tap(x*390/720,75.33+y*390/720);await wait(600)};
await tap(160,950);await tap(160,1210);await tap(540,1210);
await until('CHECK start');await until('METRIC');await wait(600);await shot(2);
if(logs.some(l=>l.includes("SCRIPT ERROR")))throw Error("script");
console.log("PUBLIC_READY",process.env.PUBLIC||"preview")
}finally{await b.close()}
})()