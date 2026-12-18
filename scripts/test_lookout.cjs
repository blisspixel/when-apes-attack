// Offline test harness. No browser, camera access or installed packages.
const { test } = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const { join } = require("node:path");
const vm = require("node:vm");
const html = readFileSync(join(__dirname, "../game/lookout.html"), "utf8");
const code = html.split("<script>")[1].split("</script>")[0];

function game() {
  const elements = {}, events = {};
  const noop = () => {};
  const pixels = new Uint8ClampedArray(96*72*4);
  const context = new Proxy({
    createLinearGradient: () => ({addColorStop:noop}),
    getImageData: () => ({data:pixels})
  }, {get: (obj, key) => obj[key] || noop});
  const element = () => ({
    getContext: () => context, readyState: 2, play: async () => {},
    focus:noop, setPointerCapture:noop, clientWidth:100,
    getBoundingClientRect: () => ({left:0}),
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
    document:doc, navigator:{mediaDevices:media}, performance:{now:()=>0},
    matchMedia:()=>({matches:false}), addEventListener:on, requestAnimationFrame:noop
  });
  vm.runInContext(code,env,{filename:"lookout.js"});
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
