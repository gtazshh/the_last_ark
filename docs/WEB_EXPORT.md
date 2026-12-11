# Web Export

The project includes the `Web` preset in `export_presets.cfg` and uses the GL Compatibility renderer. In Godot 4.7, install the matching export templates through **Editor → Manage Export Templates**, then open **Project → Export** and choose the `Web` preset. The configured output path is `build/TheLastArkWeb.zip`.

The export preset is prepared but has not been run or tested in a browser in this package build. A browser WebAssembly/WebGL 2.0 environment is required for the Web build. Multithreaded Web support is disabled to avoid requiring cross-origin isolation headers on the hosting server.
