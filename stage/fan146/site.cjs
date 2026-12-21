const puppeteer=require('puppeteer-core'),fs=require('fs');
(async()=>{
 const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--enable-unsafe-swiftshader','--no-sandbox']});
 try{
 const main=await b.newPage()
 await main.setViewport({width:720,height:1280})
 let started=false,normal=false
 main.on('console',m=>{if(m.text().includes('SANCTUARY_READY'))started=true})
 main.on('response',r=>{if(r.url().endsWith('storm146.pck')&&r.ok())normal=true})
 await main.goto('https://multiversehero.github.io/Multiverse-hero/fan-trial/play.html')
 await main.waitForSelector('#loading',{hidden:true,timeout:90000})
 await new Promise(r=>setTimeout(r,2500))
 if(!started||!normal||!(await main.title()).includes('146'))throw Error('normal boot')
 console.log('PASS normal boot',await main.title())
 await main.evaluate(()=>localStorage.setItem('mvh.sanctuary.131','qa-isolation-marker'))
 await main.close()
 const p=await b.newPage(),wait=t=>new Promise(r=>setTimeout(r,t)),logs=[];
 p.on('console',m=>{logs.push(m.text());console.log(m.text().slice(0,140))});
 p.on('pageerror',e=>console.log('ERROR',e.message))
 const mobile=!!process.env.MOBILE;
 await p.setViewport(mobile?{width:390,height:844,isMobile:true,hasTouch:true}:{width:720,height:1280});
 if(!process.env.PUBLIC){
 await p.setRequestInterception(true);p.on('request',r=>{
 if(r.url().includes('release.json'))return r.respond({status:200,contentType:'application/json',body:'{"version":"V144","pack":"storm144.pck"}'});
 if(r.url().endsWith('storm144.pck'))return r.respond({status:200,contentType:'application/octet-stream',body:fs.readFileSync('sun.pck')});
 r.continue()})}
 const shot=async n=>{for(const line of (await p.screenshot({type:"jpeg",quality:85,encoding:"base64"})).match(/.{1,640}/g))console.log("SHOT"+n+"="+line)};
 const tap=async(x,y)=>{if(mobile)await p.touchscreen.tap(x*390/720,75.33+y*390/720);else await p.mouse.click(x,y);await wait(1100)};
 const until=async s=>{for(let i=0;i<110;i++){if(logs.some(l=>l.includes(s)))return;await wait(500)}throw Error(s)};
 await p.goto('https://multiversehero.github.io/Multiverse-hero/fan-trial/practice.html');
 await until('SANCTUARY_READY');await wait(1200);
 await p.keyboard.down("ArrowUp");await wait(5000);await p.keyboard.up("ArrowUp");
 await wait(8500)
 for(let i=0;i<5;i++){await tap(390,1095);await tap(390,1041)}
 await tap(124,277);await wait(1100);await shot(6);await tap(567,1090);await wait(1200);await shot(7);await tap(640,118);await tap(350,1140);await until('BOND_COMPLETE')
 await shot(1);
 await p.keyboard.down('ArrowLeft');await wait(430);await p.keyboard.up('ArrowLeft');await wait(1400);await shot(2)
 await tap(357,875);await wait(1800);await shot(3)
 if(!logs.some(x=>x.includes("DOJO_ENTER")))throw Error('portal missed')
 await tap(350,53);await p.keyboard.down('ArrowUp');await wait(600);await p.keyboard.up('ArrowUp');await wait(1400);await shot(4);
 await tap(90,52);await until('DOJO_RETURN');await wait(1000);await shot(5);
 if(logs.some(l=>l.includes('SCRIPT ERROR')||l.includes('ERROR:')))throw Error('runtime')
 if(!(await p.evaluate(()=>localStorage.getItem('mvh.sanctuary.131')==='qa-isolation-marker'&&!!localStorage.getItem('mvh.training.144'))))throw Error('storage')
 console.log("PUBLIC_READY",await p.title())
 }finally{await b.close()}
})()