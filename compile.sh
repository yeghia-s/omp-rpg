#!/bin/bash
pawncc -iqawno/include -iServer/qawno/include -ogamemodes/myrpg gamemodes/myrpg.pwn
cp gamemodes/myrpg.amx Server/gamemodes/myrpg.amx
echo "Compiled and copied."
