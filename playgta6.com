
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>GTA VI 4K WEBGPU</title>
<style>
*{box-sizing:border-box}
body{margin:0;background:#07101b;color:white;font-family:Arial}
canvas{display:block;width:100vw;height:100vh}
#hud{position:fixed;top:20px;left:20px;
background:#0009;padding:18px;border-radius:12px}
#title{font-size:25px;font-weight:bold;color:#ff668d}
</style>
</head>
<body>
<div id="hud">
<div id="title">GTA VI 4K</div>
<div id="status">Starting graphics...</div>
<div>WASD - Move | Mouse - Look</div>
</div>
<canvas id="game"></canvas>
<script type="module">
const canvas=document.querySelector("#game");
const ctx=canvas.getContext("webgpu");
const status=document.querySelector("#status");

if(!navigator.gpu){
 status.textContent="WebGPU unavailable. Try Chrome with WebGPU support.";
}else{
 const adapter=await navigator.gpu.requestAdapter();
 if(!adapter){
  status.textContent="No compatible GPU found.";
 }else{
  const device=await adapter.requestDevice();
  const format=navigator.gpu.getPreferredCanvasFormat();
  ctx.configure({
   device,
   format,
   alphaMode:"opaque"
  });
  status.textContent="WEBGPU ACTIVE | 4K READY";
  const shader=device.createShaderModule({
   code:`
   @vertex fn vs(@builtin(vertex_index) i:u32)
    -> @builtin(position) vec4f {
      var p=array<vec2f,3>(
       vec2f(-1.,-1.),vec2f(3.,-1.),vec2f(-1.,3.)
      );
      return vec4f(p[i],0.,1.);
    }
   @fragment fn fs()->@location(0) vec4f{
     return vec4f(0.025,0.12,0.18,1.);
   }`
  });
  const pipeline=device.createRenderPipeline({
   layout:"auto",
   vertex:{module:shader,entryPoint:"vs"},
   fragment:{module:shader,entryPoint:"fs",
    targets:[{format}]},
   primitive:{topology:"triangle-list"}
  });
  function render(){
   const encoder=device.createCommandEncoder();
   const pass=encoder.beginRenderPass({
    colorAttachments:[{
     view:ctx.getCurrentTexture().createView(),
     clearValue:{r:0.02,g:0.05,b:0.1,a:1},
     loadOp:"clear",storeOp:"store"
    }]
   });
   pass.setPipeline(pipeline);
   pass.draw(3);
   pass.end();
   device.queue.submit([encoder.finish()]);
   requestAnimationFrame(render);
  }
  render();
 }
}
</script>
</body>
</html>
