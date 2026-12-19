import React from 'react';
import {AbsoluteFill, useCurrentFrame,useVideoConfig,interpolate,Easing} from 'remotion';

// Outlined letterforms. The tines and knife cuts echo the segmented gate.
const left=[
 'M48 7L66 0V237L48 247Z',
 'M8 58H111L102 70H0Z',
 'M45 72H51L50 105L11 173H0L31 101Z',
 'M70 93L101 123V148L70 112Z',
 'M114 24L131 14V229L114 240Z',
 'M132 14H232L213 27H132Z',
 'M213 27L232 14V232L213 241Z',
 'M144 78H213V91H137Z',
 'M143 143H213V156H137Z',
 'M131 211H213V224H131Z'
];
const right=[
 'M100 0L121 0L138 24H117Z',
 'M8 31H246L237 43H0Z',
 'M81 42H99V103L81 115Z',
 'M147 42H165V103L147 115Z',
 'M43 57H64L15 113H1Z',
 'M184 57H204L246 113H229Z',
 'M35 126H217L205 139H25Z',
 'M193 138H206L183 165L156 187L125 205L77 226L30 238L0 243L5 234L53 219L97 201L138 178L164 159Z',
 'M44 148H68L110 179L100 186L78 176Z',
 'M137 194L168 209L211 224L248 232L239 245L200 237L157 221L119 203Z'
];
const curves:Record<string,string>={
 P:'M2 32V2H23L28 7V13L23 18H9',H:'M2 2V32 M28 2V32 M2 17H28',A:'M0 32L14 2H17L31 32 M10 23H26',
 S:'M28 2H6L2 6V13L6 17H23L28 21V27L23 32H2',E:'M28 2H2V32H28 M2 17H22',
 I:'M15 2V32',F:'M2 32V2H28 M2 17H22',T:'M1 2H29 M15 2V32'
};
const ease=Easing.bezier(.16,1,.3,1);
const lift=(t:number,delay:number,duration:number)=>interpolate(t,[delay,delay+duration],[0,1],{easing:ease,extrapolateLeft:'clamp',extrapolateRight:'clamp'});
export function Mark({still=false}:{still?:boolean}) {
 const frame=useCurrentFrame(), {fps}=useVideoConfig();
 const t=still?2.3:frame/fps;
 const zoom=1+.3*(1-lift(t,0,.75))+.043*Math.max(0,t-.8)/5;
 const x=interpolate(t,[.43,2.15],[-.12,1.43],{extrapolateLeft:'clamp',extrapolateRight:'clamp'});
 const mark=(paths:string[],sign:number)=>paths.map((d,i)=>{
   const k=lift(t,.04+.035*i,.93);
   return <path key={i} d={d} opacity={Math.pow(k,1.8)} transform={`translate(${sign*(1-k)*(160+i*21)} ${(i%2===1?-1:1)*(1-k)*96})`}/>;
 });
 return <AbsoluteFill style={{transform:`scale(${zoom})`}}>
   <svg viewBox="0 0 1920 1080" width={1920} height={1080}>
    <defs>
     <linearGradient id="metal" x1="0" y1="0" x2=".18" y2="1">
       <stop offset="0" stopColor="#8aa5b3"/><stop offset=".19" stopColor="#ffffff"/>
       <stop offset=".49" stopColor="#eafaff"/><stop offset=".54" stopColor="#b0cadd"/>
       <stop offset=".72" stopColor="#7694ab"/><stop offset="1" stopColor="#e3f8ff"/>
     </linearGradient>
     <linearGradient id="sweep" x1={x-.27} x2={x} y1="0" y2=".12">
      <stop stopColor="#9ee6ff" stopOpacity="0"/><stop offset=".42" stopColor="#fff"/>
      <stop offset="1" stopColor="#fff" stopOpacity="0"/>
     </linearGradient>
     <linearGradient id="axis" x1="0" x2="0" y1="0" y2="1">
       <stop stopColor="#58c4ed" stopOpacity="0"/><stop offset=".3" stopColor="#7cd9ff"/><stop offset=".6" stopColor="#fffce0"/>
       <stop offset=".77" stopColor="#ff9b46"/><stop offset="1" stopColor="#f26731" stopOpacity="0"/>
     </linearGradient>
     <g id="form">
      <g transform="translate(597 365) skewX(-5) scale(1.08 1.03)">{mark(left,-1)}</g>
      <g transform="translate(1098 365) skewX(-5) scale(1.08 1.03)">{mark(right,1)}</g>
     </g>
    </defs>
    <use href="#form" fill="url(#metal)" stroke="#f7ffff" strokeOpacity=".52" strokeWidth="1"/>
    <use href="#form" fill="url(#sweep)" />
    <g transform={`translate(960 489) rotate(15) scale(1 ${lift(t,.09,.87)})`}>
      <path d="M0 -195L1.75 -36L1 54L0 194L-1.75 38L-1 -62Z" fill="url(#axis)" />
    </g>
    <g transform="translate(960 719)" stroke="#d9edf2" strokeWidth="2.9" strokeLinejoin="bevel" strokeLinecap="square" fill="none">
     {Array.from('PHASESHIFT').map((ch,i)=>{
       const p=lift(t,.48+Math.abs(i-4.5)*.051,.84);
       const hor=(i-4.5)*(63.5+18*(1-p))+(i<5?-26:26);
       return <path key={i} d={curves[ch]} opacity={p} transform={`translate(${hor-15} ${(1-p)*32})`}/>;
     })}
    </g>
   </svg>
 </AbsoluteFill>;
}
