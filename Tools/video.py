"""Generate a silent full-screen 19.5:9 diagnostic video, one marker per second."""
import subprocess
w,h=1300,600
p=subprocess.Popen(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{w}x{h}','-r','1','-i','-','-vf',"fps=24,drawtext=text='%{eif\\:floor(t)\\:d}':fontcolor=white:fontsize=84:x=(w-tw)/2:y=410",'-pix_fmt','yuv420p','-c:v','libx264','-preset','veryfast','-movflags','faststart','Markers.mp4'],stdin=subprocess.PIPE)
for n in range(120):
 row=b'\xff\0\0'*130+b''.join(bytes([255*int(bit)])*390 for bit in f'{n:08b}')+b'\0\xff\xff'*130
 p.stdin.write(b'\x1c'*w*3*220+row*160+b'\x1c'*w*3*220)
p.stdin.close()
raise SystemExit(p.wait())
