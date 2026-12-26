"""Independent check of every diagnostic frame after H.264 encoding."""
import subprocess
raw=subprocess.check_output(['ffmpeg','-loglevel','error','-i','Markers.mp4','-vf','fps=1,crop=1300:2:0:300','-pix_fmt','rgb24','-f','rawvideo','-'])
assert len(raw)==120*1300*2*3
for n in range(120):
 pixels=[raw[(n*2600+65+130*i)*3:][:3] for i in range(10)]
 assert pixels[0][0]>180 and max(pixels[0][1:])<75
 assert pixels[-1][0]<75 and min(pixels[-1][1:])>180
 assert all(max(p)<65 or min(p)>190 for p in pixels[1:9])
 assert int(''.join(str(int(p[0]>190)) for p in pixels[1:9]),2)==n
print('120/120 markers decoded')
