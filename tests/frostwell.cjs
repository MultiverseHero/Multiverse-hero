const {chromium}=require('playwright')
const assert=require('node:assert/strict')
const fs=require('node:fs')
const html=fs.readFileSync('prototypes/frostwell.html','utf8')
assert(html.includes(fs.readFileSync('prototypes/staff-ailments.cjs','utf8').split('function check')[0]))
;(async()=>{
const browser=await chromium.launch({args:['--no-sandbox']})
try{
for(const [width,height] of [[390,844],[1280,720]]){
const p=await browser.newPage({viewport:{width,height},hasTouch:true})
const errors=[]
p.on('pageerror',e=>errors.push(e.message))
await p.goto(require('node:url').pathToFileURL(require('node:path').resolve('prototypes/frostwell.html')).href)
await p.tap('#start')
await p.waitForFunction(()=>t>=1440)
await p.tap('#start')
assert(await p.evaluate(()=>!running && focus.y===170.5 && ailmentsAt(focus,t).shocked && ailmentsAt(focus,t).frozen))
const shot=await p.locator('main').screenshot({path:'staff-'+width+'.jpg',type:'jpeg',quality:62})
console.log('SHOT'+width+'='+shot.toString('base64')+'ENDSHOT')
await p.tap('#restart')
await p.tap('#use')
await p.tap('#start')
await p.keyboard.down('ArrowRight')
await p.waitForFunction(()=>hero.x>205)
await p.keyboard.up('ArrowRight')
await p.tap('#start')
assert.deepEqual(await p.evaluate(()=>[false,true].map(v=>{reset();mode(v);running=true;while(running&&t<30000)step();return [t,hero.hp,mobs.every(m=>!m.hp)]})),[[12200,138,true],[12800,138,true]])
assert.deepEqual(errors,[])
await p.close()
}
}finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
