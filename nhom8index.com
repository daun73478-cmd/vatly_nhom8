<!doctype html>
<html lang="vi">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>Yêu quái xâm nhập lớp học</title>
<meta name="claude:search" content="Trò chơi lớp học: nhập tên học sinh, yêu quái xông vào sân và đuổi bắt, ai bị bắt phải trả lời câu hỏi Vật lí 10 về năng lượng ở Việt Nam. Game ôn tập, gọi tên ngẫu nhiên.">
<link href="https://fonts.googleapis.com/css2?family=Baloo+2:wght@500;800&display=swap" rel="stylesheet">
<style>
:root{box-sizing:border-box;padding-top:env(safe-area-inset-top,0);padding-bottom:env(safe-area-inset-bottom,0);--bg:#e8f1ee;--card:#fff;--ink:#1d2b3a;--hot:#6b2fb3;--ok:#14804a;--bad:#c2362b;--line:#b9cdc6;color-scheme:light}
@media (prefers-color-scheme:dark){:root:not([data-theme=light]){--bg:#141b26;--card:#202a39;--ink:#eef2f7;--hot:#a970ee;--ok:#35b577;--bad:#ee6a5f;--line:#3a485c;color-scheme:dark}}
:root[data-theme=dark]{--bg:#141b26;--card:#202a39;--ink:#eef2f7;--hot:#a970ee;--ok:#35b577;--bad:#ee6a5f;--line:#3a485c;color-scheme:dark}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--ink);font:500 17px/1.4 "Baloo 2",system-ui,sans-serif}
main{max-width:900px;margin:auto;padding:16px}
h1{margin:0 0 8px;font-size:2rem;font-weight:800;color:var(--hot)}
textarea{width:100%;height:220px;padding:12px;font:inherit;background:var(--card);color:var(--ink);border:2px solid var(--line);border-radius:12px}
button{font:800 1rem "Baloo 2",system-ui,sans-serif;padding:10px 18px;border:0;border-radius:10px;background:var(--hot);color:#fff;cursor:pointer}
button:disabled{opacity:.5;cursor:default}
button:focus-visible{outline:3px solid var(--ink)}
canvas{width:100%;display:block;border-radius:14px;background:#7fbf7a;margin:10px 0}
.row{display:flex;gap:10px;flex-wrap:wrap;align-items:center}
#modal{position:fixed;inset:0;background:#000a;display:flex;align-items:center;justify-content:center;padding:14px}
#box{background:var(--card);border-radius:16px;padding:20px;width:100%;max-width:560px;max-height:100%;overflow:auto}
#opts button{display:block;width:100%;margin:8px 0;text-align:left;background:var(--bg);color:var(--ink);border:2px solid var(--line)}
#opts button.ok{background:var(--ok);color:#fff;opacity:1}
#opts button.bad{background:var(--bad);color:#fff;opacity:1}
[hidden]{display:none!important}
</style>
</head>
<body>
<main>
<h1>🐕 Yêu quái xâm nhập lớp học</h1>
<section id="setup">
<p>Nhập tên cả lớp, mỗi dòng một bạn. Ai bị yêu quái bắt phải trả lời câu hỏi. Súng đồ chơi không làm yêu quái mất máu.</p>
<textarea id="names" aria-label="Danh sách tên" placeholder="An&#10;Bình&#10;Chi"></textarea>
<p class="row"><button id="start">Bắt đầu</button><span id="err" role="alert"></span></p>
</section>
<section id="game" hidden>
<div class="row"><button id="go">Thả yêu quái</button><button id="reset">Chơi lại</button><b id="stat"></b></div>
<canvas id="cv" width="800" height="500" aria-label="Sân trường"></canvas>
<p id="msg" aria-live="polite"></p>
</section>
</main>
<div id="modal" hidden><div id="box" role="dialog" aria-modal="true">
<h2 id="who"></h2><p id="q"></p><div id="opts"></div>
<p id="fb"></p><button id="next" hidden>Tiếp tục</button>
</div></div>
<script>
// Mỗi câu: [câu hỏi, đáp án ĐÚNG, sai, sai, sai]
const BANK=[
["Nguồn nào KHÔNG nằm trong 6 nguồn năng lượng tiêu biểu nêu trong bài?","Hạt nhân","Địa nhiệt","Gió","Dầu khí"],
["Vì sao dùng than, dầu khí góp phần làm biến đổi khí hậu?","Đốt cháy thải khí nhà kính, nhất là CO₂","Làm giảm lượng CO₂","Chỉ tạo ra hơi nước sạch","Làm thay đổi trọng lực"],
["Nguồn nào là nhiên liệu hóa thạch?","Than","Gió","Mặt Trời","Địa nhiệt"],
["Tua-bin gió biến đổi năng lượng nào thành điện năng?","Động năng của gió","Hóa năng","Nhiệt năng trong lòng đất","Quang năng"],
["Pin quang điện thu năng lượng từ đâu?","Bức xạ Mặt Trời","Dòng nước","Than đá","Sóng âm"],
["Địa nhiệt là năng lượng lấy từ đâu?","Nhiệt bên trong Trái Đất","Ánh sáng Mặt Trăng","Thủy triều","Đốt rác"],
["Vận hành hồ thủy điện không phù hợp có thể gây gì ở hạ lưu?","Ngập lụt, ảnh hưởng tưới tiêu","Tăng lượng dầu mỏ","Hết gió","Tạo ra than"],
["Đồng bằng nào dễ bị hạn hán và xâm nhập mặn được nhắc trong bài?","Đồng bằng sông Cửu Long","Đồng bằng Thanh Hóa","Cao nguyên Lâm Viên","Đồng bằng Amazon"],
["Việc nào giúp tiết kiệm điện trong gia đình?","Dùng đèn LED, tắt thiết bị khi không dùng","Mở cửa khi bật điều hòa","Cắm sạc cả ngày","Bật đèn ban ngày"],
["Thói quen lái xe nào tiết kiệm năng lượng?","Đi ổn định, bảo dưỡng định kì","Tăng tốc đột ngột","Phanh gấp liên tục","Nổ máy khi chờ lâu"],
["Hạn chế của việc phụ thuộc nhiên liệu nhập khẩu là gì?","Rủi ro và chi phí tăng khi giá biến động","Giá luôn không đổi","Không cần vận chuyển","Hết ô nhiễm"],
["Điện mặt trời, điện gió vẫn cần lưu ý điều gì?","Quy hoạch, xử lí thiết bị cũ, ổn định lưới điện","Không cần truyền tải","Phải đốt thêm than để quay","Không phụ thuộc thời tiết"]];
const $=id=>document.getElementById(id),cv=$('cv'),c=cv.getContext('2d');
let S=[],M=null,target=null,deck=[],score=0,busy=false,shots=[];
const rnd=(a,b)=>a+Math.random()*(b-a),mix=a=>{a=[...a];for(let i=a.length-1;i>0;i--){const j=Math.random()*(i+1)|0;[a[i],a[j]]=[a[j],a[i]]}return a};
try{$('names').value=localStorage.getItem('lop')||''}catch(e){}
$('start').onclick=()=>{
 const n=$('names').value.split(/[\n,;]+/).map(s=>s.trim()).filter(Boolean);
 if(n.length<2){$('err').textContent='Hãy nhập ít nhất 2 tên.';return}
 try{localStorage.setItem('lop',$('names').value)}catch(e){}
 S=n.map(name=>({name,x:rnd(60,740),y:rnd(60,450),vx:rnd(-.6,.6),vy:rnd(-.6,.6),asked:false,caged:false}));
 score=0;deck=[];M=null;busy=false;shots=[];$('go').disabled=false;
 $('setup').hidden=true;$('game').hidden=false;$('err').textContent='';
 $('msg').textContent='Bấm “Thả yêu quái” để bắt đầu trận chiến.';stat();
};
$('reset').onclick=()=>{M=null;S=[];$('modal').hidden=true;$('game').hidden=true;$('setup').hidden=false};
function stat(){$('stat').textContent=`Điểm lớp: ${score} | Bị loại: ${S.filter(s=>s.caged).length} | Câu hỏi: ${S.filter(s=>s.asked).length}/${Math.min(5,S.length)}`}
$('go').onclick=()=>{
 const left=S.filter(s=>!s.asked);if(!left.length||busy)return;
 busy=true;$('go').disabled=true;
 target=left[Math.random()*left.length|0];
 const side=Math.random()<.5;
 M={x:side?-30:830,y:rnd(50,450),speed:3.2,fake:mix(S.filter(s=>s!==target&&!s.caged)).slice(0,4)};
 $('msg').textContent='Yêu quái xâm nhập! Cả lớp bắn trả, nhưng yêu quái không hề hấn gì!';
};
function ask(){
 if(!deck.length)deck=mix(BANK);
 const [q,right,...wrong]=deck.pop();$('who').textContent=`${target.name} bị bắt!`;$('q').textContent=q;$('fb').textContent='';$('next').hidden=true;
 $('opts').replaceChildren(...mix([right,...wrong]).map(a=>{const b=document.createElement('button');b.textContent=a;b.onclick=()=>done(a===right,right,b);return b}));
 $('modal').hidden=false;
}
function done(ok,right,btn){
 target.asked=true;
 for(const b of $('opts').children){b.disabled=true;if(b.textContent===right)b.className='ok'}
 let text;
 if(ok){score++;text='Đúng! Yêu quái bị đánh lui.'}
 else{if(btn)btn.className='bad';target.caged=true;text=`Chưa đúng. ${target.name} đã bị loại!`}
 $('fb').textContent=text;$('next').hidden=false;stat();
}
$('next').onclick=()=>{
 $('modal').hidden=true;M=null;busy=false;
 const n=Math.min(5,S.length);
 if(S.filter(s=>s.asked).length>=n){
  const k=S.filter(s=>s.caged).length;
  $('msg').textContent=(score>=n/2?'🏆 Cả lớp đã đẩy lùi yêu quái!':'👹 Yêu quái tạm thắng, ôn lại rồi phục thù nhé!')+` Đúng ${score}/${n}, ${k} bạn bị loại. Sống sót: ${S.filter(s=>!s.caged).map(s=>s.name).join(', ')||'không còn ai'}.`;
 }else{$('go').disabled=false;$('msg').textContent='Sẵn sàng cho đợt tấn công tiếp theo.'}
};
function emoji(e,x,y,size){c.font=size+'px sans-serif';c.fillText(e,x,y)}
const AO=['#f4f4f4','#3b7dd8','#e8b83e','#d9606e','#3f8f6b','#8a8f99'],QUAN=['#2f4a75','#333a45','#8a7356'],DA=['#f1c7a3','#dca87e','#c48a60'],TOC=['#1c1612','#3a2618','#5a3a22'];
function box(x,y,w,h,m){c.fillStyle=m;c.fillRect(x,y,w,h)}
function dot(x,y,r,m){c.fillStyle=m;c.beginPath();c.arc(x,y,r,0,7);c.fill()}
function person(s,i){
 const d=M&&M.x<s.x?-1:1,x=s.x,y=s.y,da=DA[i%3],toc=TOC[i%3];
 box(x-6,y+6,5,12,QUAN[i%3]);box(x+1,y+6,5,12,QUAN[i%3]);
 box(x-7,y+16,7,4,'#222');box(x+1,y+16,7,4,'#222');
 box(x-8,y-8,16,15,AO[i%6]);
 dot(x,y-15,8,toc);dot(x+d,y-13,6.5,da);
 dot(x+d*3,y-14,1,'#222');
 box(d>0?x+2:x-13,y-4,11,4,da);
 box(d>0?x+11:x-25,y-7,14,6,'#ff7a1a');box(d>0?x+13:x-17,y-2,4,6,'#ff7a1a');
 box(d>0?x+25:x-29,y-6,4,4,'#2bb3e6');
}
function dog(x,y){
 const t=Date.now(),a=M.fake[0]||target;
 c.save();c.translate(x,y+Math.sin(t/60)*3);if(a.x<x)c.scale(-1,1);
 const tri=(m,...p)=>{c.fillStyle=m;c.beginPath();c.moveTo(p[0],p[1]);for(let i=2;i<p.length;i+=2)c.lineTo(p[i],p[i+1]);c.fill()};
 const k='#2a2024';
 tri(k,-30,-6,-52,-26,-24,4);
 for(const [lx,f] of [[-27,0],[-15,3],[6,3],[18,0]])box(lx,10,9,18+Math.sin(t/70+f)*4,k);
 box(-32,-12,58,28,k);
 for(let i=-28;i<8;i+=9)tri(k,i,-11,i+4,-24,i+10,-11);
 dot(28,-14,19,k);
 tri(k,14,-24,16,-48,30,-30);tri(k,30,-30,44,-46,44,-22);
 box(34,-18,26,11,k);box(32,2,24,7,k);
 box(36,-7,20,9,'#8c1020');
 for(let i=38;i<56;i+=6){tri('#fff',i,-7,i+3,0,i+6,-7);tri('#fff',i,2,i+3,-3,i+6,2)}
 dot(58,-14,4,'#000');
 dot(33,-21,5,'#ff2a1a');dot(34,-21,2,'#ffe14a');
 tri('#000',24,-32,42,-24,41,-21,23,-27);
 box(10,-18,7,32,'#c2362b');
 for(let i=-14;i<12;i+=9)tri('#ddd',10,i,2,i+3,10,i+6);
 c.restore();
 label('GÂU!',x,y-62);
}
function label(t,x,y){c.font='800 15px "Baloo 2",sans-serif';c.lineWidth=4;c.strokeStyle='#fff';c.strokeText(t,x,y);c.fillStyle='#1d2b3a';c.fillText(t,x,y)}
function loop(){
 requestAnimationFrame(loop);if(!S.length)return;
 c.textAlign='center';c.textBaseline='middle';c.clearRect(0,0,800,500);
 emoji('🏫',400,40,54);emoji('🌳',40,40,40);emoji('🌳',760,460,40);
 const chasing=M&&$('modal').hidden;
 let cage=0;
 for(const s of S){
  if(s.caged){const i=cage++,x=45+(i%10)*78,y=470-Math.floor(i/10)*50;emoji('💀',x,y-12,24);label(s.name,x,y+12);continue}
  if($('modal').hidden){
   s.x+=s.vx;s.y+=s.vy;
   if(M){const dx=s.x-M.x,dy=s.y-M.y,d=Math.hypot(dx,dy)||1;if(d<170){const f=1.2;s.x+=dx/d*f;s.y+=dy/d*f}}
   if(s.x<30||s.x>770)s.vx*=-1;if(s.y<30||s.y>440)s.vy*=-1;
   s.x=Math.max(30,Math.min(770,s.x));s.y=Math.max(30,Math.min(440,s.y));
   if(chasing&&s!==target&&Math.random()<.02)shots.push({x:s.x+(M.x<s.x?-28:28),y:s.y-4,life:90});
  }
  person(s,S.indexOf(s));label(s.name,s.x,s.y+30);
 }
 if(!M){shots=[];return}
 shots=shots.filter(p=>{const dx=M.x-p.x,dy=M.y-p.y,d=Math.hypot(dx,dy);p.x+=dx/d*7;p.y+=dy/d*7;dot(p.x,p.y,4,'#000');if(d<=30){label('0',M.x+rnd(-18,18),M.y-38);return false}return --p.life>0});
 if(chasing){
  const aim=M.fake[0]||target,dx=aim.x-M.x,dy=aim.y-M.y,d=Math.hypot(dx,dy)||1;
  M.speed+=.008;M.x+=dx/d*M.speed;M.y+=dy/d*M.speed;
  if(M.fake.length){if(d<70)M.fake.shift()}else if(d<28){ask()}
 }
 dog(M.x,M.y);
}
loop();
</script>
</body>
</html>
