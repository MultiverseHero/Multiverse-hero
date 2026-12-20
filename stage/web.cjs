const puppeteer=require('puppeteer-core'),fs=require("fs"), assert=require("assert");
(async()=>{
 const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--enable-unsafe-swiftshader','--no-sandbox']});
 try{
 const wait=ms=>new Promise(r=>setTimeout(r,ms)),errors=[];
 const addr='https://multiversehero.github.io/Multiverse-hero/fan-trial/play.html';
 const make=async(phone,legacy=false)=>{
 const ctx=await b.createBrowserContext(),p=await ctx.newPage();
 await p.setCacheEnabled(false);p.setDefaultTimeout(12000);p.setDefaultNavigationTimeout(30000);
 await p.setViewport(phone?{width:390,height:844,isMobile:true,hasTouch:true}:{width:720,height:1280});
 await p.evaluateOnNewDocument(raw=>{
 const key='mvh.sanctuary.131';
 if(localStorage.getItem(key)==null)localStorage.setItem(key,raw);
 },fs.readFileSync('/tmp/'+(phone?'phone':'desktop')).toString('base64'));
 await p.setRequestInterception(true);
 p.on('request',r=>{
 const url=r.url().split('?')[0];
 if(url.endsWith('play.html'))return r.respond({status:200,contentType:'text/html',body:fs.readFileSync('play139.html','utf8').split('<script src="index.js">')[0]});
 if(url.endsWith('release.json'))return r.respond({status:200,contentType:'application/json',body:'{"version":"V139","pack":"gear139.pck"}'});
 if(url.endsWith('gear139.pck'))return r.respond({status:200,contentType:'application/octet-stream',body:fs.readFileSync('sun.pck')});
 r.continue();
 });
 p.on('console',m=>{if(/SCRIPT ERROR|ERROR:|READY/.test(m.text())){console.log(m.text().slice(0,300));if(!m.text().includes('READY'))errors.push(m.text())}});
 p.on('pageerror',e=>{console.log('ERROR',e);errors.push(e.message)});
 await p.goto(addr,{waitUntil:"domcontentloaded"});await ready(p);
 return p;
 };
 const ready=async p=>p.waitForSelector("#files")
 const raw=p=>p.evaluate(()=>localStorage.getItem('mvh.sanctuary.131'));
 const tap=async(p,x,y)=>{const box=await p.$eval('#canvas',c=>c.getBoundingClientRect().toJSON());await p.mouse.click(box.x+x*box.width/720,box.y+y*box.height/1280,{delay:300});await wait(1400)};
 const shot=async(p,i)=>{for(const line of (await p.screenshot({type:'jpeg',quality:73,encoding:'base64'})).match(/.{1,640}/g))console.log('SHOT'+i+'='+line)};
 const backup=async(p,dir)=>{

 const val=await raw(p);
 console.log('CHECK saved',atob(val).slice(0,480));
 await p.click('#files');await wait(500);
 console.log("CHECK local",await p.$eval('#here',e=>e.textContent));
 await shot(p,dir);
 fs.mkdirSync('/tmp/save'+dir,{recursive:true});
 const c=await p.createCDPSession();await c.send('Page.setDownloadBehavior',{behavior:'allow',downloadPath:'/tmp/save'+dir});await p.click('#export');await wait(1200);
 const path='/tmp/save'+dir+'/'+fs.readdirSync('/tmp/save'+dir)[0];
 assert.equal(JSON.parse(fs.readFileSync(path)).payload,val);
 return {path,val}
 };
 const a=await make(false),one=await backup(a,1);
 const z=await make(true),two=await backup(z,2);
 assert.notEqual(one.val,two.val);
 async function transfer(p,from,before){
 await p.bringToFront(); const choose=async path=>{await(await p.$('#pick')).uploadFile(path);await wait(500)};
 fs.writeFileSync('/tmp/bad.json','{}');await choose('/tmp/bad.json');assert(await p.$eval('#replace',e=>e.hidden));assert.equal(await raw(p),before.val);
 await choose(from.path);console.log("CHECK preview",await p.$eval('#incoming',e=>e.textContent),await p.$eval('#warning',e=>e.textContent));
 await p.waitForSelector('#replace',{visible:true,timeout:3000});
 await p.click('#closeVault');assert.equal(await raw(p),before.val);
 await p.click('#files');await choose(from.path);
 await Promise.all([p.waitForNavigation(),p.click('#replace')]);await ready(p);
 assert.equal(await raw(p),from.val);assert.equal(await p.evaluate(()=>localStorage.getItem('mvh.sanctuary.131.previous')),before.val);

 assert.equal(atob(await raw(p)),atob(from.val));
 fs.writeFileSync('/tmp/to'+p.viewport().width,Buffer.from(await raw(p),'base64'));console.log("PASS transfer",p.viewport().width);
 }
 await transfer(z,one,two);await transfer(a,two,one);

 assert(!errors.length);
 console.log('PASS web')
 }finally{await b.close()}
})()
