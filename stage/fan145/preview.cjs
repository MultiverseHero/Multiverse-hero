const puppeteer=require('puppeteer-core'),fs=require('fs');
(async()=>{
 const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--enable-unsafe-swiftshader','--no-sandbox']});
 try{
 
 const p=await b.newPage(),wait=t=>new Promise(r=>setTimeout(r,t)),logs=[];
 p.on('console',m=>{logs.push(m.text());console.log(m.text().slice(0,140))});
 p.on('pageerror',e=>console.log('ERROR',e.message))
 const mobile=!!process.env.MOBILE;
 await p.setViewport(mobile?{width:390,height:844,isMobile:true,hasTouch:true}:{width:720,height:1280});
 await p.setRequestInterception(true);
 p.on("request",r=>{
 if(r.url().includes("practice.json"))return r.respond({status:200,contentType:'application/json',body:'{"version":"V145","pack":"test145.pck"}'});
 if(r.url().endsWith("test145.pck"))return r.respond({status:200,contentType:'application/octet-stream',body:fs.readFileSync('qa.pck')});
 r.continue()})
 const shot=async n=>{for(const line of (await p.screenshot({type:"jpeg",quality:93,encoding:"base64"})).match(/.{1,640}/g))console.log("SHOT"+n+"="+line)};
 const tap=async(x,y)=>{if(mobile)await p.touchscreen.tap(x*390/720,75.33+y*390/720);else await p.mouse.click(x,y);await wait(1100)};
 const until=async s=>{for(let i=0;i<110;i++){if(logs.some(l=>l.includes(s)))return;await wait(500)}throw Error(s)};
 await p.goto('https://multiversehero.github.io/Multiverse-hero/fan-trial/practice.html');
 await until('SANCTUARY_READY');await wait(1200);
 await p.keyboard.down("ArrowUp");await wait(5000);await p.keyboard.up("ArrowUp");
 for(let i=0;i<8;i++){await wait(1600);await tap(350,1095);await tap(350,1143);if(logs.some(x=>x.includes("BOND_COMPLETE")))break}
 await shot(1);
 await wait(1800);await shot(2)
 await p.keyboard.down("ArrowDown");await wait(1900);await p.keyboard.up("ArrowDown");await wait(1300);await shot(3);
 if(!logs.some(l=>l.includes("BOND_COMPLETE"))||logs.some(l=>l.includes('ERROR:')||l.includes("SCRIPT ERROR")))throw Error('runtime')
 console.log("PUBLIC_READY",await p.title())
 }finally{await b.close()}
})()