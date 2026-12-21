const puppeteer=require("puppeteer-core"),sleep=ms=>new Promise(r=>setTimeout(r,ms));
(async()=>{const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--enable-unsafe-swiftshader','--no-sandbox']});try{for(const mobile of [false,true]){const p=await b.newPage();await p.setViewport(mobile?{width:390,height:844,isMobile:true,hasTouch:true}:{width:720,height:1280});let start=false,normal=false; p.on("console",m=>{if(m.text().includes("SANCTUARY_READY"))start=true;if(m.text().includes("SCRIPT ERROR"))console.log(m.text().slice(0,140))});p.on("response",r=>{if(r.url().endsWith("storm151.pck")&&r.ok())normal=true});await p.goto("https://multiversehero.github.io/Multiverse-hero/fan-trial/play.html");await p.waitForSelector("#loading",{hidden:true,timeout:90000});for(let i=0;i<80&&!start;i++)await sleep(500);if(!start||!normal||!(await p.title()).includes("V151"))throw Error("boot "+start+normal+await p.title());console.log("PUBLIC_READY",mobile,await p.title());if(!mobile){
const fs=require('node:fs'),dir=fs.mkdtempSync('/tmp/log-');
await (await p.createCDPSession()).send('Page.setDownloadBehavior',{behavior:'allow',downloadPath:dir});
await p.evaluate(()=>{window.logGameError("QA Godot exception");window.dispatchEvent(new ErrorEvent("error",{message:"QA web exception"}))});
await p.click('#logOpen');await p.click('#logExport');await sleep(1200);
let content=fs.readFileSync(dir+'/'+fs.readdirSync(dir)[0],'utf8');
if(!content.includes('QA Godot exception')||!content.includes('QA web exception'))throw Error('missing export');
console.log("PASS log export with synthetic Godot and browser messages")
}
if(mobile){
let rect=await (await p.$('#canvas')).boundingBox()
let tap=async(x,y)=>{await p.touchscreen.tap(rect.x+x*rect.width/720,rect.y+y*rect.height/1280);await sleep(2600)}
let snap=async n=>{let a=await p.screenshot({type:'jpeg',quality:75,encoding:'base64'});for(let chunk of a.match(/.{1,700}/g))console.log('pic'+n+'='+chunk)}
await sleep(1800);await p.keyboard.down("ArrowUp");await sleep(16000);await p.keyboard.up('ArrowUp');await sleep(3200);
await tap(360,1100);await tap(360,1140);await sleep(4500);await tap(88,80);await snap(1);await tap(478,1220);await snap(2);await tap(490,1070);await snap(3);await tap(360,1090);await tap(502,365);await snap(4);
}await p.close()}}finally{await b.close()}})()