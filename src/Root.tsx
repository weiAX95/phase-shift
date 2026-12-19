import React from 'react';
import {Composition,AbsoluteFill,Track,Sequence,staticFile,useCurrentFrame,interpolate,Img} from 'remotion';
import {Audio,Video} from '@remotion/media';
import {Mark} from './Title';
const Black=()=> {
 const frame=useCurrentFrame();
 return <AbsoluteFill style={{backgroundColor:'#000',opacity:interpolate(frame,[0,66],[0,1],{extrapolateRight:'clamp'})}}/>;
};
const TitleScene=()=> <AbsoluteFill style={{backgroundColor:'black'}}>
 <Video src={staticFile('end.mp4')} muted name="余晖" />
 <Mark/>
 <Sequence from={290} name="淡出"><Black/></Sequence>
</AbsoluteFill>;
const Film=()=> <AbsoluteFill style={{backgroundColor:'#000'}}>
 <Track name="相变">
   <Video name="I  潮汐" src={staticFile('core.mp4')} from={0} durationInFrames={600} muted/>
   <Video name="II  熔核" src={staticFile('portal.mp4')} from={600} durationInFrames={600} muted/>
   <Video name="III  跃迁" src={staticFile('tunnel.mp4')} from={1200} durationInFrames={480} muted/>
   <Video name="IV  新日" src={staticFile('coast.mp4')} from={1680} durationInFrames={600} muted/>
   <Sequence name="V  相变" from={2280} durationInFrames={360}><TitleScene/></Sequence>
 </Track>
 <Audio src={staticFile('score.wav')} name="Phase Shift · 原创配乐" />
</AbsoluteFill>;
export const Root=()=> <>
 <Composition id="PhaseShift" component={Film} durationInFrames={2640} fps={60} width={1920} height={1080}/>
 <Composition id="Afterglow" component={TitleScene} durationInFrames={360} fps={60} width={1920} height={1080}/>
</>;
