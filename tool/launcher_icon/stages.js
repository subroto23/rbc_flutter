// The launcher icon, drawing units 512x512: RBC on its blue-violet, under a tree that loses its leaves
// the longer the app stays unopened. Stage 0 is the normal icon.
const word=`<text x="256" y="404" text-anchor="middle" font-family="Inter" font-weight="700" font-size="118" letter-spacing="-1" fill="#fff" style="filter:drop-shadow(0 5px 5px #0004)">RBC</text>`;
// ---- tree
const W='#fff';
const trunk=(c)=>`<g stroke="${c}" fill="none" stroke-linecap="round" stroke-linejoin="round"><path d="M256 306V200" stroke-width="22"/><path d="M256 252L196 196M256 236L318 184M256 205L232 140M256 205L286 138" stroke-width="13"/><path d="M196 196L166 190M196 196L192 158M318 184L350 178M318 184L322 148" stroke-width="9"/></g>`;
const blobs=[[256,128,46],[206,146,40],[306,146,40],[176,186,34],[336,186,34],[226,186,36],[286,186,36]];
const canopy=(c1,c2,l)=>l.map(i=>`<circle cx="${blobs[i][0]}" cy="${blobs[i][1]}" r="${blobs[i][2]}" fill="${i%2?c2:c1}"/>`).join('');
const leaf=(x,y,r,c,s=1)=>`<path transform="translate(${x} ${y}) rotate(${r}) scale(${s})" d="M-17 0Q0 -15 17 0Q0 15 -17 0Z" fill="${c}"/>`;
const tree=[
 {a:'#4F74FF',b:'#6A35E0',g:canopy('#5BE38A','#37C871',[1,2,3,4,5,6,0])+trunk(W)},
 {a:'#5470E6',b:'#6B3FC4',g:canopy('#D9DE5A','#B9CC4A',[1,2,3,4,0])+trunk(W)+leaf(366,262,40,'#D9DE5A')+leaf(150,272,-30,'#B9CC4A')},
 {a:'#8A55B8',b:'#A0407E',g:trunk(W)+[[166,184,20],[190,148,-60],[232,130,-80],[288,128,70],[324,142,70],[354,174,0],[214,178,30],[300,166,-30],[370,246,40],[142,262,-30],[330,280,10]].map((l,i)=>leaf(...l,i%2?'#FFB02E':'#FFD05A',1.25)).join('')},
 {a:'#D9602E',b:'#A32B45',g:trunk(W)+[[166,186,20],[288,128,70],[352,176,0],[148,262,-30],[362,258,40],[196,292,10]].map(l=>leaf(...l,'#FFD05A',1.2)).join('')},
 {a:'#B01E22',b:'#3A0B1E',g:trunk('#f3e9ea')+`<path d="M130 132a26 26 0 0 1 26-40a36 36 0 0 1 66-10a28 28 0 0 1 38 26a14 14 0 0 1-8 24Z" transform="translate(-2 -4)" fill="#2a0a16"/><path d="M260 132a24 24 0 0 1 24-38a34 34 0 0 1 62-6a26 26 0 0 1 32 24a12 12 0 0 1-6 20Z" fill="#2a0a16"/><path d="M360 140L334 196H358L338 250L394 180H368L384 140Z" fill="#FFD23C"/>`},
];
const fg = (s) => s.g + word;
const bg = (s, i) => `<defs><linearGradient id="g${i}" x1="0" y1="0" x2="1" y2="1"><stop offset=".1" stop-color="${s.a}"/><stop offset=".9" stop-color="${s.b}"/></linearGradient></defs><rect width="512" height="512" fill="url(#g${i})"/>`;
module.exports = { stages: tree, fg, bg };
