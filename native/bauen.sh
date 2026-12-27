#!/bin/sh
# Baut libomg.so unter Linux; g++ mit C++17 genügt.
cd "$(dirname "$0")" && mkdir -p ../game/native && g++ -std=c++17 -O3 -fPIC -shared -fvisibility=hidden -static-libstdc++ init.cpp population.cpp worldgen.cpp -o ../game/native/libomg.so && echo "fertig: game/native/libomg.so"
