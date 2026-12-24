shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
stencil_mode write, compare_always, 7;
// Draws nothing. Marks the pixels where the player's hero can be seen, once everything solid has been drawn.
void fragment() { ALPHA = 0.0; }
