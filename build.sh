#!/bin/bash
set -eu
mkdir -p bin
clang -O3 -fobjc-arc -framework Foundation -framework Metal -framework CoreGraphics -framework ImageIO engine.m -o bin/film
