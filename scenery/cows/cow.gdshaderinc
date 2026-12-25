// The movements of a cow, worked out from where each point lies in the standing cow: x forward, y up,
// the ground at zero.

// How deep she grazes, and how she breathes.
instance uniform vec2 ease = vec2(0.0);
// Where the head turns (left, up), the tail, and the jaw.
instance uniform vec4 look = vec4(0.0);
instance uniform float who = 0.0;

vec2 turned(vec2 v, float a) {
	float s = sin(a), c = cos(a);
	return vec2(c * v.x - s * v.y, s * v.x + c * v.y);
}

void pose(inout vec3 p, inout vec3 n, float part) {
	vec3 r = p;
	// The flanks move as she breathes.
	p.z *= 1.0 + 0.012 * ease.y * smoothstep(0.55, 0.0, abs(r.x + 0.1)) * smoothstep(0.6, 0.8, r.y);

	float along = dot(r.xy - vec2(0.50, 1.02), vec2(0.93, 0.37));
	float neck = smoothstep(0.02, 0.42, along);
	if (part > 0.8) {
		neck = 0.62;
	}
	float head = smoothstep(0.50, 0.62, along) * (1.0 - step(0.8, part));
	vec2 poll = vec2(1.02, 1.36);
	// The jaw goes round when she chews.
	float jaw = head * smoothstep(0.02, -0.05, dot(r.xy - vec2(1.10, 1.24), vec2(0.62, 0.78)) + 0.05);
	p.y -= jaw * 0.012 * (0.5 + 0.5 * sin(look.w));
	p.z += jaw * 0.010 * cos(look.w);
	float nod = head * (ease.x * 0.62 + look.y * 0.4);
	p.xy = poll + turned(p.xy - poll, nod);
	n.xy = turned(n.xy, nod);
	vec3 nape = vec3(0.52, 1.10, 0.0);
	float bow = neck * (look.y * 0.6 - ease.x * 1.30);
	p -= nape;
	p.xy = turned(p.xy, bow);
	n.xy = turned(n.xy, bow);
	p.y -= neck * ease.x * 0.10;
	p.xz = turned(p.xz, neck * look.x);
	n.xz = turned(n.xz, neck * look.x);
	p += nape;

	float tail = smoothstep(-0.885, -0.93, r.x) * smoothstep(1.15, 0.95, r.y);
	p.z += tail * look.z * (1.15 - r.y) * 0.9;
	p.x -= tail * abs(look.z) * (1.15 - r.y) * 0.25;
}
