const {chromium}=require('playwright');const assert=require('node:assert/strict');const path=require('node:path');
(async()=>{const browser=await chromium.launch({headless:true});try{const page=await browser.newPage({viewport:{width:390,height:844},deviceScaleFactor:2,isMobile:true,hasTouch:true});const errors=[];page.on('pageerror',e=>errors.push(e.message));
await page.goto('file://'+path.resolve('index.html'));
async function preview(label,clip){
 const jpg=await page.screenshot({type:'jpeg',quality:45,scale:'css',clip})
 console.log('VIEW'+label+'='+jpg.toString('base64')+';')
}
await preview('START',{x:15,y:215,width:360,height:415})
assert.equal(await page.evaluate(()=>localStorage.getItem('mvh03')),null)
await page.locator('#startFan').click()
await page.waitForFunction(()=>document.querySelector('#hp').textContent.includes('HP'));
assert.equal(await page.evaluate(()=>blades.length),12);
const counts=await page.evaluate(()=>[nearby.length,en.length])
console.log('PASS active enemies '+counts.join('/'))
assert.ok(counts[0]>0&&counts[0]<counts[1])
assert.ok(await page.evaluate(()=>!!render3D));
await page.evaluate(()=>{en=[];fx=[];blades.forEach(b=>b.state='Docked');fanBody.a=0;hud();draw()});
await page.screenshot({path:'fan-docked.png'});const before=await page.evaluate(()=>p.x);const box=await page.locator('#c').boundingBox();
await page.mouse.move(box.x+100,box.y+100);
await page.mouse.down();
await page.mouse.move(box.x+150,box.y+100);
await page.waitForFunction(x=>p.x>x+25,before);
await page.mouse.up();
assert.ok(await page.evaluate(()=>Math.sin(motion.heading)<-.9));
assert.ok(await page.evaluate(()=>p.x)>before+20);
await page.locator('#open').click();
assert.ok(await page.locator('#bag').isVisible());
await page.evaluate(()=>{en=[{x:p.x+100,y:p.y+110,hx:p.x+100,hy:p.y+110,hp:30,max:30,cd:0,resp:0}];active=1});
await page.waitForFunction(()=>{
 if(!blades.some(b=>b.state==='Outbound'&&b.travel>85))return false
 window.resumeSimulation=update
 update=()=>{}
 hud()
 return true
})
await page.locator('#close').click()
await page.screenshot({path:'fan-flight.png'})
assert.ok(await page.locator('#dock').isVisible()&&await page.locator('#orb').isVisible())
await page.evaluate(()=>{update=window.resumeSimulation})
await page.waitForFunction(()=>en[0].hp<30);
assert.ok(await page.evaluate(()=>en[0].hp<30||p.xp>0));
await page.evaluate(()=>{en=[]})
await page.locator('#pistol').click();
assert.equal(await page.evaluate(()=>active),0);
await page.evaluate(()=>{en=[];p.shards=73;p.cores=4;p.lv=5;p.xp=41;ws[1].lv=3;ws[1].xp=19;ws[0].xp=23;save=5.1})
await page.waitForFunction(()=>JSON.parse(localStorage.getItem('mvh03'))?.p.shards===73)
await page.reload()
await page.waitForFunction(()=>document.querySelector('#hp').textContent.includes('HP'))
assert.deepEqual(await page.evaluate(()=>[active,p.shards,p.cores,p.lv,p.xp,ws[0].xp,ws[1].lv,ws[1].xp]),[0,73,4,5,41,23,3,19])
;
assert.ok(await page.evaluate(()=>localStorage.getItem('mvh03')));
const desktop=await browser.newPage({viewport:{width:1280,height:800},isMobile:false,deviceScaleFactor:1})
desktop.on('pageerror',e=>errors.push(e.message))
await desktop.addInitScript(()=>{const get=HTMLCanvasElement.prototype.getContext;HTMLCanvasElement.prototype.getContext=function(type,...args){return type==='webgl'?null:get.call(this,type,...args)}})
await desktop.goto('file://'+path.resolve('index.html'))
await desktop.locator('#startFan').click()
await desktop.waitForFunction(()=>document.querySelector('#hp').textContent.includes('HP'))
assert.ok(await desktop.evaluate(()=>!!render3D&&!!world.getContext('2d')))
await desktop.evaluate(()=>{en=[-1,1].map(a=>({x:p.x+a*42,y:p.y,hx:p.x+a*42,hy:p.y,hp:30,max:30,cd:0,resp:0}));cooldowns[1]=0;update(.01);update(.113);update=()=>{};draw();hud()})
assert.ok(await desktop.evaluate(()=>sweep.remaining>0&&en.every(e=>e.hp<30)))
const shots=[]
async function capture(){
 await page.evaluate(()=>{draw();hud()})
 shots.push((await page.screenshot({scale:'css'})).toString('base64'))
}
await page.evaluate(()=>{en=[];p.lv=10;p.xp=555;p.need=608;p.max=190;p.hp=54;ws[0].lv=10;ws[0].xp=118;ws[0].need=238;hud()})
await page.locator('#orb').click()
assert.ok(await page.locator('#pl').isVisible())
assert.ok(await page.evaluate(()=>$('bag').hidden&&$('detail').getBoundingClientRect().bottom<$('orb').getBoundingClientRect().top))
await preview('ORB',{x:0,y:580,width:390,height:264})
await page.locator('#orb').click()
await page.locator('#skills').click()
assert.ok(await page.evaluate(()=>$('bag').offsetHeight/H<.87))
assert.equal(await page.locator('[data-path]').count(),3)
await preview('GUIDE',{x:0,y:0,width:390,height:844})
await page.locator('[data-path="31"]').click()
await page.locator('#learn').click()
await page.locator('#remove').click()
assert.ok(await page.evaluate(()=>p.atlas.length===0))
await page.locator('[data-path="1"]').click()
await page.locator('#learn').click()
await page.locator('[data-path="31"]').click()
await page.locator('#learn').click()
await page.locator('[data-path="11"]').click()
await page.locator('#learn').click()
assert.ok(await page.evaluate(()=>!$('viewport').hidden&&p.atlas.length===3&&totals[3]===2))
await page.locator('#remove').click()
await page.locator('[data-node="31"]').tap()
await page.locator('#remove').click()
await page.locator('[data-node="1"]').tap()
await page.locator('#remove').click()
assert.ok(await page.evaluate(()=>!p.atlas.length&&totals[3]===0))
await page.locator('#mode').click()
await page.locator('#mode').click()
await preview('ATLAS',{x:0,y:0,width:390,height:844})
await page.locator('#learn').click()
await page.locator('[data-node="11"]').tap()
assert.equal(await page.evaluate(()=>selected),11)
await page.locator('#learn').click()
assert.ok(await page.evaluate(()=>ws.every(w=>speedOf(w)>w.asp)))
await page.locator('#remove').click()
const bounds=await page.locator('#viewport').boundingBox()
await page.mouse.move(bounds.x+50,bounds.y+80)
await page.mouse.down()
await page.mouse.move(bounds.x+105,bounds.y+110)
await page.mouse.up()
assert.ok(await page.evaluate(()=>panX>40&&panY>20))
await page.locator('#plus').click()
assert.ok(await page.evaluate(()=>scale>1))
await page.locator('#masterTab').click()
assert.ok(await page.locator('#tree').isHidden()&&await page.locator('#mastery').isVisible())
await page.locator('#mLearn').click()
await preview('TALENTS',{x:0,y:0,width:390,height:844})
assert.ok(await page.evaluate(()=>p.max===195&&ws[0].power===1))
await capture()
await page.locator('#mClose').click()
await page.locator('#open').click()
assert.ok(await page.locator('#armor').isDisabled())
assert.equal(await page.locator('#body').count(),0)
assert.equal(await page.locator('[data-slot]').count(),12)
assert.ok(await page.locator('#dock').isVisible())
await preview('EQUIP',{x:0,y:0,width:390,height:844})
await page.locator('[data-slot="8"]').click()
assert.ok(await page.locator('#itemAction').isDisabled())
await page.locator('#close').click()
await page.evaluate(()=>{p.dropProgress=0;recentDrops.clear();collectDrop({})})
await page.waitForTimeout(3000)
await page.evaluate(()=>{for(let i=0;i<3;i++)collectDrop({})})
assert.equal(await page.locator('#drops div').count(),2)
assert.ok((await page.locator('#drops').innerText()).includes('4 × Shards'))
await preview('LOOT',{x:0,y:0,width:390,height:410})
await page.locator('#open').click()
await page.locator('[data-slot="8"]').click()
await page.locator('#itemAction').click()
assert.ok(await page.evaluate(()=>p.worn[8]===8&&p.shards===77))
await page.locator('[data-slot="1"]').click()
await capture()
await page.locator('#close').click()
await page.evaluate(()=>{
 p.y=2070;loot=[{x:p.x,y:p.y,elite:true}];update(.01)
 en=[-1,1].map(side=>({x:p.x+side*100,y:p.y+45,hx:p.x+side*100,hy:p.y+45,hp:90,max:90,cd:0,resp:0}))
 cooldowns[0]=0;nextGun=0;update(.01);update=()=>{}
})
assert.ok(await page.evaluate(()=>guns[0].kick===1&&bul.length>0&&p.ember))
await capture()
await page.evaluate(()=>{time+=2;hud()})
await page.locator('#open').click()
await page.locator('#ember').click()
await page.locator('#close').click()
await capture()
await page.reload()
await page.waitForFunction(()=>document.querySelector('#hp').textContent.includes('HP'))
assert.ok(await page.evaluate(()=>p.suit==='ember'&&p.vital===1&&ws[0].power===1&&p.y>=1800))
await page.evaluate(()=>{en=[]})
await page.setViewportSize({width:320,height:568})
await page.locator('#open').click()
await preview('SMALL',{x:0,y:0,width:320,height:568})
assert.ok(await page.evaluate(()=>{const box=id=>document.querySelector('[data-slot="'+id+'"]').getBoundingClientRect();return box(10).right<=box(11).left&&$('dock').getBoundingClientRect().top>=$('bag').getBoundingClientRect().bottom}))
await page.locator('#close').click()
await page.locator('#skills').click()
await page.locator('#masterTab').click()
assert.ok(await page.evaluate(()=>$('mastery').scrollWidth<=$('mastery').clientWidth+1))
await page.locator('#mClose').click()
await page.locator('#map').click()
await page.evaluate(()=>{en=[];p.x=2700;p.y=900;update(.016);hud()})
await page.waitForFunction(()=>p.found&4)
assert.ok(await page.evaluate(()=>$('travel').hidden===false&&document.documentElement.scrollWidth===320&&$('site1').getBoundingClientRect().bottom<$('bag').getBoundingClientRect().bottom&&$('site2').getBoundingClientRect().bottom<$('here').getBoundingClientRect().top))
await capture()
await page.locator('#close').click()
await page.evaluate(()=>{p.x=4500;update(.016);onpagehide()})
await capture()
await page.reload()
await page.waitForFunction(()=>document.querySelector('#hp').textContent.includes('HP'))
assert.ok(await page.evaluate(()=>p.x===4500&&(p.found&12)===12))
await page.locator('#dev').click()
await page.locator('#cancel').click()
await page.locator('#dev').click()
await page.locator('#restart').click()
await page.locator('#startPistol').click()
assert.ok(await page.evaluate(()=>testing&&active===0&&p.lv===1&&p.shards===0))
await page.locator('#dev').click()
await page.locator('#restart').click()
await page.locator('#startFan').click()
assert.ok(await page.evaluate(()=>testing&&active===1&&p.lv===1))
await page.locator('#dev').click()
await page.locator('#restore').click()
await page.waitForFunction(()=>!testing&&started&&p.lv===10)
assert.ok(await page.evaluate(()=>p.suit==='ember'&&p.vital===1&&ws[0].power===1))
const review=await browser.newPage({viewport:{width:2200,height:844}})
await review.setContent('<body style="margin:0">'+shots.map(src=>'<img src="data:image/png;base64,'+src+'">').join(''))
await review.screenshot({path:'browser-test.png'})

assert.deepEqual(errors,[]);console.log('PASS real Chromium: rendering, pointer movement, live inventory combat, weapon switch, save, no uncaught errors');}finally{await browser.close()}})().catch(e=>{console.error(e);process.exit(1)});


