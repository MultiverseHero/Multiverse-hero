const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const nodes=new Map(),ctx=new Proxy({}, {get:(o,k)=>k==='createRadialGradient'?()=>({addColorStop(){}}):()=>{},set:()=>true});
const node=id=>{if(!nodes.has(id))nodes.set(id,{style:{},clientWidth:390,clientHeight:600,getContext:()=>ctx,getBoundingClientRect:()=>({left:0,top:0}),setPointerCapture(){}});return nodes.get(id)};
const storage=new Map(),sandbox={document:{getElementById:node},devicePixelRatio:2,ResizeObserver:class{observe(){}},performance:{now:()=>0},requestAnimationFrame(){},localStorage:{getItem:k=>storage.get(k)||null,setItem:(k,v)=>storage.set(k,v)},console};
vm.createContext(sandbox);
const source=fs.readFileSync('index.html','utf8').split('<script>')[1].split('</script>')[0];
vm.runInContext(source,sandbox);
const run=s=>vm.runInContext(s,sandbox);
assert.equal(run('blades.length'),12);
assert.equal(run('damage(ws[1])'),10);
assert.equal(run('segmentHit(0,0,100,0,{x:50,y:10},16)'),true);
assert.equal(run('segmentHit(0,0,100,0,{x:50,y:20},16)'),false);
run("en=[];keys.d=true;for(let i=0;i<60;i++)update(1/60);keys.d=false");
assert.ok(run('p.x>1000'));
run("$('open').onclick();keys.s=true;for(let i=0;i<60;i++)update(1/60);keys.s=false");
assert.ok(run('p.y>1000'));assert.equal(node('bag').hidden,false);
run("for(let i=0;i<360;i++)update(1/60);draw();hud()");
assert.ok(storage.has('mvh03'));
run("en=[{x:p.x+100,y:p.y,hx:p.x+100,hy:p.y,hp:30,max:30,cd:0,resp:0}];active=1;for(let i=0;i<180;i++)update(1/60)");
assert.ok(run('en[0].hp<30||p.xp>0'));
console.log('PASS: initialization, damage, swept collision, movement, live inventory, save, combat and mocked rendering');

run(`
 active=1
 en=[{x:p.x+140,y:p.y,hx:p.x+140,hy:p.y,hp:1e5,max:1e5,cd:0,resp:0}]
 const launched=new Set()
 for(let i=0;i<850;i++){
  en[0].x=p.x+140
  update(1/60)
  for(const b of blades)if(b.state==='Outbound')launched.add(b.i)
 }
 en=[]
 for(let i=0;i<200;i++)update(1/60)
`)
assert.equal(run('launched.size'),12)
assert.ok(run("blades.every(b=>b.state==='Docked')"))
console.log('PASS all 12 individual blade slots launch, return and recover')
run(`
 W=300;H=260
 const dummy=(dx,dy)=>({x:p.x+dx,y:p.y+dy,hx:p.x+dx,hy:p.y+dy,hp:30,max:30,cd:0,resp:0})
 en=[dummy(155,0),dummy(0,-135),dummy(0,145)]
 cooldowns[1]=0;update(.016)
`)
assert.ok(run("blades.every(b=>b.state==='Docked')"))
assert.ok(run("en.every(e=>!canHit(1,e))"))
run('W=650;H=650;en=[dummy(175,0)];update(.016)')
assert.ok(run("blades.every(b=>b.state==='Docked')"))
run('en=[dummy(125,0)];update(.016);W=190;for(let i=0;i<20;i++)update(.016)')
assert.equal(run('en[0].hp'),30)
console.log('PASS fan range, screen edges and offscreen damage')

