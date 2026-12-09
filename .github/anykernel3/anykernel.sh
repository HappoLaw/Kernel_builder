### AnyKernel3 Ramdisk Mod Script
## osm0sis @ xda-developers

### AnyKernel setup
# global properties
properties() { '
kernel.string=by HappoLaw @ github
do.devicecheck=1
do.modules=0
do.systemless=0
do.cleanup=1
do.cleanuponabort=0
device.name1=topaz
device.name2=tapas
device.name3=sapphiren
device.name4=sapphire
device.name5=xun
device.name6=creek
supported.versions=13-17
supported.patchlevels=
supported.vendorpatchlevels=
'; } # end properties

### AnyKernel install
## boot shell variables
block=boot
is_slot_device=auto
ramdisk_compression=auto
patch_vbmeta_flag=auto
no_magisk_check=1

# import functions/variables and setup patching
. tools/ak3-core.sh

########################################################################
# [1] SETTINGS
########################################################################
DEFAULT_KERNEL_TYPE="gki"    # gki | clo
DEFAULT_KSU_TYPE="ksu"       # ksu | noksu
INPUT_WAIT=30                # total seconds waiting for button press
DEBOUNCE=0.4                 # seconds of silence after selection (anti-double-press)
#  If busybox/toybox does not support fractional timeout, use 1 full second
if command -v timeout >/dev/null 2>&1 && ! timeout 0.1 true 2>/dev/null; then
  DEBOUNCE=1
fi

########################################################################
# [2] DISPLAY (box style)
########################################################################
BOX_LINE="-----------------------------------------------------"

box_line() { ui_print "+${BOX_LINE}+"; }
box_top() { box_line; }
box_mid() { box_line; }
box_bot() { box_line; }
box_row() { ui_print "$(printf '| %-51.51s |' "$1")"; }   # text: ASCII only, >51 chars truncated

# Display label for option values
label_of() {
  case "$1" in
    gki) echo "GKI" ;;
    clo) echo "CLO" ;;
    ksu) echo "With KSU" ;;
    noksu) echo "Vanilla" ;;
    *) echo "$1" ;;
  esac
}

########################################################################
# [3] ENVIRONMENT DETECTION & AUTO SELECTION
########################################################################
# Running from Android app (not recovery)?
is_android_app() {
  [ "$BOOTMODE" = "true" ] && return 0
  command -v getprop >/dev/null 2>&1 && [ "$(getprop init.svc.zygote 2>/dev/null)" = "running" ] && return 0
  return 1
}

# Hardware keys active in recovery AND Android app (if tools are available)
can_use_keys() {
  command -v getevent >/dev/null 2>&1 || return 1
  command -v timeout >/dev/null 2>&1 || return 1
  return 0
}

# Read value from topaz.conf (format: kernel=gki / ksu=noksu)
read_conf() {
  for f in "$AKHOME/topaz.conf" /data/local/tmp/topaz.conf /sdcard/topaz.conf /data/media/0/topaz.conf; do
    [ -f "$f" ] || continue
    v=$(sed -n "s/^$1=//p" "$f" 2>/dev/null | head -n 1 | tr -d ' \r' | tr 'A-Z' 'a-z')
    if [ -n "$v" ]; then echo "$v"; return 0; fi
  done
  return 1
}

# Non-interactive selection.
# Priority: env vars (TOPAZ_KERNEL / TOPAZ_KSU) > zip filename > topaz.conf
pre_kernel=""
pre_ksu=""
zipname=${ZIPFILE##*/}
zipname=$(printf '%s' "$zipname" | tr 'A-Z' 'a-z')

v=$(printf '%s' "${TOPAZ_KERNEL:-}" | tr 'A-Z' 'a-z')
if [ -z "$v" ]; then
  case "$zipname" in
    *[-_.]clo[-_.]*) v="clo" ;;
    *[-_.]gki[-_.]*) v="gki" ;;
  esac
fi
[ -z "$v" ] && v="$(read_conf kernel)"
case "$v" in gki|clo) pre_kernel="$v" ;; esac

v=$(printf '%s' "${TOPAZ_KSU:-}" | tr 'A-Z' 'a-z')
if [ -z "$v" ]; then
  case "$zipname" in
    *[-_.]noksu[-_.]*|*[-_.]vanilla[-_.]*) v="noksu" ;;
    *[-_.]ksu[-_.]*) v="ksu" ;;
  esac
