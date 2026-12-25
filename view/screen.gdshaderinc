// All shaders here calculate with light as it adds up (linear). On a computer the engine hands colours over that way and takes them back that
// way. In a browser it does neither: colours arrive as they are stored for the screen, and ALBEDO, EMISSION and the sky's COLOR are taken for
// screen colours too, so everything came out dark and garish. IN() goes around every colour that is read from a source_color uniform or
// texture or from the screen, OUT_... stands at the end of fragment(). COLOR of a mesh and BACKLIGHT are the same everywhere.
// Shaders with blend_add have no OUT_ALBEDO: a browser adds them to a picture that is in screen colours already, and there the plain value is
// about the right amount. Converted, every string of lamps would be a white streak at night.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 from_screen(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
vec3 to_screen(vec3 c) { return max(1.055 * pow(max(c, vec3(0.0)), vec3(0.416666667)) - 0.055, vec3(0.0)); }
#define IN(c_) from_screen(c_)
#define OUT_ALBEDO ALBEDO = to_screen(ALBEDO);
#define OUT_EMISSION EMISSION = to_screen(EMISSION);
#define OUT_SKY COLOR = to_screen(COLOR);
#else
#define IN(c_) (c_)
#define OUT_ALBEDO
#define OUT_EMISSION
#define OUT_SKY
#endif