for(const width of [320,390,650]){
 run('W='+width+';H=600')
 for(const slot of [0,1]){
  assert.ok(run('inRange('+slot+',dummy(0,weaponRules['+slot+'].range))'))
  assert.ok(run('!inRange('+slot+',dummy(0,weaponRules['+slot+'].range+1))'))
 }
 assert.ok(run('canHit(1,dummy(0,160))&&!canHit(0,dummy(0,160))'))
}
console.log('PASS individual weapon radii independent of screen width')
assert.equal(run('damage({base:100,lv:1,add:.4,flat:10})'),150)
run('en=[];for(let i=0;i<180;i++)update(.016);en=[dummy(40,0),dummy(-40,0),dummy(0,85)];cooldowns[1]=0;update(.016)')
assert.ok(run('sweep.remaining>0&&en[0].hp<30&&en[1].hp<30&&en[2].hp===30'))
assert.ok(run("blades.every(b=>b.state==='Docked')"))
console.log('PASS hybrid sweep, outer exclusion, flat added last')
run('en=[];keys.a=true;for(let i=0;i<50;i++)update(1/60);keys.a=false')
assert.ok(run('Math.sin(motion.heading)>.99'))
run('for(let i=0;i<45;i++)update(1/60)')
assert.ok(run('motion.pace<.001&&fanBody.x>p.x'))
run('en=[dummy(-140,0)];let clearance=Infinity;for(let i=0;i<22;i++){update(1/60);clearance=Math.min(clearance,dist(fanBody,p))}')
assert.ok(run('fanBody.x<p.x-25&&Math.cos(fanBody.a)<-.95'))
console.log('PASS hero turn, stop and fan repositioning')
assert.ok(run('clearance>=31.99'))
run("en=[];p.y=1798;keys.s=true;for(let i=0;i<60;i++)update(1/60);keys.s=false")
assert.ok(run('p.y>1800&&en.length===0'))
run("loot=[{x:p.x,y:p.y,elite:true}];update(.01);changeGear('ember')")
assert.ok(run("p.ember&&p.suit==='ember'"))
run("p.lv=3;ws[0].lv=2;active=0;const oldMax=p.max;changeAtlas(1);changeRank(0,1);changeRank(0,1)")
assert.ok(run("p.max===oldMax+5&&ws[0].power===1&&!ws[1].power"))
run("changeAtlas(1);changeRank(0,-1)")
assert.ok(run("p.max===oldMax&&!ws[0].power"))
console.log('PASS expansion, elite loot, equip, point limits and reset')
run('en=[];p.x=2690;p.y=900;update(.016);p.x=2960;p.hp=0;update(.016)')
assert.ok(run('p.x===2700&&p.y===900&&(p.found&4)'))
run('for(let i=0;i<100;i++)update(.016);const still=guns[1].x;const wing=fanBody.spread;for(let i=0;i<90;i++)update(.016)')
assert.ok(run('Math.abs(still-guns[1].x)>0.5&&Math.abs(wing-fanBody.spread)>.005'))
console.log('PASS discovery, checkpoint respawn and idle movement')

run(`
 p.x=900;p.y=900;W=390;H=844
 en=[dummy(0,310),dummy(1200,0)]
 const sleeper=en[1],wanderer=en[0]
 for(let i=0;i<150;i++)update(1/60)
`)
assert.ok(run('dist(wanderer,{x:wanderer.hx,y:wanderer.hy})>2&&nearby.length===1&&sleeper.phase===undefined'))
run('wanderer.hp=17;p.x+=1200;update(.01);p.x-=1200;update(.01)')
assert.equal(run('wanderer.hp'),17)
run('hit(wanderer,ws[0],100);p.x+=1200;for(let i=0;i<800;i++)update(1/60);p.x-=1200;update(.01)')
assert.equal(run('wanderer.hp'),30)
console.log('PASS wandering, dormant AI, retained HP and distant respawn timer')

