// Offline test harness. No browser, camera access or installed packages.
const { test } = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const { join } = require("node:path");
const vm = require("node:vm");
const html = readFileSync(join(__dirname, "../game/lookout.html"), "utf8");
const code = html.split("<script>")[1].split("</script>")[0];

function game(initial="watch", storage=new Map()) {
  const elements = {}, events = {};
  const noop = () => {};
  const pixels = new Uint8ClampedArray(96*72*4);
  const context = new Proxy({
    createLinearGradient: () => ({addColorStop:noop}),
    createImageData:(w,h)=>({data:new Uint8ClampedArray(w*h*4)}),
    getImageData: () => ({data:pixels})
  }, {get: (obj, key) => obj[key] || noop});
  const element = () => ({
    getContext: () => context, readyState: 2, play: async () => {},
    focus:noop, setPointerCapture:noop, setAttribute:noop, clientWidth:100,clientHeight:100,
    getBoundingClientRect: () => ({left:0,top:0}),
  });
  const track = {stopped:false, stop(){this.stopped=true}};
  const stream = {getTracks:()=>[track], getVideoTracks:()=>[track]};
  const media = {getUserMedia: async opts => {
    media.request = opts;
    return stream;
  }};
  const on = (key, f) => events[key] = f;
  const doc = {
    createElement:element, getElementById:id=>elements[id] ||= element(),
    querySelector:element, addEventListener:on, hasFocus:()=>true
  };
  const env = vm.createContext({
    localStorage:{
      getItem:k=>storage.get(k),
      setItem:(k,v)=>storage.set(k,v)
    },
    document:doc, navigator:{mediaDevices:media}, performance:{now:()=>0},
    matchMedia:()=>({matches:false}), addEventListener:on, requestAnimationFrame:noop
  });
  vm.runInContext(code,env,{filename:"lookout.js"});
  elements[initial].onclick();
  return {run:s=>vm.runInContext(s,env), elements, events, track, stream, media, doc};
}

test("keyboard, pointer, combo, miss and time out without camera", () => {
  const {run,elements,events,media} = game();
  run("frame(0)");
  elements.play.onclick();
  const code=run("side>0?'KeyD':'KeyA'");
  events.keydown({code,preventDefault(){}});
  run("for(let i=1;i<36;i++) frame(i*16)");
  assert.equal(run("count"),1);
  events.keyup({code});
  run("scene.onpointerdown({clientX:2}); tick(.1)");
  assert.ok(run("pointer<0"));
  run("scene.onlostpointercapture(); for(let i=36;i<300;i++) frame(i*16)");
  assert.equal(run("missed"),1);
  run("remaining=.01;frame(5000)");
  assert.equal(run("mode"),"result");
  assert.equal(media.request,undefined);
  assert.match(html,/default-src 'none'/);
});

test("local calibration tracks mirrored shifts in both directions", () => {
  const {run} = game();
  run(`function pattern(dx) {
    const arr=new Uint8ClampedArray(96*72*4);
    for(let y=18;y<48;y++) for(let x=32;x<64;x++)
      arr[4*(96*y+x+dx)+1]=(x*x*13+y*31)%255;
    return arr;
  }`);
  assert.equal(run("offset(pattern(0),pattern(0))"),0);
  assert.equal(run("offset(pattern(0),pattern(-12))"),1);
  assert.equal(run("offset(pattern(0),pattern(12))"),-1);
});

for(const action of ["blur","pagehide","visibilitychange","unplug","stop","escape","finish"]) {
  test("video released on "+action, async () => {
    const {run,elements,events,media,doc,track}=game();
    await elements.camera.onclick();
    assert.equal(media.request.audio,false);
    assert.equal(run("mode"),"align");
    run("frame(1650);frame(1800)");
    assert.equal(run("mode"),"play");
    elements.reset.onclick();
    run("frame(2000)");
    doc.hidden=true;
    if(action==="unplug") track.onended();
    else if(action==="stop") elements.stop.onclick();
    else if(action==="escape") events.keydown({key:"Escape"});
    else if(action==="finish") run("remaining=.01;tick(.05)");
    else events[action]();
    assert.equal(track.stopped,true);
    assert.ok(run("!reference && !feed && !video.srcObject"));
  });
}

test("deny and cancel never leave video running",async () => {
  const {run,media,elements,stream,track}=game();
  media.getUserMedia=async()=>{throw Error()};
  await elements.camera.onclick();
  assert.equal(run("mode"),"idle");
  let allow;
  media.getUserMedia=()=>new Promise(resolve=>allow=resolve);
  const request=elements.camera.onclick();
  elements.stop.onclick();
  allow(stream);
  await request;
  assert.equal(track.stopped,true);
  assert.equal(run("mode"),"idle");
});

test("stream without video tracks fails closed", async () => {
  const stopped = [];
  const {run,elements,media} = game();
  media.getUserMedia = async () => ({
    getTracks: () => [{stop(){stopped.push(true)}}],
    getVideoTracks: () => []
  });
  await elements.camera.onclick();
  assert.equal(stopped.length, 1);
  assert.equal(run("mode"), "idle");
  assert.equal(run("feed"), null);
});

