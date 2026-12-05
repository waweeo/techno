import sharp from "sharp";
const S = process.argv[2], OUT = process.argv[3];
const f = (n)=>`${S}/ch2/${n}`;
const P13=f("p13_img0_2022x1955.png"),P14=f("p14_img0_2093x1964.png"),P15=f("p15_img0_2022x1963.png"),P16=f("p16_img0_2022x1964.png");
// mode: opaque | whiten | yellowkey ; bgAt = display point to sample bg
const jobs = [
 ["lito_wave",P13,1.03,372,822,882,1243,[],"opaque"],
 ["lito_lock",P16,1.03,1505,338,1910,722,[],"opaque"],
 ["lito_worried",P15,1.03,500,512,885,930,[],"opaque"],
 ["lito_mild",P13,1.03,1572,236,1908,600,[],"yellowkey"],
 ["lito_head",P14,1.05,1090,128,1216,256,[],"whiten"],
 ["lito_think",P15,1.03,1120,1298,1248,1432,[],"whiten"],
 ["lito_clipboard",P16,1.03,592,128,882,392,[],"whiten"],
 ["food_fried_chicken",P14,1.05,112,510,318,650,[[256,500,330,566]],"whiten"],
 ["food_rice",P14,1.05,362,510,566,650,[[503,500,580,566]],"whiten"],
 ["food_softdrink",P14,1.05,628,512,808,668,[[752,500,830,566]],"whiten"],
 ["food_coffee",P14,1.05,118,812,312,938,[],"whiten"],
 ["food_sinigang",P14,1.05,360,812,560,938,[],"whiten"],
];
for (const [name,file,s,x1,y1,x2,y2,erase,mode] of jobs){
  const left=Math.round(x1*s), top=Math.round(y1*s), width=Math.round((x2-x1)*s), height=Math.round((y2-y1)*s);
  const {data,info}=await sharp(file).extract({left,top,width,height}).ensureAlpha().raw().toBuffer({resolveWithObject:true});
  const W=info.width,H=info.height;
  // bg = median of the 4 corner 5x5 patches' brightest
  const patch=(cx,cy)=>{const a=[0,0,0];for(let y=cy;y<cy+5;y++)for(let x=cx;x<cx+5;x++){const i=(y*W+x)*4;for(const k of [0,1,2])a[k]+=data[i+k];}return a.map(v=>v/25);};
  const ps=[patch(1,1),patch(W-6,1),patch(1,H-6),patch(W-6,H-6)].sort((a,b)=>(b[0]+b[1]+b[2])-(a[0]+a[1]+a[2]));
  const bg = mode==="whiten" ? ps[0] : ps[0];
  for(let y=0;y<H;y++)for(let x=0;x<W;x++){
    const i=(y*W+x)*4; const dx=x/s+x1, dy=y/s+y1;
    const er=erase.some(([a,b,c,d])=>dx>=a&&dx<=c&&dy>=b&&dy<=d);
    if(mode==="whiten"){
      if(er){data[i]=data[i+1]=data[i+2]=255;continue;}
      for(const k of [0,1,2]) data[i+k]=Math.min(255,Math.round(data[i+k]*255/bg[k]));
    } else if(mode==="yellowkey"){
      const r=data[i],g=data[i+1],b=data[i+2];
      const yv=(Math.min(r,g)-b)/(Math.min(bg[0],bg[1])-bg[2]);
      const yl = r>g*0.95 && g>r*0.6 ? Math.max(0,Math.min(1,(yv-0.15)/0.7)) : 0;
      const a=1-yl;
      if(a<=0.01){data[i+3]=0;continue;}
      for(const k of [0,1,2]) data[i+k]=Math.max(0,Math.min(255,Math.round((data[i+k]-bg[k]*(1-a))/a)));
      data[i+3]=Math.round(a*255);
    }
  }
  await sharp(data,{raw:{width:W,height:H,channels:4}}).png().toFile(`${OUT}/${name}.png`);
  console.log(name,W,H,mode,"bg",bg.map(Math.round).join(","));
}
