shader_type canvas_item;

// Pixel bounds in environment_details.svg: bulbs, tree star and lamp shades.
bool inside(vec2 point, vec4 bounds) {
	return all(greaterThanEqual(point, bounds.xy)) && all(lessThan(point, bounds.zw));
}

void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	bool bulb = false;
	for (int i = 0; i < 6; i++) {
		float x = float(i) * 30.0;
		float kitchen_y = 68.0;
		if (i == 1) kitchen_y = 72.0;
		if (i == 2 || i == 4) kitchen_y = 69.0;
		if (i == 3) kitchen_y = 73.0;
		if (i == 5) kitchen_y = 65.0;
		float bedroom_y = 281.0;
		if (i == 1 || i == 3) bedroom_y = 285.0;
		if (i == 5) bedroom_y = 277.0;
		bulb = bulb || inside(pixel, vec4(526.0 + x, kitchen_y, 531.0 + x, kitchen_y + 7.0));
		bulb = bulb || inside(pixel, vec4(276.0 + x, bedroom_y, 281.0 + x, bedroom_y + 7.0));
	}
	bulb = bulb || inside(pixel, vec4(892.0, 401.0, 895.0, 404.0));
	bulb = bulb || inside(pixel, vec4(906.0, 407.0, 909.0, 410.0));
	bulb = bulb || inside(pixel, vec4(888.0, 414.0, 891.0, 417.0));
	bulb = bulb || inside(pixel, vec4(904.0, 419.0, 907.0, 422.0));
	bulb = bulb || inside(pixel, vec4(895.0, 427.0, 898.0, 430.0));
	bulb = bulb || inside(pixel, vec4(912.0, 432.0, 915.0, 435.0));
	bulb = bulb || inside(pixel, vec4(895.0, 376.0, 910.0, 390.0));
	bulb = bulb || inside(pixel, vec4(422.0, 171.0, 446.0, 185.0));
	bulb = bulb || inside(pixel, vec4(504.0, 414.0, 529.0, 429.0));
	bulb = bulb || inside(pixel, vec4(41.0, 296.0, 66.0, 310.0));
	if (bulb) {
		COLOR.rgb *= 0.22;
	}
}
