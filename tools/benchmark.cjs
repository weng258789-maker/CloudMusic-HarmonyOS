// Reproducible host-side measurements; these are not DevEco Profiler device results.
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const ts = require(process.env.CLOUD_TS_PATH || 'D:/DevEco Studio/tools/hvigor/hvigor/node_modules/typescript');
const root = path.resolve(__dirname, '..');
function load(file, globals={}) {
  const text=fs.readFileSync(path.join(root,file),'utf8');
  const code=ts.transpileModule(text,{compilerOptions:{module:ts.ModuleKind.CommonJS,target:ts.ScriptTarget.ES2020}}).outputText;
  const context={exports:{},...globals};vm.runInNewContext(code,context);return context.exports;
}
const {LrcParser}=load('commons/src/main/ets/utils/LrcParser.ets');
const lines=Array.from({length:2000},(_,i)=>({timeMs:i*3000,text:'line '+i}));
function linear(ms){let answer=-1;for(let i=0;i<lines.length;i++){if(lines[i].timeMs>ms)break;answer=i;}return answer;}
const rounds=100000;
function measure(fn){let checksum=0;const start=performance.now();for(let i=0;i<rounds;i++)checksum+=fn((i*7919)%6000000);return {ms:Number((performance.now()-start).toFixed(3)),checksum};}
measure(linear);measure(ms=>LrcParser.indexAt(lines,ms));
const before=measure(linear),after=measure(ms=>LrcParser.indexAt(lines,ms));assert.equal(before.checksum,after.checksum);
let now=0,id=0;const timers=new Map();
const {Debouncer}=load('commons/src/main/ets/utils/Debouncer.ets',{
  setTimeout(fn,delay){const key=++id;timers.set(key,{fn,due:now+delay});return key;},clearTimeout(key){timers.delete(key);}
});
function advance(time){now=time;for(const [key,timer] of [...timers]){if(timer.due<=now){timers.delete(key);timer.fn();}}}
let requests=0;const debounce=new Debouncer(300);
for(let i=0;i<8;i++){advance(i*60);debounce.schedule(()=>requests++);}
advance(719);assert.equal(requests,0);advance(720);assert.equal(requests,1);
debounce.schedule(()=>requests++);debounce.cancel();advance(1200);assert.equal(requests,1);
const result={kind:'host-only; not device profiler',node:process.version,lyricLookup:{lines:2000,queries:rounds,linearMs:before.ms,binaryMs:after.ms,equalResults:true},searchDebounce:{inputs:8,intervalMs:60,delayMs:300,beforeRequests:8,afterRequests:requests,cancelVerified:true}};
fs.mkdirSync(path.join(root,'docs'),{recursive:true});fs.writeFileSync(path.join(root,'docs','host-benchmark.json'),JSON.stringify(result,null,2)+'\n');console.log(JSON.stringify(result,null,2));
