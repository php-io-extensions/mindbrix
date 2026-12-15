# Security Policy

## Supported versions

ext-mindbrix is pre-1.0. No 0.x release receives security fixes or advisories; fixes land in the
next release line. Security support starts with 1.0.

| Version | Security fixes |
|---------|----------------|
| < 1.0   | No             |

## Reporting a vulnerability

Please don't open a public issue for a security problem.

Report it privately through GitHub: the **Report a vulnerability** button on the
[php-io-extensions/mindbrix](https://github.com/php-io-extensions/mindbrix) repository's **Security** tab.
If that isn't available, email **info@projectsaturnstudios.com**.

Include what you found, the affected version, your macOS version and Mac, PHP build (NTS or ZTS),
and steps to reproduce (`php --ri mindbrix` shows the extension version and the Rasterizer commit
it carries).

A defect in mindbrix/Rasterizer itself belongs with that project. Report it here as well when
ext-mindbrix should guard against it.

## Security model

- **Objects.** Every Rasterizer object is a mindbrix object: retained while PHP holds it,
  released when PHP lets go, never freed under a live wrapper.
- **Addresses.** An Apple object given by address (a `CGColorRef`, `CGImageRef`, `CGPathRef` or
  `NSAttributedString *`) is checked against its CF type ID or Objective-C class before use, and 0 is
  refused. The address is trusted to be live: the caller holds the object while it crosses.
  `fromPointer()` and `setListDelegate()` trust their address to hold the named kind of object. An `RADraw` handed to an update block
  is the scene's draw only during that call; Rasterizer detaches one kept afterwards, so it edits
  its own copy, not freed scene memory.
- **Exceptions.** An Objective-C exception Rasterizer raises (adding to a scene while its draws are
  being updated) is caught inside the call and becomes `MindbrixException`; none unwinds through PHP.
- **Callbacks.** The update block's callable runs inline on the calling thread. The list delegate is
  called from the view's display on the main thread, which is PHP's thread under AppKit. No PHP runs
  on Metal's threads.
- **Files.** `addSvgFromUrl()`, `addPdfFromUrlPageIndex()` and `pdfPageCountFromUrl()` read the
  file a URL string names with Rasterizer's own parsers (NanoSVG, and Rasterizer's PDF reader); a
  URL with no path is refused. They do not apply PHP's `open_basedir`: do not pass untrusted
  paths in a sandboxed deployment. A crafted SVG or PDF is parsed by vendored C/C++ that has not
  been audited here; the crash sweep (`tools/sweep.php`) feeds it only missing, empty and
  non-document files.
- **Curve subdivision.** Upstream Rasterizer (`58ffc36`, `2f57db8`, and `2be4bc16` before them) loops forever, growing memory until the
  process is killed, on non-finite curve geometry: INF or NaN coordinates, or Metal-path device
  coordinates from about 1e19. ext-mindbrix fixes `GeometryWriter::Cubic`/`Quadratic` in its vendored
  copy and also refuses non-finite geometry at the binding (`ValueError`). Strokes on `fixes` still
  hang at that scale: `Outliner::Cubic` is a new override and is not patched. Details in
  `.okf/architecture/safety.md`.
- **Shaders.** The Metal shaders are compiled at run time from source compiled into the extension
  (`src/shaders.inc`); nothing is loaded from disk.
