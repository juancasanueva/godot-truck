shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// A flock drawn twice: once sitting and once flying. Each bird has its moment to change from one to the other.
// Vertex colours: red is how far out on a wing, green what a part is made of.

uniform bool flying = false;
// Birds that wheel in the sky and never come down.
uniform bool wheeling = false;
uniform vec3 back : source_color = vec3(0.02);
uniform vec3 belly : source_color = vec3(0.02);
uniform vec3 bill : source_color = vec3(0.8, 0.5, 0.05);
// Seconds since the flock was startled.
instance uniform float since = -1.0;

varying float part;
varying float under;

mat2 turn(float a) {
	return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}

void vertex() {
	part = COLOR.g;
	under = VERTEX.y;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	float delay = INSTANCE_CUSTOM.x;
	float one = INSTANCE_CUSTOM.y;
	float two = INSTANCE_CUSTOM.z;
	float t = since - delay;
	vec3 off = vec3(0.0);
	if (flying) {
		float clock = wheeling ? TIME + one * 60.0 : max(t, 0.0);
		float beat = wheeling ? 2.6 : mix(6.4, 4.6, smoothstep(0.0, 2.0, clock));
		// Now and then it only glides.
		float work = wheeling ? smoothstep(0.55, 0.75, sin(clock * 0.37 + two * 9.0)) : mix(1.0, smoothstep(-0.3, 0.2, sin(clock * 1.9 + two * 6.0)), smoothstep(1.6, 2.6, clock));
		float flap = clock * beat * TAU + two * TAU;
		float side = sign(VERTEX.z);
		float inner = (sin(flap) * 0.82 * work + 0.16) * smoothstep(0.0, 0.06, COLOR.r);
		float outer = (sin(flap - 0.9) * 0.62 * work - 0.10 * work) * smoothstep(0.34, 0.62, COLOR.r);
		vec2 elbow = vec2(0.012, 0.21 * side);
		p.yz = elbow + turn(-outer * side) * (p.yz - elbow);
		vec2 shoulder = vec2(0.012, 0.03 * side);
		p.yz = shoulder + turn(-inner * side) * (p.yz - shoulder);
		p.y += -sin(flap) * 0.018 * work;
		if (wheeling) {
			float wide = 9.0 + 7.0 * two;
			float a = clock * (4.6 + one) / wide;
			off = vec3(cos(a) * wide, sin(a * 0.31 + one * 6.0) * 2.0, -sin(a) * wide);
			p.yz = turn(0.38) * p.yz;
			p.xz = turn(-(a + PI * 0.5)) * p.xz;
			n.xz = turn(-(a + PI * 0.5)) * n.xz;
		} else {
			float way = (one - 0.5) * 1.5;
			float speed = 7.0 + 2.5 * two;
			float gone = clock - 0.4 * (1.0 - exp(-clock / 0.4));
			float bend = way + 0.16 * gone * (two - 0.35);
			off = vec3(cos(bend) * speed * gone, 3.1 * (1.0 - exp(-clock * 1.5)) + 1.05 * clock + 0.25 * sin(clock * 2.3 + two * 6.0), 0.0);
			off.z = -sin(bend + 0.55) * speed * gone * 0.8;
			p.xy = turn(0.55 * exp(-clock * 0.9)) * p.xy;
			p.xz = turn(-(bend + 0.35)) * p.xz;
			n.xz = turn(-(bend + 0.35)) * n.xz;
			p *= step(0.0, t) * smoothstep(11.0, 9.0, clock);
		}
	} else {
		// Sitting: it pecks, looks up, and turns round with a hop.
		float clock = TIME * (0.8 + 0.4 * one) + two * 40.0;
		float alarm = smoothstep(-0.35, 0.0, t) * step(0.0, since);
		float peck = smoothstep(0.35, 0.6, sin(clock * 0.9)) * (0.5 + 0.5 * sin(clock * 9.0)) * (1.0 - alarm);
		float bow = -0.85 * peck;
		p.xy = turn(bow) * (p.xy + vec2(0.0, 0.05)) - vec2(0.0, 0.05);
		float spin = floor(clock * 0.23) + smoothstep(0.90, 1.0, fract(clock * 0.23));
		float hop = sin(PI * smoothstep(0.90, 1.0, fract(clock * 0.23)));
		p.xz = turn(spin * 2.1 + one * TAU) * p.xz;
		n.xz = turn(spin * 2.1 + one * TAU) * n.xz;
		p.y += hop * 0.05;
		p *= step(t, 0.0);
	}
	VERTEX = p + off;
	NORMAL = n;
}

void fragment() {
	vec3 color = mix(belly, back, smoothstep(-0.035, 0.015, under));
	ROUGHNESS = 0.48;
	if (part > 0.9) {
		color = vec3(0.005);
		ROUGHNESS = 0.08;
	} else if (part > 0.3) {
		color = bill;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = color;
	SPECULAR = 0.4;
}
