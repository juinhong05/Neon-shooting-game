/* Lifecycle regression checks; the fake SDK is test-only, never packaged. */
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const source=fs.readFileSync(__dirname+'/y8-init.js','utf8');
function setup(mode,alreadyLoaded=false){
 const events=[],listeners={},calls=[];let config,adConfig,options,initCount=0;
 const sdk={onAuth(){},init(a,b){config=a;adConfig=b;initCount++;b.onReady();},showAd(o){
  calls.push(o.type);options=o;
  if(mode==='throw')throw Error('network');
  if(mode==='reject')return Promise.reject(Error('network'));
  if(mode==='capped'){o.adBreakDone({breakStatus:'frequencyCapped'});return Promise.resolve()}
  if(mode==='blocked')return new Promise(()=>{});
  o.beforeAd();return Promise.resolve();
 }};
 const window={SIXFOLD_Y8_CONFIG:{appId:'application',gameId:'292983',ads:true},
  sixfoldPlatform:{callback:e=>events.push(e)},addEventListener:(e,f)=>listeners[e]=f,setTimeout(){},
  y8:{sdk:()=>sdk,emitReadyEvent:()=>listeners['y8sdk.ready']?.()}};
 if(!alreadyLoaded)delete window.y8;
 vm.runInNewContext(source,{window,console,document:{addEventListener(){},pointerLockElement:null}});
 function ready(){window.y8={sdk:()=>sdk};listeners['y8sdk.ready']?.()}
 return {window,events,calls,ready,get config(){return config},get adConfig(){return adConfig},
  get options(){return options},get initCount(){return initCount}};
}
(async()=>{
 for(const already of [false,true]){
  const t=setup('capped',already);if(!already)t.ready();t.ready();
  assert.equal(t.initCount,1);assert.equal(t.adConfig.gameId,'292983');
  assert.equal(t.window.sixfoldY8.adsReady,true);
  t.window.sixfoldY8.requestInterstitial('start');await new Promise(r=>setImmediate(r));
  assert.deepEqual(t.events,[]);assert.equal(t.window.sixfoldY8.pending,false);
 }
 for(const mode of ['throw','reject','blocked']){
  const t=setup(mode);t.ready();t.window.sixfoldY8.requestInterstitial('next');
  await new Promise(r=>setImmediate(r));assert.deepEqual(t.events,[]);
 }
 const t=setup('show');t.ready();
 t.window.sixfoldY8.requestInterstitial('start');
 await new Promise(r=>setImmediate(r));
 t.window.sixfoldY8.requestInterstitial('next');
 assert.deepEqual(t.calls,['start']);assert.deepEqual(t.events,['ad_started']);
 t.options.afterAd();t.options.adBreakDone({breakStatus:'viewed'});
 assert.deepEqual(t.events,['ad_started','ad_finished']);
 assert.equal(t.window.sixfoldY8.adActive,false);
 assert.equal(t.window.sixfoldY8.lastBreak,'viewed');
 const absent=setup('show');absent.window.sixfoldY8.requestInterstitial('start');
 assert.deepEqual(absent.calls,[]);assert.deepEqual(absent.events,[]);
 console.log('Y8 lifecycle checks passed: early/late SDK, initialize once, Game ID, capped, throw, reject, blocked, shown, duplicate callbacks/requests, missing SDK.');
})().catch(error=>{console.error(error);process.exitCode=1});
