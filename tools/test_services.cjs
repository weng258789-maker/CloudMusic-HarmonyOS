const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const ts = require(process.env.CLOUD_TS_PATH || 'D:/DevEco Studio/tools/hvigor/hvigor/node_modules/typescript');
const root = path.resolve(__dirname, '..');
const log = { info() {}, error() {} };
let passed = 0;
function source(file, imports, globals = {}) {
  const code = ts.transpileModule(fs.readFileSync(path.join(root,file),'utf8'), { compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 } }).outputText;
  const context = { exports: {}, console, Date, ...globals, require(name) { if (!(name in imports)) throw Error('Unknown import '+name); return imports[name]; } };
  vm.runInNewContext(code,context,{filename:file}); return context.exports;
}
async function check(name, test) { await test(); ++passed; console.log('PASS '+name); }
async function flush() { await new Promise(resolve => setImmediate(resolve)); }
(async () => {
  const sockets = []; const timeouts = new Map(); const intervals = new Map(); let timerId=0;
  function makeSocket() {
    const handlers = {}; const socket = { handlers, sent: [], closed: false,
      on(name,callback) { handlers[name]=callback; }, off(name) { delete handlers[name]; },
      async connect(url,options) { this.url=url; this.options=options; },
      async send(text) { this.sent.push(JSON.parse(text)); }, async close() { this.closed=true; },
      emit(name,...args) { handlers[name]?.(...args); }
    }; sockets.push(socket); return socket;
  }
  const {CommentSocket} = source('features/player/src/main/ets/service/CommentSocket.ets', {
    '@kit.NetworkKit': { webSocket: { createWebSocket: makeSocket } },
    '@cloud/commons': { session: { apiBase:'https://class.example.test',token:'test-session'},Log:log }
  }, { setTimeout(fn,delay) { const id=++timerId; timeouts.set(id,{fn,delay}); return id; }, clearTimeout(id) { timeouts.delete(id); },
       setInterval(fn,delay) { const id=++timerId; intervals.set(id,{fn,delay}); return id; }, clearInterval(id) { intervals.delete(id); } });
  await check('socket subscribes after open and authenticates connection', async () => {
    const client = new CommentSocket(); client.connect(1); const ws=sockets.at(-1);
    assert.equal(ws.sent.length,0); assert.equal(ws.url,'wss://class.example.test/ws');
    assert.equal(ws.options.header.Authorization,'Bearer test-session'); ws.emit('open');
    assert.equal(ws.sent[0].topic,'comment.1'); assert.equal(ws.sent[1].topic,'lyric.1');
    assert.equal(intervals.size,1); client.close(); assert.equal(intervals.size,0);
  });
  await check('switching songs rejects old callbacks and other song messages', async () => {
    const client = new CommentSocket(); const received=[]; client.onComment=c=>received.push(c);
    client.connect(1); const old=sockets.at(-1); old.emit('open'); const stale=old.handlers.message;
    client.connect(2); const current=sockets.at(-1); current.emit('open');
    stale(null,JSON.stringify({type:'comment',data:{id:1,songId:1}}));
    current.emit('message',null,JSON.stringify({type:'comment',data:{id:2,songId:1}}));
    current.emit('message',null,JSON.stringify({type:'comment',data:{id:3,songId:2}}));
    assert.equal(received.length,1); assert.equal(received[0].id,3); assert.ok(old.closed); client.close();
  });
  await check('disconnect deduplicates reconnect and explicit close cancels timers', async () => {
    const client=new CommentSocket(); client.connect(3); const ws=sockets.at(-1); ws.emit('open');
    const oldClose=ws.handlers.close; ws.emit('error'); oldClose();
    assert.equal(timeouts.size,1); assert.equal([...timeouts.values()][0].delay,1000); assert.equal(intervals.size,0);
    client.close(); assert.equal(timeouts.size,0);
  });
  const store={current:null,queue:[],index:0,isPlaying:false,positionMs:0,durationMs:0,status:'idle',error:'',mode:0,favorites:[]};
  let engineCount=0, rawOpens=0, rawCloses=0; const engineEvents={};
  const engine={state:'idle',duration:48000,on(n,fn){engineEvents[n]=fn;},
    async reset(){this.state='idle';engineEvents.stateChange('idle');},
    set fdSrc(value){++rawOpens;this.state='initialized';engineEvents.stateChange('initialized');},
    async prepare(){this.state='prepared';engineEvents.stateChange('prepared');},
    async play(){this.state='playing';engineEvents.stateChange('playing');},
    async pause(){this.state='paused';engineEvents.stateChange('paused');},
    seek(time){engineEvents.seekDone(time);},async release(){this.state='released';engineEvents.stateChange('released');}
  };
  const av={on(){},async activate(){},async setAVMetadata(){},async setAVPlaybackState(){},async setLaunchAbility(){},async destroy(){}};
  const imports={
    '@kit.MediaKit':{media:{async createAVPlayer(){++engineCount;return engine;},SeekMode:{SEEK_CLOSEST:0}}},
    '@kit.AudioKit':{audio:{StreamUsage:{STREAM_USAGE_MUSIC:1},InterruptHint:{INTERRUPT_HINT_PAUSE:2,INTERRUPT_HINT_STOP:3}}},
    '@kit.AVSessionKit':{avSession:{async createAVSession(){return av;},PlaybackState:{PLAYBACK_STATE_PLAY:1,PLAYBACK_STATE_PAUSE:2}}},
    '@kit.BackgroundTasksKit':{backgroundTaskManager:{BackgroundMode:{AUDIO_PLAYBACK:1},async startBackgroundRunning(){},async stopBackgroundRunning(){}}},
    '@kit.AbilityKit':{wantAgent:{async getWantAgent(){return {};},OperationType:{START_ABILITY:1},WantAgentFlags:{UPDATE_PRESENT_FLAG:1}}},
    '../store/Stores':{playerStore:store},'../utils/Log':{Log:log},
    '../utils/AppContext':{AppContext:{context:{abilityInfo:{bundleName:'test'},resourceManager:{async getRawFd(){return {fd:1,offset:0,length:100};},async closeRawFd(){++rawCloses;}}},async saveFavorites(){}}}
  };
  const {PlayerService}=source('commons/src/main/ets/service/PlayerService.ets',imports);
  const songs=Array.from({length:10},(_,i)=>({id:i+1,title:'Song '+i,artist:'Original',playUrl:'demo'+i+'.wav',duration:48000}));
  await check('ten rapid source requests reuse one engine and retain the latest request', async () => {
    for(let i=0;i<10;i++) PlayerService.playQueue(songs,i);
    await flush(); assert.equal(engineCount,1); assert.equal(store.current.id,10); assert.equal(store.isPlaying,true, JSON.stringify({state:store.status,error:store.error,engine:engine.state})); assert.equal(rawOpens,1);
  });
  await check('play/pause, seek, circular previous and next stay coherent', async () => {
    PlayerService.pause(); await flush(); assert.equal(store.isPlaying,false);
    PlayerService.resume(); await flush(); assert.equal(store.isPlaying,true);
    PlayerService.seek(9000); assert.equal(store.positionMs,9000);
    PlayerService.next(); await flush(); assert.equal(store.current.id,1);
    PlayerService.previous(); await flush(); assert.equal(store.current.id,10); assert.equal(engineCount,1);
  });
  await check('bundled MP3 sources use the same player and remain seekable', async () => {
    PlayerService.playQueue([{...songs[0],id:1001,title:'Imported track',playUrl:'audio/track_1001.mp3'}]);
    await flush(); assert.equal(store.current.id,1001); assert.equal(store.isPlaying,true); assert.equal(engineCount,1);
    PlayerService.seek(12000); assert.equal(store.positionMs,12000);
    PlayerService.playQueue(songs,9); await flush();
  });
  await check('single-track completion loops and release closes all raw descriptors', async () => {
    PlayerService.cycleMode(); engineEvents.stateChange('completed'); await flush(); assert.equal(store.current.id,10);
    await PlayerService.release(); await flush(); assert.equal(rawCloses,rawOpens); assert.equal(store.current,null); assert.equal(store.isPlaying,false);
  });
  console.log(`${passed} service tests passed (platform adapters mocked; device validation remains required)`);
})().catch(error=>{console.error(error);process.exitCode=1;});
