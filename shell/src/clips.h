#pragma once
// "nexos clip": keeps what you copy, for the clipboard history. Lives in memory only and is gone when you sign out; pinned things are kept.
int runClip(int argc, char **argv);
// "nexos rects": where the open windows are, one "x,y wxh name" per line, for picking one with the mouse
int runRects();
