shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D finish : filter_linear_mipmap_anisotropic;
uniform sampler2D heat : filter_linear_mipmap;
uniform float charge;
uniform float hit;
uniform float drag;
varying vec3 point;
void vertex() {
    point=VERTEX;
    vec3 channels=textureLod(heat,UV,0.0).rgb;
    VERTEX.z*=1.0+.73*smoothstep(.25,.85,channels.g);
    float ends=channels.b * smoothstep(.045,.17,VERTEX.x);
    VERTEX.z+=ends*(.012*sin(TIME*2.1+VERTEX.y*40.)+.07*drag);
    VERTEX.y-=ends*.037*charge;
}
void fragment() {
    vec3 mask=texture(heat,UV).rgb;
    vec3 packed_data=texture(finish,UV).rgb;
    float phase=TIME*1.67+.48*sin(TIME*.67);
    float breath=.86+.24*sin(phase)+.09*sin(phase*2.57);
    float flow=.5+.5*sin(34.*point.y+sin(point.x*52.-TIME*2.4)+TIME*2.2);
    vec3 c=mix(vec3(1.,.205,.023),vec3(.035,.70,.99),smoothstep(.24,.72,mask.g));
    vec3 dye=texture(pigment,UV).rgb;
    float steel=packed_data.b*smoothstep(.72,1.,dye.b/max(dye.r,.003));
    float lip=steel*(1.-smoothstep(.003,.023,abs(point.z)));
    ALBEDO=mix(dye,vec3(.20,.238,.29)+dye*.7,steel)+vec3(.39,.42,.45)*lip;
    float bone=(1.-packed_data.b)*smoothstep(.28,.48,dye.r);
    float edge_noise=fract(sin(dot(floor(point.xy*486.),vec2(19.91,93.03)))*24378.);
    ALBEDO*=mix(1.,.53+.46*packed_data.r,bone);
    ALBEDO+=steel*(.13+.13*edge_noise)*lip;
    AO=packed_data.r;
    AO_LIGHT_AFFECT=.56;
    ROUGHNESS=packed_data.g;
    METALLIC=packed_data.b*(1.-steel*.21);
    NORMAL_MAP=texture(relief,UV).rgb;
    NORMAL_MAP_DEPTH=.78;
    float fire=.58+.42*sin(point.x*97.+TIME+3.*sin(point.z*128.+point.y*71.-TIME*.7));
    float eye=smoothstep(.25,.8,mask.g);
    float rim=pow(1.-abs(dot(NORMAL,VIEW)),2.);
    EMISSION=c*mask.r*(breath*(.18+1.45*flow+.53*fire)+2.7*charge+8.*hit)*(1.-.84*rim)*(1.-.14*eye);
}
