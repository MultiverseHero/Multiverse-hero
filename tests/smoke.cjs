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
 en=[{x:p.x+220,y:p.y,hx:p.x+220,hy:p.y,hp:1e5,max:1e5,cd:0,resp:0}]
 const launched=new Set()
 for(let i=0;i<850;i++){
  update(1/60)
  for(const b of blades)if(b.state==='Outbound')launched.add(b.i)
 }
 en=[]
 for(let i=0;i<200;i++)update(1/60)
`)
assert.equal(run('launched.size'),12)
assert.ok(run("blades.every(b=>b.state==='Docked')"))
console.log('PASS all 12 individual blade slots launch, return and recover')
