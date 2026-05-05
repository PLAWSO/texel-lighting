shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_toon, specular_schlick_ggx, ambient_light_disabled;

uniform vec4 albedo : source_color;
uniform sampler2D texture_albedo : source_color, filter_nearest, repeat_enable;
uniform float point_size : hint_range(0.1, 128.0, 0.1);
uniform float slider : hint_range(0, 3, 0.01);

uniform sampler2D texture_normal : filter_nearest;

uniform float roughness : hint_range(0.0, 1.0);
uniform sampler2D texture_metallic : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 metallic_texture_channel;
uniform sampler2D texture_roughness : hint_roughness_r, filter_linear_mipmap, repeat_enable;

uniform float specular : hint_range(0.0, 5.0, 0.01);
uniform float metallic : hint_range(0.0, 1.0, 0.01);

uniform float cel_bands : hint_range(1.0, 10.0, 1.0) = 3.0;

uniform vec3 uv1_scale;
uniform vec3 uv1_offset;
uniform vec3 uv2_scale;
uniform vec3 uv2_offset;

varying vec4 model_position;

vec3 calculate_snapped(vec2 originalUV, vec3 originalWorldPos, vec4 texelSize){

	// Calculate difference between the original UV and the texel-center-snapped UV.
	vec2 centerUV = floor(originalUV * (texelSize.zw))/texelSize.zw + (texelSize.xy/2.0);
	vec2 dUV = (centerUV - originalUV); 

	// Calculate how much the texture coords vary over fragment space.
	// "How much does the UV change moving one pixel right and one pixel down?"
	mat2 dUVdS = mat2(dFdx(originalUV), dFdy(originalUV));

	// Invert.
	// Instead of fragment (pixel) => UV mapping, UV => fragment
	mat2 dSTdUV = inverse(dUVdS);

	// Convert the UV delta to a fragment space delta.
	// dST is how many pixels away the snapped UV is from the original UV
	vec2 dST = dSTdUV * dUV;

	// Map pixels to world space.  
	vec3 dXYZdS = dFdx(originalWorldPos);
	vec3 dXYZdT = dFdy(originalWorldPos);

	// Convert the fragment space delta to a world space delta
	vec3 dXYZ = dXYZdS * dST[0] + dXYZdT * dST[1];

	return originalWorldPos + dXYZ;
}

void vertex() {
	UV = UV * uv1_scale.xy + uv1_offset.xy;
	// model_position = vec4(VERTEX, 1.0);
}

void fragment() {
	vec2 base_uv = UV;
	SPECULAR = 5.0;
	ROUGHNESS = 0.01;
	// ATTENUATION = 1.0;
	
	vec4 albedo_tex = texture(texture_albedo, base_uv);
	ALBEDO = albedo.rgb * albedo_tex.rgb;
	//ALBEDO = NORMAL;
	
	ivec2 texSize = textureSize(texture_albedo, 0);
	// vec3 world_position = (INV_VIEW_MATRIX*vec4(VERTEX, 1.0)).xyz;
	vec3 snapped_world_pos = calculate_snapped(base_uv, VERTEX.xyz, vec4(1.0/vec2(texSize), vec2(texSize)));
	vec3 result = snapped_world_pos;
	//ALBEDO = snapped_world_pos*slider;
	// NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	LIGHT_VERTEX = snapped_world_pos;
	//NORMAL_MAP = texture(texture_normal, base_uv).rgb;
	ALBEDO = NORMAL;
	// NORMAL = texture(texture_normal, base_uv).rgb;
	//NORMAL = snapped_world_pos;	
	
}

// void light() {
// 	//DIFFUSE_LIGHT = vec3(10.0);
// 	float NdotL = dot(NORMAL, LIGHT);
// 	float light_energy = max(max(LIGHT_COLOR.r, LIGHT_COLOR.g), LIGHT_COLOR.b);
// 	vec3 light_tint = LIGHT_COLOR / max(light_energy, 0.001);
// 	float intensity = clamp(NdotL * ATTENUATION * light_energy, 0.0, 1.0);
// 	float quantized = floor(intensity * cel_bands) / cel_bands;
// 	// float quantized = max(floor(intensity * cel_bands) / cel_bands, 0.01);
// 	//if (quantized == 0.01) {
// 		//light_tint = vec3(0, 500, 0);
// 	//}
// 	DIFFUSE_LIGHT += ALBEDO * light_tint * quantized;
// 	////DIFFUSE_LIGHT = vec3(0.01);
// //
// 	////vec3 H = normalize(VIEW + LIGHT);
// 	////float NdotH = dot(NORMAL, H);
// 	////float spec = pow(max(NdotH, 0.0), 1.0 / max(ROUGHNESS * ROUGHNESS, 0.001));
// 	////float spec_quantized = step(0.5, spec * ATTENUATION);
// 	////SPECULAR_LIGHT += light_tint * spec_quantized * specular;
// }