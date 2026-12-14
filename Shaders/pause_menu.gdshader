shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

// Controla qué tan grandes se ven los píxeles de fondo al pausar
uniform float resolucion_vertical : hint_range(60.0, 480.0) = 180.0;
// Color del velo (blanco/gris claro por defecto)
uniform vec4 color_velo : source_color = vec4(0.88, 0.90, 0.92, 1.0);
// Qué tanto cubre el velo blanco (0.0 = transparente, 1.0 = blanco sólido)
uniform float intensidad_velo : hint_range(0.0, 1.0) = 0.45;
// Qué tanto apaga los colores del fondo (0.0 = color normal, 1.0 = blanco y negro)
uniform float desaturacion : hint_range(0.0, 1.0) = 0.6;
// Granulado retro estilo dithering PS1/PS2
uniform float grano_retro : hint_range(0.0, 0.15) = 0.04;

void fragment() {
	// 1. Pixelar la pantalla detrás del menú
	vec2 tamanio = 1.0 / SCREEN_PIXEL_SIZE;
	float aspecto = tamanio.x / tamanio.y;
	vec2 rejilla = vec2(resolucion_vertical * aspecto, resolucion_vertical);
	vec2 uv_pixel = floor(SCREEN_UV * rejilla) / rejilla;
	
	vec3 fondo = texture(screen_texture, uv_pixel).rgb;
	
	// 2. Desaturar un poco el fondo para que los botones blancos resalten mejor
	float gris = dot(fondo, vec3(0.299, 0.587, 0.114));
	fondo = mix(fondo, vec3(gris), desaturacion);
	
	// 3. Añadir un patrón de trama (dithering) sutil por píxel
	vec2 coord_pixel = floor(SCREEN_UV * rejilla);
	float trama = mod(coord_pixel.x + coord_pixel.y, 2.0) * 2.0 - 1.0;
	fondo += trama * grano_retro;
	
	// 4. Mezclar con el velo blanco
	vec3 color_final = mix(fondo, color_velo.rgb, intensidad_velo);
	
	COLOR = vec4(color_final, 1.0);
}