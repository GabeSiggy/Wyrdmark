shader_type spatial;
uniform sampler2D map_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D map_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D map_orm : filter_linear_mipmap_anisotropic;
uniform sampler2D map_heat : filter_linear_mipmap;
uniform bool solar;
uniform float hit;
uniform float charge;
uniform float drag;
varying vec3 local_point;

void vertex() {
    local_point = VERTEX;
    vec3 masks = textureLod(map_heat,UV,0.0).rgb;
    if (solar) {
        float pulse = .5+.5*sin(TIME*2.2+VERTEX.y*9.);
        VERTEX.z *= 1. + masks.r*(.025*pulse+.09*charge);
    } else {
        float loose = masks.b*smoothstep(.33,.51,-VERTEX.y);
        VERTEX.z += loose*(.016*sin(TIME*2.5+VERTEX.y*41.)+.084*drag);
        VERTEX.x += loose*(.019*charge+.007*sin(TIME*3.3));
    }
}
void fragment() {
    vec3 orm = texture(map_orm,UV).rgb;
    vec3 heat = texture(map_heat,UV).rgb;
    vec3 pigment = texture(map_albedo,UV).rgb;
    float steel = orm.b * smoothstep(.6,1.,pigment.b/max(.001,pigment.r));
    float lip = (1.-smoothstep(.002,.023,abs(local_point.z)))*orm.b;
    ALBEDO = pigment + steel*vec3(.085,.095,.12) + lip*(solar ? vec3(.43,.26,.09) : vec3(.29,.32,.35));
    METALLIC = orm.b*.85;
    ROUGHNESS = max(.16,orm.g-lip*.07);
    AO = orm.r;
    AO_LIGHT_AFFECT = .51;
    NORMAL_MAP = texture(map_normal,UV).rgb;
    NORMAL_MAP_DEPTH = .77;
    float slow = TIME*1.57 + .43*sin(TIME*.87);
    float breath = .87+.2*sin(slow)+.09*sin(slow*2.61);
    // Uneven hot pockets broken up by inclusions in the baked surface.
    float veins = sin(69.*local_point.x+47.*local_point.z+slow*.78);
    float seam = sin(local_point.y*23.+veins*2.3-slow+orm.g*7.);
    float wave = clamp(.4+.35*seam+.27*veins+.17*sin(local_point.y*62.+slow+seam),0.,1.);
    float heart = smoothstep(.31,.77,heat.g);
    vec3 fire = solar ? mix(vec3(1.,.19,.006),vec3(1.,.73,.19),wave)
                      : mix(vec3(.85,.018,.002),vec3(1.,.18,.008),wave);
    fire = mix(fire,solar ? vec3(1.,.75,.24) : vec3(1.,.11,.004),heart);
    float center = .34+.66*abs(dot(NORMAL,VIEW));
    float burn = heat.r;
    if (solar) {
        float crust = smoothstep(.53,.95,heat.r+.11*seam+.09*veins);
        burn *= mix(.13,1.,max(heart,crust));
        fire = mix(vec3(.76,.075,.002),fire,max(heart,crust));
        ALBEDO *= mix(1.,.52,heat.r*(1.-heart));
    }
    EMISSION = fire*burn*center*(breath*(.49+1.07*wave+heart*1.9)+2.4*charge+6.*hit);
}
