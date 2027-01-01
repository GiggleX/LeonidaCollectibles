#!/bin/bash
# Usage: tests/run.sh <folder with the VISE 1.1.0 source>. Needs g++, g++-mingw-w64-x86-64-posix, wine64, xvfb, xdotool, python3.
here=$(cd "$(dirname "$0")/.." && pwd); t=$(mktemp -d); cp -r "$here/src" "$here/build.sh" "$t"
g++ -std=c++20 -Wall -Wextra "$here/tests/logic_test.cpp" -o "$t/logic_test" && "$t/logic_test" || exit 1
# The copy under test asks this machine instead of GitHub, every 1.5 seconds, is quicker about asked checks and logs every slow tick. Nothing else is changed.
sed -i 's/L"api.github.com"/L"127.0.0.1"/; s/INTERNET_DEFAULT_HTTPS_PORT/8123/; s/WINHTTP_FLAG_SECURE/0/; s/WINHTTP_ACCESS_TYPE_DEFAULT_PROXY/WINHTTP_ACCESS_TYPE_NO_PROXY/' "$t/src/updates.hpp"
sed -i 's/now - last < 10000000/false/' "$t/src/main.cpp"
sed -i 's/30u \* 60u \* 1000u/1500u/; s/10u \* 1000u/1000u/; s/15u \* 1000u/1500u/' "$t/src/logic.hpp"
"$t/build.sh" "$1" || exit 1
x86_64-w64-mingw32-g++ -std=c++20 -static -I"$1/sdk/include" "$here/tests/windows_test.cpp" -o "$t/test.exe" -luser32 || exit 1
x86_64-w64-mingw32-g++ -std=c++20 -static "$here/tests/raw_test.cpp" -o "$t/raw_test.exe" -luser32 || exit 1
x86_64-w64-mingw32-g++ -shared -static "$here/tests/reader.cpp" -o "$t/reader.dll" -luser32 || exit 1
cat > "$t/server.py" <<'P'
import http.server, time
n = 0
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(s):
        global n; n += 1 # 1 and 2 are the regular ones, then the asked ones: fine, an error, no answer, fine
        b = b'{"tag_name":"v1.2.0"}' if n < 3 else b'{"tag_name":"v1.3.0"}'
        if n == 5: time.sleep(3); return
        s.send_response(500 if n == 4 else 200); s.send_header("Content-Length", str(len(b))); s.end_headers(); s.wfile.write(b)
        print("asked:", s.path, dict(s.headers), flush=True)
    def log_message(s, *a): pass
http.server.HTTPServer(("127.0.0.1", 8123), H).serve_forever()
P
python3 -I "$t/server.py" > "$t/server.log" & server=$!
Xvfb :19 -screen 0 1024x768x24 > /dev/null 2>&1 & screen=$!
trap 'kill $server $screen' EXIT
run() { env -i HOME="$HOME" PATH="$PATH" DISPLAY=:19 WINEPREFIX="${WINEPREFIX:-$HOME/.wine-addon-test}" WINEDEBUG=-all timeout 60 "${WINE:-/usr/lib/wine/wine64}" "$t/test.exe" "Z:$t/out/leonida_collectibles_addon.asi" "$@"; }
env -i HOME="$HOME" PATH="$PATH" WINEPREFIX="${WINEPREFIX:-$HOME/.wine-addon-test}" WINEDEBUG=-all timeout 60 "${WINE:-/usr/lib/wine/wine64}" "$t/raw_test.exe" || exit 1
sleep 1; run > "$t/log" 2>&1 & job=$!
for _ in $(seq 150); do grep -q MOVE "$t/log" && break; sleep .2; done
for _ in 1 2 3; do DISPLAY=:19 xdotool mousemove_relative -- 20 -10; sleep .1; done
for _ in $(seq 50); do grep -q AGAIN "$t/log" && break; sleep .1; done
for _ in 1 2 3; do DISPLAY=:19 xdotool mousemove_relative -- 20 -10; sleep .2; done
wait $job; cat "$t/log"; echo "== another game version"; run 1.0.3.0
echo "== requests"; cat "$t/server.log"
