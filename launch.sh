#!/bin/sh
# MiaUI pak launcher - install to /userdata/Ports/AM2R.pak/launch.sh
# Runs the system GameMaker runner, /usr/bin/butterscotch (Butterscotch, AGPLv3; source in
# Butterscotch-RG35XX), on the GPU. Nothing of the runner is bundled in the pak: no binary, no libs.
progdir=$(cd "$(dirname "$0")" && pwd)
# No log files: the output goes to stdout/stderr, which MinUI keeps in RAM and shows when the exit code isn't 0.
cd "$progdir" || exit 1
HOME=$progdir
export HOME
# AM2R plays with the keyboard layout of the GBA Metroids (A jump, B fire): the runner feeds the pad in as AM2R's
# default keys. Its native 320x240 frame is scaled to the screen; 48 MB caps its textures in video memory.
export MIAUI_PAD_PROFILE=am2r
export GL_TEXTURE_BUDGET_MB=48
# GPU renderer: 1.2 GHz (CPU_SPEED_GAME) is plenty (game logic takes about 1 ms a frame), and the 1.488 GHz
# the old software renderer needed has hard-locked this SoC under load. overclock.elf only raises the
# ceiling; pin all cores there with the performance governor, back to the menu clock on exit.
overclock.elf ${CPU_SPEED_GAME:-1296000} 2>/dev/null
for i in 0 1 2 3; do
  echo performance > /sys/devices/system/cpu/cpu$i/cpufreq/scaling_governor 2>/dev/null
done
restore_cpu() {
  for i in 0 1 2 3; do
    echo userspace > /sys/devices/system/cpu/cpu$i/cpufreq/scaling_governor 2>/dev/null
    echo 504000 > /sys/devices/system/cpu/cpu$i/cpufreq/scaling_setspeed 2>/dev/null
  done
}
trap restore_cpu EXIT

if [ ! -s "./data.win" ]; then
  echo "missing data.win - copy your AM2R 1.1 (Windows) files here (AM2R.exe, data.win)" >&2
  sleep 3
  exit 1
fi
cd "$progdir" || exit 1
# Lazy loads + a memory-mapped data.win (pages the kernel can drop): the device has 256 MB of RAM.
/usr/bin/butterscotch --renderer modern-gl \
  --lazy-rooms --lazy-textures --lazy-audio --load-type map-file \
  --disable-log-colours ./data.win
RET=$?
exit $RET
