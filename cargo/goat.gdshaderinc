// The movements of a goat, worked out from where each point lies in the standing goat: x forward, y up,
// middle of the goat at zero, ground at -0.33.

// How far through a step (in turns), how far the legs swing, how far they reach out for a leap, how low it crouches.
instance uniform vec4 gait = vec4(0.0);
// Where the head turns (left, up), and the tail.
instance uniform vec3 look = vec3(0.0);

vec2 turned(vec2 v, float a) {
	float s = sin(a), c = cos(a);
	return vec2(c * v.x - s * v.y, s * v.x + c * v.y);
}

void pose(inout vec3 p, inout vec3 n) {
	vec3 r = p;
	bool front = r.x > -0.05;
	float leg_x = front ? 0.212 : -0.305;
	float leg = smoothstep(0.07, -0.05, r.y) * smoothstep(0.16, 0.10, abs(r.x - leg_x));
	float phase = TAU * (gait.x + (front == (r.z > 0.0) ? 0.0 : 0.5));
	float lift = max(cos(phase), 0.0) * gait.y;
	float knee = (front ? -1.9 : 1.5) * lift + (front ? -0.9 : 1.1) * gait.w - (front ? 0.5 : 0.0) * max(gait.z, 0.0);
	float hip = sin(phase) * gait.y + (front ? 0.95 : -0.85) * gait.z + (front ? 0.45 : -0.5) * gait.w;
	vec2 joint = vec2(front ? 0.212 : -0.338, -0.115);
	float low = leg * smoothstep(-0.08, -0.15, r.y) * knee;
	p.xy = joint + turned(p.xy - joint, low);
	n.xy = turned(n.xy, low);
	vec2 top = vec2(leg_x, 0.09);
	p.xy = top + turned(p.xy - top, leg * hip);
	n.xy = turned(n.xy, leg * hip);
	p.y -= gait.w * 0.055 + lift * 0.0;

	float along = dot(r.xy - vec2(0.27, 0.25), vec2(0.62, 0.78));
	float neck = smoothstep(0.0, 0.17, along);
	vec3 nape = vec3(0.31, 0.30, 0.0);
	p -= nape;
	p.xy = turned(p.xy, neck * look.y);
	n.xy = turned(n.xy, neck * look.y);
	p.xz = turned(p.xz, neck * look.x);
	n.xz = turned(n.xz, neck * look.x);
	p += nape;

	float tail = smoothstep(-0.40, -0.44, r.x) * smoothstep(0.22, 0.26, r.y);
	p.z += tail * look.z * (r.y - 0.24) * 1.4;
}