fi
[ -z "$v" ] && v="$(read_conf ksu)"
case "$v" in ksu|noksu) pre_ksu="$v" ;; esac

# Images actually present in the package. Name format: Image.<gki|clo>.<ksu|noksu>
#   e.g. Image.gki.noksu, Image.gki.ksu, Image.clo.noksu, Image.clo.ksu
# Menu only offers available options; if only one remains, it is selected automatically.
AVAIL=""
for k in gki clo; do
  for s in ksu noksu; do
    [ -f "$AKHOME/Image.$k.$s" ] && AVAIL="$AVAIL $k.$s"
  done
done
AVAIL="${AVAIL# }"
[ -n "$AVAIL" ] || abort "No kernel image found in this package."

# List of available values for one dimension.
#   avail_values kernel          -> available kernel variants
#   avail_values ksu [kernel]    -> available KSU options (optional: for a specific kernel)
avail_values() {
  local av_out av_img av_k av_s av_v
  av_out=""
  for av_img in $AVAIL; do
    av_k="${av_img%%.*}"; av_s="${av_img#*.}"
    if [ "$1" = "kernel" ]; then
      av_v="$av_k"
    else
      [ -n "$2" ] && [ "$av_k" != "$2" ] && continue
      av_v="$av_s"
    fi
    case " $av_out " in *" $av_v "*) ;; *) av_out="$av_out $av_v" ;; esac
  done
  echo "${av_out# }"
}

########################################################################
# [4] BUTTON INPUT
########################################################################
# Clear input buffer + anti-double-press (adaptive debounce).
# Waits until there are no input events for $DEBOUNCE seconds. Double presses,
# key releases, and key-repeat events are absorbed here. If the user does not
# touch anything, the pause is only around $DEBOUNCE seconds (not 2 seconds).
clear_input() {
  local ci ev
  ci=0
  while [ "$ci" -lt 8 ]; do
    ev=$(timeout "$DEBOUNCE" getevent -qlc 1 2>/dev/null)
    [ -z "$ev" ] && return 0     # quiet -> safe to continue
    ci=$((ci + 1))
  done
  sleep 0.3 2>/dev/null || sleep 1   # continuous input stream ("noisy" device)
}

# Unified key reader.
# Return: 1 = Vol+, 2 = Vol-, 4 = Power, 3 = timeout (use default)
# A single getevent stream is used for the entire wait time (no gaps
# between reads, so button presses are not missed). Only DOWN events are
# counted; UP and REPEAT (holding button) do not match the pattern.
read_key() {
  local input
  input=$(timeout "$INPUT_WAIT" getevent -l 2>/dev/null \
    | grep -m 1 -E "KEY_(VOLUMEUP|VOLUMEDOWN|POWER)[[:space:]]+DOWN")
  case "$input" in
    *KEY_VOLUMEUP*)   return 1 ;;
    *KEY_VOLUMEDOWN*) return 2 ;;
    *KEY_POWER*)      return 4 ;;
  esac
  return 3
}

# Generic selection menu. Result stored in $sel_result.
#   $1 title   $2/$3 text & value for Vol+   $4/$5 text & value for Vol-
#   $6 default $7 preset (optional, skips menu)
select_option() {
  local s_title s_up_txt s_up_val s_dn_txt s_dn_val s_def s_pre mark_up mark_dn rc
  s_title="$1"; s_up_txt="$2"; s_up_val="$3"
  s_dn_txt="$4"; s_dn_val="$5"; s_def="$6"; s_pre="$7"

  if [ -n "$s_pre" ]; then
    sel_result="$s_pre"; sel_how="preset"
    return 0
  fi

  if ! can_use_keys; then
    sel_result="$s_def"; sel_how="default (tanpa input)"
    return 0
  fi

  # Flush leftover input only once, right before the first menu is shown
  if [ -z "$input_cleared" ]; then clear_input; input_cleared=1; fi

  mark_up=""; mark_dn=""
  [ "$s_def" = "$s_up_val" ] && mark_up="  (default)"
  [ "$s_def" = "$s_dn_val" ] && mark_dn="  (default)"

  ui_print " "
  box_top
  box_row "$s_title"
  box_mid
  box_row "[Vol +]  ${s_up_txt}${mark_up}"
  box_row "[Vol -]  ${s_dn_txt}${mark_dn}"
  box_row "[Power]  Batal / Exit"
  box_row ""
  box_row "Tanpa input ${INPUT_WAIT} detik = pilih default"
  box_bot
  read_key
  rc=$?
  clear_input

  case $rc in
    1) sel_result="$s_up_val"; sel_how="tombol" ;;
    2) sel_result="$s_dn_val"; sel_how="tombol" ;;
    4) abort "Dibatalkan oleh user | canceled by user  (Power button)." ;;
    *) sel_result="$s_def";    sel_how="default (timeout)" ;;
  esac
  ui_print "  > Dipilih|Selected : $(label_of "$sel_result")"
}