test("visit six sites with keys, collect four models and reload the album",()=>{
  const storage = new Map();
  const {run,elements,events,media}=game("world",storage);
  assert.equal(run("unlocked(0) && !unlocked(1)"),true);
  for(let i=0;i<6;i++){
    run("paint()");
    const code=run("sites[site][6]>0?'ArrowRight':'ArrowLeft'");
    events.keydown({code,preventDefault(){}});
    run("for(let j=0;j<20;j++)tick(.08);paint()");
    events.keyup({code});
    assert.equal(run("stamps()"),i+1);
    elements.next.onclick();
  }
  assert.equal(run("site"),0);
  assert.deepEqual([...storage.values()],["63"]);
  assert.equal(media.request,undefined);
  const album=game("collection",storage);
  for(let i=0;i<5;i++){
    album.run("tick(.05);paint()");
    assert.equal(album.run("unlocked(exhibit)"),i!==4);
    album.elements.next.onclick();
  }
  album.elements.prev.onclick();
  assert.equal(album.run("exhibit"),4);
});

test("three consecutive freight tags unlock the crown, no camera required",()=>{
  const {run,elements}=game();
  elements.play.onclick();
  for(let i=0;i<3;i++){
    run("pointer=side;for(let j=0;j<6;j++)tick(.09);pointer=0;for(let j=0;j<5;j++)tick(.09)");
    assert.equal(run("unlocked(4)"),i===2);
  }
  elements.collection.onclick();
  elements.prev.onclick();
  run("paint()");
  assert.equal(run("stamps()"),0);
});

test("drag to another stop, tap a pin, hold either edge and turn a model",()=>{
  const {run,events,elements}=game("world");
  run("frame(16); scene.onpointerdown({pointerId:1,clientX:26,clientY:14});scene.onpointermove({pointerId:1,clientX:13});scene.onlostpointercapture()");
  assert.equal(run("site"),1);
  run("paint();const moon=pins.find(p=>p.i===5);scene.onpointerdown({clientX:moon.x/11.52,clientY:moon.y/6.48})");
  assert.equal(run("site"),5);
  run("scene.onpointerdown({pointerId:1,clientX:2,clientY:24});for(let j=0;j<30;j++)tick(.08);scene.onlostpointercapture()");
  assert.equal(run("stamps()"),1);
  events.keydown({code:"KeyE"});
  assert.equal(run("site"),0);
  elements.collection.onclick();
  run("scene.onpointerdown({pointerId:2,clientX:50,clientY:40});scene.onpointermove({pointerId:2,clientX:92});scene.onlostpointercapture()");
  assert.ok(run("Math.abs(turn)>1"));
  events.blur();
  assert.equal(run("pointer || lean || hold"),0);
});

test("untrusted or blocked storage stays optional",()=>{
  const storage=new Map([["waa.lookout.v1","999"]]);
  const {run}=game("world",storage);
  assert.equal(run("finds"),0);
  const disabled=game("world",{get(){throw Error()},set(){throw Error()}});
  disabled.run("award(1);award(1);paint()");
  assert.equal(disabled.run("finds"),1);
  assert.match(disabled.elements.storage.textContent,/tab/);
});

test("changing rooms cancels pending permission and releases an active stream",async()=>{
  const {elements,track,run}=game("world");
  await elements.camera.onclick();
  run("frame(1700)");
  assert.equal(run("mode"),"explore");
  elements.collection.onclick();
  assert.ok(track.stopped && run("!feed && !reference"));
  const pending=game("collection");
  let allow;
  pending.media.getUserMedia=()=>new Promise(resolve=>allow=resolve);
  const request=pending.elements.camera.onclick();
  pending.elements.world.onclick();
  allow(pending.stream);
  await request;
  assert.ok(pending.track.stopped && pending.run("!feed"));
});

test("viewer session times out even during alignment",async()=>{
  const {elements,track,run}=game("world");
  await elements.camera.onclick();
  run("frame(12);frame(90001)");
  assert.ok(track.stopped && run("mode==='idle' && !feed"));
});

test("near geometry hides distant faces in either drawing order",()=>{
  const {run}=game("collection");
  run(`const paintFace=(d,c)=>triangle([0,0,d],[8,0,d],[0,8,d],c);
       paintFace(2,0xfe4321);paintFace(1,0x113355)`);
  assert.deepEqual(Array.from(run("surface.data.slice(0,4)")),[254,67,33,255]);
  run("paintFace(3,0x113355)");
  assert.deepEqual(Array.from(run("surface.data.slice(0,4)")),[17,51,85,255]);
});

test("narrow screens use readable postcard text and return to full width in Freight Watch",()=>{
  const {run,elements}=game("world");
  run("narrow.matches=true;paint()");
  assert.equal(run("scene.width"),682);
  assert.match(elements.post.textContent,/Monkey Jungle.*336.*Hold left/);
  elements.watch.onclick();
  run("paint()");
  assert.ok(elements.post.hidden && run("scene.width===1152"));
});
