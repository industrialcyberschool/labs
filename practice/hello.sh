#!/usr/bin/env bash
# Practice script for the permissions episode. It ships WITHOUT execute permission, on purpose:
# ./practice/hello.sh says "Permission denied" until you run: chmod +x practice/hello.sh
# Afterwards git status shows a mode change on this file. That is expected: git restore practice/hello.sh undoes it.
echo "Hello from the practice script. It ran, so it has execute permission now."
