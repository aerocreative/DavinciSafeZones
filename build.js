// Draws each app's interface over a clear 1080x1920 frame: node build.js <fonts dir> <out dir>
// Needs Playwright, and the @fontsource packages tiktok-sans, inter and roboto unpacked as <fonts dir>/<name>/package.
const {chromium}=require('playwright'),fs=require('fs');
const [,,fonts,out]=process.argv,I=require('./icons');
const font=(f,w)=>`@font-face{font-family:${f};font-weight:${w};src:url(data:font/woff2;base64,${fs.readFileSync(`${fonts}/${f}/package/files/${f}-latin-${w}-normal.woff2`).toString('base64')})}`;
const at=(x,y,s,h,c='')=>`<div class="${c}" style="left:${x}px;top:${y}px;${s}">${h}</div>`;
const icon=(n,cx,cy,w)=>at(cx-w/2,cy-w/2,`width:${w}px;height:${w}px`,`<svg viewBox="0 0 24 24" width="${w}" height="${w}" fill="currentColor">${I[n]}</svg>`);
const label=(t,cx,y,size,wt=600)=>at(cx-90,y,`width:180px;text-align:center;font-size:${size}px;font-weight:${wt}`,t);
const text=(t,x,y,size,wt=400,s='')=>at(x,y,`font-size:${size}px;font-weight:${wt};${s}`,t);
const face=(n,cx,cy,d,b)=>at(cx-d/2,cy-d/2,`width:${d}px;height:${d}px;border-radius:50%;background:#8a8f98;border:${b}px solid #fff;box-sizing:border-box;overflow:hidden;color:#e6e8eb`,`<svg viewBox="0 0 24 24" width="100%" height="100%" fill="currentColor">${I[n]}</svg>`);
const apps={
 tiktok:{f:'tiktok-sans',h:[
  text('LIVE',44,86,38,700), text('Explore',262,82,44,600,'opacity:.75'), text('Following',482,82,44,600,'opacity:.75'), text('For You',716,82,44,700),
  at(760,142,'width:70px;height:7px;border-radius:4px;background:#fff',''), icon('line-search',1006,108,72),
  face('person',992,940,126,4), at(966,980,'width:52px;height:52px;border-radius:50%;background:#fe2c55;font:700 46px/48px tiktok-sans;text-align:center','+'),
  icon('solid-heart',992,1086,104),label('00K',992,1138,33), icon('solid-comment',992,1236,100),label('000',992,1286,33),
  icon('solid-bookmark',992,1380,98),label('000',992,1430,33), icon('solid-share',992,1524,100),label('000',992,1574,33),
  at(934,1650,'width:116px;height:116px;border-radius:50%;background:radial-gradient(#8a8f98 0 28%,#17181b 29% 60%,#2c2e33 61%)',''),icon('note',992,1708,34),
  text('username',40,1566,46,700), text('Your caption starts here and wraps onto a<br>second line before it cuts off... <b>more</b>',40,1630,40,400,'line-height:52px'),
  icon('note',58,1768,38), text('original sound - username',88,1746,38,500)]},
 reels:{f:'inter',h:[
  text('Reels',50,112,62,700), text('Friends',262,112,62,700,'opacity:.6'),
  icon('line-heart',990,1201,72),label('00K',990,1243,33), icon('line-bubble',990,1345,72),label('000',990,1387,33),
  icon('line-repost',990,1489,76),label('000',990,1531,33), icon('line-plane',990,1633,70),label('000',990,1675,33),
  icon('more-across',990,1758,72), at(954,1822,'width:72px;height:72px;border-radius:16px;border:5px solid #fff;background:#8a8f98;box-sizing:border-box',''),icon('note',990,1858,36),
  face('person',90,1604,88,0), text('username',152,1580,40,600), at(368,1568,'border:3px solid #fff;border-radius:20px;padding:10px 28px;font-size:38px;font-weight:600','Follow'),
  text('Your caption starts here and gets cut off ... more',46,1682,38,400),
  at(46,1760,'background:#0006;border-radius:40px;padding:12px 26px 12px 70px;font-size:34px','username · Original audio'), icon('note',90,1792,34)]},
 shorts:{f:'roboto',h:[
  icon('line-search',890,132,80), icon('more-down',1006,132,80),
  icon('line-heart',984,1010,84),label('00K',984,1058,34,500), icon('line-comment',984,1156,84),label('000',984,1204,34,500),
  icon('line-bookmark',984,1302,84),label('Save',984,1350,34,500), icon('line-share',984,1448,84),label('Share',984,1496,34,500),
  icon('line-remix',984,1594,84),label('Remix',984,1642,34,500), at(940,1712,'width:88px;height:88px;border-radius:16px;border:5px solid #fff;background:#8a8f98;box-sizing:border-box',''),
  face('person',88,1640,88,0), text('@username',150,1616,40,500), at(388,1598,'background:#fff;color:#0f0f0f;text-shadow:none;border-radius:50px;padding:18px 36px;font-size:38px;font-weight:500','Subscribe'),
  text('Your title starts here and can run onto a<br>second line',44,1714,42,400,'line-height:54px')]}};
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:1080,height:1920}});
 for(const n of process.argv[4]?[process.argv[4]]:Object.keys(apps)){const a=apps[n];
  await p.setContent(`<style>${[400,500,600,700].map(w=>font(a.f,w)).join('')}body{margin:0;color:#fff;font-family:${a.f};text-shadow:0 1px 8px #0009}div{position:absolute;white-space:nowrap}svg{display:block;overflow:visible;filter:drop-shadow(0 2px 5px #0008)}</style>${a.h.join('')}`);
  await p.evaluate(()=>document.fonts.ready); await p.screenshot({path:`${out}/${n}.png`,omitBackground:true})}
 await b.close()})()
