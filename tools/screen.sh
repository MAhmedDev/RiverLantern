#!/usr/bin/env bash
# Runs a command on a virtual screen: tools/screen.sh godot --path . ...
# Uses xvfb-run where it works. Inside a sandbox that refuses local sockets it talks to the screen over the sandbox's own private
# network instead; that way is only taken when there is no other network, since such a screen is open to whoever can reach it.
if python3 -I -c "import socket; socket.socket(socket.AF_UNIX)" 2> /dev/null; then exec xvfb-run -a -s "-screen 0 1600x900x24" "$@"; fi
[ "$(awk 'NR>2{print $1}' /proc/net/dev | grep -vc '^lo:')" = 0 ] || { echo "local sockets are refused and the network is shared: no safe virtual screen"; exit 1; }
for n in $(seq $((100 + $$ % 300)) 700); do
	Xvfb :$n -screen 0 1600x900x24 -nolisten unix -listen tcp -ac > /dev/null 2>&1 & X=$!
	for i in $(seq 60); do
		if (exec 3<> /dev/tcp/127.0.0.1/$((6000 + n))) 2> /dev/null && kill -0 $X 2> /dev/null; then
			DISPLAY=127.0.0.1:$n "$@"; r=$?; kill $X; exit $r
		fi
		kill -0 $X 2> /dev/null || break
		sleep .1
	done
	kill $X 2> /dev/null
done
echo "no virtual screen started"; exit 1
