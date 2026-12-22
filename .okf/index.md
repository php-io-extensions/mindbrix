---
okf_version: "0.2"
---

# ext-mindbrix

1:1 PHP bindings of mindbrix/Rasterizer (commit 58ffc36, its `fixes` branch; vendored, one local fix for a curve-subdivision hang), a Metal vector renderer, on its own object model; depends on no other extension. Version 0.12.0. macOS 14+ only. PHP 8.4, 8.5 and 8.6, NTS + ZTS.

# API

* [Bindings](api/bindings.md) — 86 methods over RAPaint, RAPath, RADraw, RAScene, RASceneList, RasterizerView; three enums; `MindbrixException`; Core Graphics structs as their fields, Apple objects by address.

# Architecture

* [Shaders](architecture/shaders.md) — why and how the Metal library is compiled from source at run time.
* [Object model](architecture/object-model.md) — its own objects, structs as fields, Apple objects by address, the list delegate, the update block.
* [Safety and threads](architecture/safety.md) — what Rasterizer guards itself, exceptions, bailouts, threads, files.

# Runbooks

* [Build, install, test](runbooks/build.md) — Mac NTS/ZTS, the native render check, the crash sweep.
