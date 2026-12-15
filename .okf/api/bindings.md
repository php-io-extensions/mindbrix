---
type: API Reference
title: Bindings
description: Every class, selector and enum of Rasterizer's public headers as PHP, and the naming rules.
resource: stubs/RasterizerAPI.stub.php
tags: [mindbrix, rasterizer, api]
status: draft
generated: { by: claude-opus/5.5, at: 2026-11-13T00:00:00Z }
sources:
  - id: api-h
    resource: lib/Rasterizer/Package/Sources/RasterizerObjC/include/RasterizerAPI.h
    title: RasterizerAPI.h
  - id: view-h
    resource: lib/Rasterizer/Package/Sources/RasterizerObjC/include/RasterizerView.h
    title: RasterizerView.h
---

# Bindings

Bound: all of `RasterizerAPI.h`[^api-h] and `RasterizerView.h`[^view-h]. Not bound: the C++ core (`Ra::`), not public API.

| Class | Methods |
|---|---|
| `RAPaint` | `init`, gray/HSV/RGB/CGColor/CGImage inits, linear and radial gradients (8) |
| `RAPath` | `init`, rect/ellipse/rounded-rect/CGPath inits, segments, `close`, adds, `writeToCGPath`, `bounds`, `dashedCopyWithPhaseLengths` (17) |
| `RADraw` | `init`, `initWithPathCtmColor`, 12 property getter/setter pairs (26) |
| `RAScene` | `init`, `bounds`, `count`, `addDraw`, `addImageCtm`, fill, stroke, text, PDF count/import, SVG import, `updateDrawsInRangeUsingBlock` (12) |
| `RASceneList` | `init`, `initWithScene`, `bounds`, ctm, clear colour, four flags, `addList`, `addScene`, `addSceneCtmClip` (18) |
| `RasterizerView` | `initWithFrame`, `listDelegate`/`setListDelegate`, `useCG`/`setUseCG` (5) |
| `MindbrixException` | an NSException Rasterizer raises |

Enums `RACapStyle`, `RAJoinStyle` (`MITER`, `ROUND`, `BEVEL`), `RABlendMode`: int-backed, cases upper case without prefix, values `_Static_assert`-checked.

# Naming

- One method per selector, keywords joined camelCase: `moveTo:y:` → `moveToY()`.
- `init…` static, returns the called class; `init()` is the inherited `-init` each class is made with upstream.
- Properties: getter = property name, setter = `set…`.

# Values

Every class is a root class with `pointer()` and `fromPointer()`. `CGAffineTransform` → six floats `a, b, c, d, tx, ty`; `CGRect` → four floats `x, y, width, height`; `CGPoint` → two floats; `NSRange` → two ints; answered as lists of those fields. `CGColorRef`, `CGImageRef`, `CGPathRef`, `CGMutablePathRef`, `NSAttributedString *` → int address checked against the CF type ID or class (0 ValueError, wrong type TypeError). `NSURL` → URL string with a path. List delegate → address, 0 none. `NSArray<RAPaint *>` → list of RAPaint; `NSArray<NSNumber *>` → list of int|float. `CGRectNull` = `INF, INF, 0, 0`.

Geometry must be finite: non-finite path coordinates, shape rects, corner sizes, transform fields, stroke widths and dashes raise `ValueError` ([safety](/architecture/safety.md)).

A draw's `width` is 0 to fill, less than 0 for a device-space width, greater than 0 for a user-space width. `writeToCGPath` takes a `CGMutablePathRef`'s address, checked against `CGPathGetTypeID()`.

Upstream behaviour passed through: a path's `bounds()` is empty until a scene validates it; `dashedCopy` with fewer than two lengths answers the path itself; mismatched gradient counts leave a default paint; `addImageCtm` ignores non-image paints.
