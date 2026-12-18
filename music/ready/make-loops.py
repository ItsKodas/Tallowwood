"""Make the looping copies of the three songs. Usage: make-loops.py MUSIC_DIR SCRATCH_DIR [NAMES, or all of them]
Each plays from its start to `end`, then jumps back to `loop from`. The last two bars blend into the two bars
that come just before `loop from`, at a place where chords, sound and volume match on both sides."""
import subprocess,sys,warnings
import numpy as np
from scipy.io import wavfile
from scipy.signal import stft
warnings.filterwarnings('ignore')
m,scratch=sys.argv[1:3]; wanted=sys.argv[3:]
def lufs(p):
    o=subprocess.run(['ffmpeg','-hide_banner','-nostats','-i',p,'-af','loudnorm=print_format=summary','-f','null','-'],capture_output=True,text=True).stderr
    return float(o.split('Input Integrated:')[1].split()[0])
def unit(a): a=a-a.mean(0); return a/(np.linalg.norm(a,axis=0)+1e-9)
# name, file, volume, tempo, shortest allowed end, shortest allowed time covered by playing it and looping once
SONGS=(('day','Day.wav',-18,98.70,152,152),('dusk-rush','Dusk Rush.wav',-18,121.72,100,242),('night','Night.wav',-20,67.02,100,0),('menu','Menu.wav',-18,106.90,120,0),
 ('closed','Sunset Outback.wav',-18,107.16,120,0))
for name,src,target,bpm,min_end,min_cover in SONGS:
    if wanted and name not in wanted: continue
    sr,x=wavfile.read(f'{m}/originals/{src}'); x=x/32768; mono=x.mean(1); beat=60/bpm; fade=8*beat; hop=480; fr=sr/hop
    q,t,Z=stft(mono,sr,nperseg=4096,noverlap=4096-hop); S=np.abs(Z); n=S.shape[1]
    e=np.geomspace(60,9000,49); spec=unit(np.array([np.log1p(300*S[(q>=a)&(q<max(z,a+12))].mean(0)) for a,z in zip(e,e[1:])]))
    ok=(q>100)&(q<1500); pc=np.round(12*np.log2(q[ok]/440)+69).astype(int)%12; ch=np.zeros((12,n)); np.add.at(ch,pc,S[ok]); chord=unit(np.sqrt(ch))
    on=np.maximum(0,np.diff(np.log1p(1000*S),axis=1,prepend=0)).sum(0); on-=np.convolve(on,np.ones(100)/100,'same'); on/=on.std()
    W=int(fade*fr); level=10*np.log10(np.convolve((mono[:n*hop][:len(mono)//hop*hop].reshape(-1,hop)**2).mean(1),np.ones(W)/W,'full')+1e-9)
    run=lambda v:np.convolve(v,np.ones(W)/W,'full')[W-1:len(v)]            # value k covers k to k+W
    best=[]
    for bars in range(12,int(len(mono)/sr/(4*beat)),2):
        for lag in range(int(bars*4*beat*fr)-3,int(bars*4*beat*fr)+4):
            if n-lag<=W+10: continue
            s=run((spec[:,:n-lag]*spec[:,lag:]).sum(0)); c=run((chord[:,:n-lag]*chord[:,lag:]).sum(0)); o=run(on[:n-lag]*on[lag:])
            a=np.arange(len(s))+W; b=a+lag; keep=(b/fr>=min_end)&((b+lag)/fr>=min_cover)&(b/fr<=len(mono)/sr-3)&(a<len(level))&(b<len(level))
            if not keep.any(): continue
            d=np.abs(level[np.minimum(a,len(level)-1)]-level[np.minimum(b,len(level)-1)]); k=np.where(keep,s+c+.5*np.clip(o,0,1)-.12*d,-9); i=int(k.argmax()); best.append((k[i],bars,a[i],lag,s[i],c[i],o[i],d[i]))
    best.sort(reverse=True); print("\n".join(f"  {r[1]} bars from {r[2]*hop/sr:.1f} to {(r[2]+r[3])*hop/sr:.1f} score {r[0]:.2f} sound {r[4]:.2f} chords {r[5]:.2f} beat {r[6]:.2f} gap {r[7]:.1f}" for r in best[:8])); k,bars,a,lag,s,c,o,d=best[0]
    a=int(a*hop); b=a+lag*hop; f=int(fade*sr)
    # line the two sides up to the sample over the whole blend
    A=mono[a-f:a]; D=int(.03*sr); size=2**int(np.ceil(np.log2(2*f+2*D))); seg=mono[b-f-D:b+D]
    cc=np.fft.irfft(np.fft.rfft(seg,size)*np.conj(np.fft.rfft(A,size)),size)[:2*D+1]; b+=int(cc.argmax())-D
    r=np.linspace(0,np.pi/2,f)[:,None]; B=mono[b-f:b]; rho=float(np.clip(np.dot(A,B)/np.linalg.norm(A)/np.linalg.norm(B),0,1))
    up,down=np.sin(r),np.cos(r); even=1/np.sqrt(1+2*rho*up*down)             # keeps the volume level through the blend
    y=x[:b].copy(); y[-f:]=(x[b-f:b]*down+x[a-f:a]*up)*even
    y*=10**((target-lufs(f'{m}/originals/{src}'))/20); tmp=f'{scratch}/{name}-ready.wav'; wavfile.write(tmp,sr,(np.clip(y,-1,1)*32767).round().astype('<i2'))
    out=f'{m}/ready/{name}.ogg'; subprocess.run(['ffmpeg','-y','-v','error','-i',tmp,'-map_metadata','-1','-c:a','libvorbis','-q:a','5',out],check=True)
    z=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',out,'-f','s16le','-'],capture_output=True).stdout,'<i2').reshape(-1,2)/32768
    L=lambda v:20*np.log10(np.sqrt((v**2).mean())); half=f//4; steps=[round(L(z[len(z)-2*f+j*half:len(z)-2*f+(j+1)*half]),1) for j in range(8)]+[round(L(z[a+j*half:a+(j+1)*half]),1) for j in range(4)]
    print(f'{name}: loop from {a/sr:.6f} end {len(z)/sr:.3f} ({bars} bars, blend {f/sr:.1f} s) match sound {s:.2f} chords {c:.2f} beat {o:.2f} volume gap {d:.1f} dB rho {rho:.2f} jump {np.abs(z[-1]-z[a]).max():.4f} LUFS {lufs(out)}\n   volume before, through and after the blend {steps}')
    clip=np.concatenate([z[int(len(z)-f-6*sr):],z[a:a+6*sr]]); clip[-sr:]*=np.linspace(1,0,sr)[:,None]; cw=f'{scratch}/{name}-clip.wav'; wavfile.write(cw,sr,(clip*32767).astype('<i2'))
    subprocess.run(['ffmpeg','-y','-v','error','-i',cw,'-c:a','libmp3lame','-q:a','2',f'{m}/loop-check/{name}-longer-blend.mp3'],check=True)
