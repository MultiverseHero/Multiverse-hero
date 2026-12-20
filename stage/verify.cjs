const puppeteer=require('puppeteer-core');
(async()=>{
 const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--enable-unsafe-swiftshader','--no-sandbox']});
 try {
   const p=await b.newPage();
   await p.setCacheEnabled(false);
   await p.setRequestInterception(true);
   p.on('request',r=>{
 if(r.url().includes("play.html"))return r.respond({status:200,contentType:'text/html',body:require("fs").readFileSync('../../stage/hot.html')});
 if(r.url().includes('release.json'))return r.respond({status:200,contentType:'application/json',body:'{"version":"V141","pack":"gear141.pck"}'});
 if(r.url().endsWith('gear141.pck'))return r.respond({status:200,contentType:'application/octet-stream',body:require("fs").readFileSync("sun.pck")});
 r.continue()});
   await p.evaluateOnNewDocument(()=>{if(!localStorage.getItem('mvh.sanctuary.131'))localStorage.setItem('mvh.sanctuary.131',btoa('[bond]\nchosen=true\nhunt=true\n[fan]\nmelee=true\nlevel=60\nsignature=true\nxp=13\n[gear]\n3=0\n1=64\n[tier]\n1=2\n[worn]\n1=true\n3=true\n[bag]\nshards=23\nspares=[[4,62,1,0,0,0,1,3],[7,35,1,0,0,0,0,2],[11,45,1,0,0,0,0,1],[6,70,2,7,2,0,1,2],[10,12,1,0,0,0,0,1]]\n'))});
   await p.setViewport({width:720,height:1280});
   let ready=false, pack=false, errors=[];
   p.on('console',m=>{const s=m.text().slice(0,240); console.log(s);if(s.includes('SANCTUARY_READY'))ready=true;if(/SCRIPT ERROR|ERROR:/.test(s))errors.push(s)});
   p.on('pageerror',e=>errors.push(e.message));
   p.on('response',r=>{console.log(r.status(),r.url());if(r.ok()&&r.url().endsWith('gear141.pck'))pack=true});
   const waitRelease=async()=>{for(let k=0;k<12&&!pack;k++)await new Promise(r=>setTimeout(r,300))};
   const url='https://multiversehero.github.io/Multiverse-hero/fan-trial/play.html';
   for(let i=0;i<15;i++){
    const response=await p.goto(url);
    if(response.ok()){await waitRelease();if(pack)break;}
    await new Promise(r=>setTimeout(r,5000));
   }
   await p.waitForSelector('#loading',{hidden:true,timeout:50000});
   await p.waitForSelector('canvas',{visible:true});
   const wait=ms=>new Promise(r=>setTimeout(r,ms));
   async function shot(i){
    const data=await p.screenshot({type:'jpeg',quality:80,encoding:'base64'});
    for(const line of data.match(/.{1,640}/g))console.log('SHOT'+i+'='+line);
   }
   const click=async(x,y)=>{await p.mouse.click(x,y,{delay:280});await wait(1800)};
   await wait(2000);
   for(let n=0;n<40&&!ready;n++)await wait(500);

   await click(630,1220); await shot(1);
   await click(200,940);
   await click(520,1220);await shot(2);
   await click(142,860);await shot(3);
   const raw=await p.evaluate(()=>atob(localStorage.getItem('mvh.sanctuary.131')));
   if(!raw.includes('node3=2'))throw Error('no skill change');
   console.log("PASS browser");
   if(!(await p.title()).includes('V141')||!ready||!pack||errors.length)throw Error(JSON.stringify({ready,pack,errors}));
   console.log('PUBLIC_READY',p.url());
 }finally{await b.close()}
})()