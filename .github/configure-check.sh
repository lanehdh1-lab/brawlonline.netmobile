set -u
mkdir -p out
adb root; sleep 5; adb wait-for-device
adb install -g app.apk
A=$PKG/net.brawlonline.emissary.dolphin.DolphinControllersActivity
look() {
  adb logcat -c
  adb shell am start -W -n "$A"
  sleep 25
  adb exec-out screencap -p > "out/$1.png"
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null; adb pull /sdcard/ui.xml "out/$1.xml" >/dev/null
  adb logcat -d -v time > "out/$1-logcat.txt"
  echo "== $1"
  adb shell dumpsys activity activities | grep -m1 topResumedActivity
  grep -E "controllers: |controller: |FATAL EXCEPTION|Fatal signal" "out/$1-logcat.txt" | head
  echo "on the page:"; grep -oE ' (text|content-desc)="[^"]+"' "out/$1.xml" | head -60
  # The screenshot, small, in the log.
  python3 -c "from PIL import Image; import sys; i=Image.open(sys.argv[1]).convert('RGB'); i.thumbnail((420,900)); i.save(sys.argv[2],quality=55)" "out/$1.png" "out/$1.jpg" &&
    { echo "JPG-$1-BEGIN"; base64 -w 200 "out/$1.jpg"; echo "JPG-$1-END"; }
  adb shell am force-stop "$PKG"
}
pip install -q --break-system-packages pillow
look warmup
look none
# A gamepad: 16 buttons, two sticks and two triggers (8 bits each), as a Bluetooth HID device.
python3 - > pad.json <<'P'
import json
d=[5,1,9,5,0xa1,1, 5,9,0x19,1,0x29,16,0x15,0,0x25,1,0x75,1,0x95,16,0x81,2,
   5,1,9,0x30,9,0x31,9,0x32,9,0x35,0x15,0,0x26,0xff,0,0x75,8,0x95,4,0x81,2,
   5,2,9,0xc5,9,0xc4,0x15,0,0x26,0xff,0,0x75,8,0x95,2,0x81,2, 0xc0]
print(json.dumps({"id":1,"command":"register","name":"Test Gamepad","vid":0x1234,"pid":0x5678,"bus":"bluetooth","descriptor":d}))
print(json.dumps({"id":1,"command":"delay","duration":600000}))
P
adb push pad.json /data/local/tmp/pad.json
adb shell "hid /data/local/tmp/pad.json" > out/hid.txt 2>&1 &
sleep 6
adb shell dumpsys input | grep -A12 "Test Gamepad" | head -20
look gamepad
cat out/hid.txt
exit 0
