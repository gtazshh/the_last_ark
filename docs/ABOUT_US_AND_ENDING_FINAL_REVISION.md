# About Us and Ending UI revision

## About Us
- About button opens `scenes/AboutUs.tscn`, a full-screen page rather than a small modal popup.
- Page follows the supplied reference poster: MEET THE MAKER / DEVELOPER, two developer photos and details, Practicum Assistant names/NIMs, Course Instructor name/NIP, and Universitas Negeri Malang.
- Portrait photos were cropped from the supplied About reference image and copied to `assets/ui/about_developer_azam.png` and `assets/ui/about_developer_ade.png`.
- Text labels, cards, portraits, and background are separate Godot scene nodes for editing. The top-right X button and Esc return to Main Menu.

## Ending
- Removed the top banner in the supplied screenshot completely: no `THE LAST ARK / EPILOGUE`, `FRAME 01/03`, or `FINAL SCORE` bar remains.
- Ending artwork and the three dialogue slides remain unchanged.

## Stage speakers
- All Stage 2 and Stage 3 dialogue responses now use `SHIP AI` as the speaker, including hazard, diagnostics, Fuse, scanner, tool-required and system-status confirmations.
