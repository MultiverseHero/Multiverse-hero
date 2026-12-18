from pathlib import Path
import base64,json
assets={p.name:base64.b64encode(p.read_bytes()).decode() for p in Path('.').iterdir() if p.suffix in ('.pck','.wasm','.js')}
boot="""<script>
if(navigator.serviceWorker) navigator.serviceWorker.getRegistration=()=>Promise.resolve(undefined);
const localFiles = {};
for(const [name,data] of Object.entries(ASSETS)){
 const bytes=Uint8Array.from(atob(data),c=>c.charCodeAt(0));
 const type=name.endsWith('.js')?'text/javascript':name.endsWith('.wasm')?'application/wasm':'application/octet-stream';
 localFiles[name]=name.includes("worklet")?"data:text/javascript;base64,"+data:URL.createObjectURL(new Blob([bytes],{type}));
}
const resolveFile=url=>localFiles[String(url).split('/').pop()]||url;
const nativeFetch=window.fetch.bind(window);
window.fetch=(url,opts)=>nativeFetch(resolveFile(url.url||url),opts);
if(window.Worklet){
 const add=Worklet.prototype.addModule;
 Worklet.prototype.addModule=function(url,opts){return add.call(this,resolveFile(url),opts)};
}
document.write('<script src="'+localFiles['index.js']+'"><'+'/script>');
</script>"""
Path('Play-V113.html').write_text(Path('index.html').read_text().replace('new Engine({','new Engine({args:["--audio-driver","Dummy"],').replace('<script src="index.js"></script>',boot.replace('ASSETS',json.dumps(assets))))
