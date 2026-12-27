#pragma once
// "nexos guard <socket>": a door between apps in a box and the screen. They get windows, keyboard and mouse like everybody else,
// but not the parts of Wayland that can film the screen, type for you or read the clipboard behind your back.
int runGuard(int argc, char **argv);
