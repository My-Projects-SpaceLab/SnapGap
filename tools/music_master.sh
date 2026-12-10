set -e
# name  infile  lowshelf  extra
m() { # $1 out name, $2 in, $3 lowshelf gain, $4 extra filters
  CH="highpass=f=30,lowshelf=g=$3:f=110,equalizer=f=280:t=q:w=1:g=-2,equalizer=f=3200:t=q:w=1.2:g=2.5,highshelf=g=2.5:f=9000,extrastereo=m=1.15,aecho=0.9:0.9:23|41:0.10|0.06,acompressor=threshold=-18dB:ratio=2:attack=20:release=250:makeup=1${4}"
  ffmpeg -v error -y -i "$2" -af "$CH" -ar 44100 tmp_$1.wav
  J=$(ffmpeg -hide_banner -i tmp_$1.wav -af loudnorm=I=-18:TP=-1.5:LRA=11:print_format=json -f null - 2>&1 | sed -n '/{/,/}/p')
  II=$(echo "$J" | python3 -c "import json,sys;d=json.load(sys.stdin);print(d['input_i'],d['input_tp'],d['input_lra'],d['input_thresh'],d['target_offset'])")
  set -- "$1" $II
  ffmpeg -v error -y -i tmp_$1.wav -af "loudnorm=I=-18:TP=-1.5:LRA=11:measured_I=$2:measured_TP=$3:measured_LRA=$4:measured_thresh=$5:offset=$6:linear=true" -ar 44100 -c:a libvorbis -q:a 6 out/$1.ogg
}
m midnight x_Midnight_Horizon_Glide.wav -3 ""
m glass_bell x_Glass_Bell_Horizon.wav -3 ""
m meridian x_Calculated_Meridian.wav -3.5 ""
m sunny x_Yugen_-_Sunny_Level_Bounce.wav -1 ""
m madness x_Midnight_Horizon_Glide.wav -2 ",rubberband=tempo=1.08:pitch=1.0595,highshelf=g=3:f=7000,acompressor=threshold=-20dB:ratio=3:attack=5:release=120:makeup=2"
