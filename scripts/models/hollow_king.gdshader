shader_type spatial;
uniform sampler2D map_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D map_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D map_orm : filter_linear_mipmap_anisotropic;
uniform sampler2D map_heat : filter_linear_mipmap;
uniform float hit;
uniform float charge;
uniform float drag;
varying vec3 p;
void vertex(){
    p = VERTEX;
    float loose = textureLod(map_heat,UV,0.).b;
    VERTEX.z += loose*(.008*sin(TIME*2.2+p.y*31.)+.04*drag);
}
void fragment(){
    vec3 orm = texture(map_orm,UV).rgb;
    vec3 heat = texture(map_heat,UV).rgb;
    vec3 pigment = texture(map_albedo,UV).rgb;
    float iron = orm.b*smoothstep(.65,1.,pigment.b/max(.001,pigment.r));
    ALBEDO = pigment+iron*vec3(.048,.068,.098);
    METALLIC = orm.b*.89;
    ROUGHNESS = orm.g;
    AO = orm.r;
    AO_LIGHT_AFFECT = .58;
    NORMAL_MAP = texture(map_normal,UV).rgb;
    NORMAL_MAP_DEPTH = .8;
    float time = TIME*1.72+.47*sin(TIME*.73);
    float curl = sin(p.y*43.+2.*sin(62.*p.x+time)+time*2.);
    float strength = 1.2+.26*sin(time)+.17*curl;
    vec3 blue = mix(vec3(.008,.16,1.),vec3(.09,.63,1.),smoothstep(-1.,1.,curl+heat.g));
    float socket = length(vec2(abs(p.x)-.0555,p.y-1.09));
    float well = mix(1.,1.-.98*smoothstep(.003,.028,socket),heat.g);
    ALBEDO *= 1.-heat.g*.88;
    EMISSION = blue*heat.r*well*(strength*(.68+.68*heat.g)+charge*2.8+hit*6.);
}