run('p.suit="warden";recalc();p.lv=20;ws[0].lv=15;active=0')
assert.equal(run('web.length'),217)
assert.ok(run('!changeAtlas(74)&&changeAtlas(73)&&changeAtlas(74)&&!changeAtlas(73)'))
assert.ok(run('ws.every(w=>speedOf(w)>w.asp)'))
assert.ok(run('changeAtlas(75)&&ws.every(w=>critOf(w)>w.crit)'))
assert.ok(run('!changeRank(3,1)'))
run('for(let i=0;i<5;i++)changeRank(0,1)')
assert.ok(run('changeRank(3,1)&&!changeRank(0,-1)&&ws[1].ranks.every(n=>!n)'))
console.log('PASS Atlas connectivity, global speed and crit, mastery gates and isolation')
run("changeGear('warden');p.atlas=[];p.lv=60;recalc()")
assert.ok(run('web.slice(1).every(n=>routeTo(n.id).length>0)'))
assert.ok(run('changeAtlas(73)&&changeAtlas(75)&&totals[3]===1&&totals[2]===2'))
run('p.atlas=[];recalc();for(const id of routeTo(stones[1]))changeAtlas(id)')
assert.ok(run('hasVow(1)&&ws.every(w=>speedOf(w)>w.asp)'))
console.log('PASS reachable branches, mixed Force and Precision route, keystone activation')
assert.ok(run('web.every((n,i)=>web.slice(i+1).every(q=>dist(n,q)>=50))'))
run('p.atlas=[];recalc();changeAtlas(1);changeAtlas(145);changeAtlas(73)')
assert.ok(run('totals[3]===2&&changeAtlas(73)&&totals[3]===0'))
run('p.items=[];p.lootIndex=0;p.dropProgress=0;recentDrops.clear();for(let i=0;i<4;i++)collectDrop({})')
assert.ok(run("p.items[0]===8&&recentDrops.get('0-Shard').count===4"))
run("recentDrops.get('0-Shard').until=-1;collectDrop({})")
assert.equal(run("recentDrops.get('0-Shard').count"),1)
assert.ok(run("dropOrder.concat(1).every(i=>Array.from({length:100},(_,j)=>droppedGear(i,j)).every(g=>g.level===1&&g.rank===1&&g.quality>=0&&g.quality<=70))"))
run("p.items=[8];p.worn={8:8};p.gear={};migrateGear();p.suit='warden';p.atlas=[];p.shards=500;p.cores=100;p.prisms=0;p.gear[8].quality=65;recalc()")
assert.ok(run("!upgrade(8,'rank')&&upgrade(8,'level')&&totals[6]===1.03"))
run("while(upgrade(8,'level')){}")
assert.ok(run("p.gear[8].level===10&&upgrade(8,'rank')&&upgrade(8,'quality')&&p.gear[8].quality===70&&!upgrade(8,'quality')"))
run("p.eliteCount=0;for(let i=0;i<9;i++)collectDrop({elite:true})")
assert.ok(run("p.prisms===3&&upgrade(8,'quality')&&p.gear[8].quality===75&&p.prisms===0"))
run("p.prisms=100;p.shards=200000;p.cores=500;while(upgrade(8,'quality')){};while(upgrade(8,'level')||upgrade(8,'rank')){}")
assert.ok(run("p.gear[8].level===200&&p.gear[8].rank===5&&p.gear[8].quality===100&&!upgrade(8,'level')&&!upgrade(8,'rank')"))
assert.ok(run("(()=>{const a={quality:45,rolls:{1:90,3:15}};normalizeGear(8,a);return a.quality===90&&!a.rolls})()"))
run("p.worn={};recalc()")
assert.ok(run("totals.every(x=>x===0)"))
assert.ok(run('origin.adj.length===3&&new Set(web.slice(1).map(n=>n.tier)).size===4'))
assert.ok(run("Array.from({length:100},(_,i)=>dropRank({elite:true},i/100)).filter(x=>x===3).length===5&&dropRank({},0)===2&&dropRank({boss:true},0)===4"))
run('p.atlas=[];p.worn={12:12};p.items.push(12);p.gear[12]=droppedGear(12,12);active=1;recalc()')
assert.ok(run('totals[6]===1&&totals[suffixType(12,1)]>0&&totals[suffixType(12,2)]===0'))
run('p.gear[12].rank=5;recalc()')
assert.ok(run('[1,2,3,4,5].every(r=>totals[suffixType(12,r)]>0&&quality(p.gear[12],r)<=70)'))
run('active=0;recalc()')
assert.ok(run('totals.every(v=>v===0)'))
run('p.atlas=routeTo(web.find(n=>n.i===13).id);recalc();bul=[];shoot(dummy(100,0),ws[0])')
assert.ok(run('bul.length===2&&reach()>62'))
const migrated=new Map([['mvh03',JSON.stringify({p:{lv:9,atlas:[1,11,31,32],items:[8],worn:{8:8},gear:{8:{quality:90,level:6,rank:4}},reserves:[{slot:8,g:{quality:65,level:1,rank:1}}]},active:0,ws:[{},{}]})]])
const old={...sandbox,localStorage:{getItem:k=>migrated.get(k),setItem:(k,v)=>migrated.set(k,v)}}
vm.createContext(old)
vm.runInContext(source,old)
assert.ok(vm.runInContext("p.legacy.count===4&&soulLeft()===4&&p.legacy.stats[3]===2&&p.gear[8].quality===90&&p.gear[8].level===6&&quality(p.reserves[0].g,1)<=70",old))
assert.ok(vm.runInContext("en.some(e=>e.boss)&&origin.adj.length===3",old))
assert.ok(vm.runInContext("hit(en.find(e=>e.boss),ws[0],9999);loot.at(-1).boss&&!loot.at(-1).elite&&loot.at(-1).gear.rank<=4",old))
console.log('PASS previous Atlas stats and upgraded gear, actual boss drop, 5 suffixes, weapon isolation')
assert.ok(run("dropRank({boss:true},.01999)===4&&dropRank({boss:true},.02)===3&&dropRank({boss:true},.52)===2"))
assert.equal(run("Array.from({length:10000},(_,i)=>dropRank({boss:true},i/10000)).filter(r=>r===4).length"),200)
run('p.atlas=[];p.lv=3;recalc();plan=[73,74,75]')
assert.ok(run('!commitPath()&&!p.atlas.length'))
run('plan=[75]')
assert.ok(run('!commitPath()&&!p.atlas.length'))
run('p.lv=30;p.worn={8:8};recalc();plan=[73,74,75];const oldDamage=damage(ws[0]),projection=measure(plan)')
assert.ok(run("damage(ws[0])===oldDamage&&!p.atlas.length&&commitPath()&&projection.Damage===damage(ws[0])&&projection['Crit %']===100*critOf(ws[0])&&projection['Attacks/s']===speedOf(ws[0])"))
run('ws[1].ranks[0]=2;resetMastery()')
assert.ok(run('spent(ws[1])===2&&spent(ws[0])===0&&p.atlas.length===3&&resetAtlas()&&soulLeft()===29&&p.worn[8]===8'))
run("active=1;const fanTest=ws[1];fanTest.ranks=[5,5,0,2,2,0,1,1,0];fanTest.cycles={};p.atlas=routeTo(web.find(n=>n.i===13).id);recalc();en=[dummy(135,0)];en[0].hp=en[0].max=100000;blades.forEach(b=>b.state='Docked');cooldowns[1]=0;update(.01)")
assert.ok(run("blades.filter(b=>b.state==='Outbound').length===2&&fanTest.cycles[7]===1"))
run("for(let j=0;j<3;j++){cooldowns[1]=0;update(.01)}")
assert.ok(run("fanTest.cycles[7]===0&&blades.filter(b=>b.echo).length===2&&returnDamage(fanTest,10,true)>returnDamage(fanTest,10,false)"))
run("for(let j=0;j<3;j++)slash(fanTest,en[0])")
assert.ok(run("!sweep.charged&&fanTest.cycles[6]===3&&fanTest.cycles[7]===0"))
assert.ok(run("slash(fanTest,en[0]);sweep.charged&&fanTest.cycles[6]===0&&sweepDamage(fanTest,true)>sweepDamage(fanTest)"))
run('resetMastery()')
assert.ok(run('!Object.keys(fanTest.cycles).length&&!chargeFan(fanTest,6)'))
run("p.worn={};p.setDrops={};p.ember=false;for(const i of setSlots){p.worn[i]=i;p.gear[i]={...droppedGear(i,10),set:nextPiece(i)}};recalc()")
assert.ok(run("pieces.cinder===4&&setPower.cinder===18&&!setPower.gale"))
run("const melee=sweepDamage(ws[1]),ranged=damage(ws[1]),gunsBase=damage(ws[0]);for(const i of [0,1])p.gear[i].set=nextPiece(i);recalc()")
assert.ok(run("setPower.gale===8&&setPower.cinder===8&&sweepDamage(ws[1])<melee&&damage(ws[1])>ranged&&damage(ws[0])>gunsBase"))
run("for(const i of [5,6])p.gear[i].set=nextPiece(i);recalc()")
assert.ok(run("setPower.gale===18&&!setPower.cinder&&gearName(p.gear[1])==='Gale Guard'"))
console.log('PASS fixed set identities, 4/4 and 2+2, melee and ranged isolation')