# Auto-select if only one option exists; ignore presets not present in package.
#   $1 list of available values   $2 preset
# Result: sel_result/sel_how set (return 0) or return 1 if menu is needed.
auto_pick() {
  local ap_vals ap_pre ap_n ap_last ap_x
  ap_vals="$1"; ap_pre="$2"; ap_n=0; ap_last=""
  for ap_x in $ap_vals; do ap_n=$((ap_n + 1)); ap_last="$ap_x"; done
  if [ -n "$ap_pre" ]; then
    case " $ap_vals " in
      *" $ap_pre "*) ;;
      *) ui_print "  ! Preset '$ap_pre' tidak ada di paket, diabaikan"; ap_pre="" ;;
    esac
  fi
  if [ "$ap_n" -eq 1 ]; then
    sel_result="$ap_last"; sel_how="otomatis (hanya tersedia)"
    ui_print "  > Otomatis|Auto : $(label_of "$sel_result")  (hanya satu opsi di paket)"
    return 0
  fi
  return 1
}

# Kernel type selection
choose_kernel_type() {
  local ck_vals ck_pre
  ck_vals="$(avail_values kernel)"
  auto_pick "$ck_vals" "$pre_kernel" && return 0
  ck_pre="$pre_kernel"
  case " $ck_vals " in *" $ck_pre "*) ;; *) ck_pre="" ;; esac
  select_option "Choose Topaz Variant" "GKI" "gki" "CLO" "clo" \
    "$DEFAULT_KERNEL_TYPE" "$ck_pre"
}

# KSU support selection (only options available for selected kernel)
choose_ksu() {
  local cs_vals cs_pre
  cs_vals="$(avail_values ksu "$1")"
  auto_pick "$cs_vals" "$pre_ksu" && return 0
  cs_pre="$pre_ksu"
  case " $cs_vals " in *" $cs_pre "*) ;; *) cs_pre="" ;; esac
  select_option "Pilih Dukungan KernelSU | KSU Support?" "With KSU" "ksu" "Vanilla" "noksu" \
    "$DEFAULT_KSU_TYPE" "$cs_pre"
}

########################################################################
# [5] SELECTION PROCESS
########################################################################
ui_print " "
if is_android_app; then env_name="Android"; else env_name="Recovery"; fi
ui_print "Environment : $env_name"

ui_print "Image tersedia : $AVAIL"

choose_kernel_type
kernel_type="$sel_result"; kernel_how="$sel_how"

# Delay between menus is now handled by debounce in clear_input (at end of select_option)

choose_ksu "$kernel_type"
ksu_type="$sel_result"; ksu_how="$sel_how"

# Move selected kernel
selected_kernel="Image.${kernel_type}.${ksu_type}"

ui_print " "
box_top
box_row "Ringkasan Pilihan | Summary of options"
box_mid
box_row "Variant   : $(label_of "$kernel_type")  [$kernel_how]"
box_row "KernelSU  : $(label_of "$ksu_type")  [$ksu_how]"
box_row "Image     : $selected_kernel"
box_row "Tersedia  : $AVAIL"
box_bot
ui_print " "

if [ -f "$AKHOME/$selected_kernel" ]; then
  ui_print "Flashing: $selected_kernel"
  mv -f "$AKHOME/$selected_kernel" "$AKHOME/Image"
else
  abort "Kernel file not found: $selected_kernel"
fi

########################################################################
# [6] BOOT INSTALL
########################################################################
# boot install
if [ -L "/dev/block/bootdevice/by-name/init_boot_a" -o -L "/dev/block/by-name/init_boot_a" ]; then
    split_boot
    flash_boot
else
    dump_boot
    write_boot
fi
## end boot install

