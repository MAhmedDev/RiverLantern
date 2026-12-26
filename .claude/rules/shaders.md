---
paths:
  - "view/**/*.gdshader"
  - "view/**/*.gdshaderinc"
---
# Shaders

- Include `view/screen.gdshaderinc`: `IN()` round every colour that is read, `OUT_...` at the end. Shaders with `blend_add` have no `OUT_ALBEDO`.
- `instance uniform` only for what really differs from object to object: a browser has room for 256 such objects, later ones read 0 without an error.
- A texture made in code without smaller copies is read with `filter_linear`, not `filter_linear_mipmap`.
- At most 12 textures. Reading depth or the screen costs a copy in the browser: do without there (`#if CURRENT_RENDERER == RENDERER_COMPATIBILITY`).
- A new shader goes into the list in `view/warmup.gd`.
- Look at it on the computer and in the browser (`browser-build` skill), by day and at night.
