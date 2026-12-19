#!/bin/bash
# Idempotent. Run from the source root. Puts malachited's domain in platform private
# policy and exempts it from the coredomain proc/sysfs neverallows.
set -e
SEP=system/sepolicy
MX=vendor/malachite-extras/sepolicy/plat_private
{ [ -d "$SEP/private" ] && [ -d "$MX" ]; } || { echo "run from the source root"; exit 1; }
cp "$MX/malachited.te" "$SEP/private/malachited.te"
# Android 16 and older have no platform_app_all (Android 17 groups platform apps under it).
grep -qs "^attribute platform_app_all;" "$SEP/public/attributes" || \
  sed -i 's/platform_app_all/platform_app/g' "$SEP/private/malachited.te"
python3 - "$SEP" <<'PY'
import re, sys, os
cd = os.path.join(sys.argv[1], 'private/coredomain.te')
t = open(cd).read()
if '-malachited\n' not in t:
    pat = re.compile(r'(neverallow \{[^}]*?)(\n[ \t]*\} (?:proc|sysfs):file no_rw_file_perms;)')
    t, n = pat.subn(lambda m: m.group(1) + '\n    -malachited' + m.group(2), t)
    if n != 2:
        sys.exit('expected 2 neverallow blocks in coredomain.te, found %d; not patched' % n)
    open(cd, 'w').write(t)
print('sepolicy ready for malachited')
PY
