---
type: Architecture
title: Object model
description: mindbrix's own objects, structs crossing as their fields, Apple objects as addresses, the list delegate and the update block.
resource: src/runtime.m
tags: [mindbrix, object-model]
status: draft
generated: { by: claude-opus/5.5, at: 2026-12-13T00:00:00Z }
---

# Object model

- Depends on no extension: no `ZEND_MOD_REQUIRED`, no other extension's headers. Loads alone and beside ext-appkit; neither knows the other.
- `src/runtime.m`: each class is a root class with one handler set. A PHP object holds one retained Objective-C object; a per-request table keyed by address answers the same PHP object for the same native object, so `fromPointer($x->pointer())` is `$x`. `new` is refused.
- Bodies in `MINDBRIX_BEGIN`/`MINDBRIX_END`: an NSException becomes `MindbrixException`. Inits: `[[called alloc] init…]`, boxed, released. Manual retain/release Objective-C; vendored Objective-C++ is ARC, C++17, as upstream.
- Rasterizer's getters for `path`, `color` and `clipPath` answer a new wrapper over the same C++ value each call, so they box as new objects; compare their contents, not identity.
- Structs: `CGAffineTransform` six floats `a, b, c, d, tx, ty`; `CGRect` four; `CGPoint` two; `NSRange` two ints, negative refused. Answered as lists.
- Apple objects by int address: `CGColorRef`, `CGImageRef`, `CGPathRef`/`CGMutablePathRef` checked with `CFGetTypeID`, `NSAttributedString *` with `isKindOfClass:`. 0 is a ValueError, the wrong type a TypeError. The caller holds the object while the address crosses; a temporary whose PHP box dies before the receiver retains it is freed (the FiniteGeometryTest child once crashed this way).
- `NSURL` is a URL string; refused when NSURL cannot parse it or it has no path, since Rasterizer opens `url.path.UTF8String`.
- List delegate: `setListDelegate(int)` takes the address of an object conforming to `RASceneListDelegate`, 0 for none; held weakly by the view. MINIT references `@protocol(RASceneListDelegate)` so the runtime has it.
- Update block (`RADrawUpdateBlock`, NS_NOESCAPE): a block calling the PHP callable inline; see [safety](/architecture/safety.md).
- History: until 2026-12-13 mindbrix required ext-appkit, extended its `NSObject`/`NSView` and took its value classes. A `CGAffineTransform` class declared by both clashed in PHP's class table (2026-12-11); taking appkit's tied the two together, so the binding was moved onto its own object model.
