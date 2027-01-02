shader_type spatial;
uniform sampler2D map_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D map_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D map_orm : filter_linear_mipmap_anisotropic;
uniform sampler2D map_heat : filter_linear_mipmap;
uniform float charge;
uniform float hit;
uniform float drag;
varying vec3 p;
void vertex(){
    p = VERTEX;
    vec3 mask = textureLod(map_heat,UV,0.).rgb;
    float grasp = smoothstep(.68,.98,sin(TIME*1.47+.76*sin(TIME*.83)+p.y*6.));
    float joint = mask.g*(1.-smoothstep(.05,.26,abs(p.x)));
    VERTEX.z -= sign(p.z)*joint*.007*grasp;
    VERTEX.x += joint*.005*grasp*sign(-p.x);
    float slack = mask.b*smoothstep(.045,.23,p.x);
    VERTEX.z += slack*(.038*drag+.012*sin(TIME*2.2+14.*p.y));
}
void fragment(){
    vec3 orm = texture(map_orm,UV).rgb;
    vec3 pigment = texture(map_albedo,UV).rgb;
    float iron = orm.b*smoothstep(.68,.95,pigment.b/max(.001,pigment.r));
    ALBEDO = pigment+iron*vec3(.064,.068,.073);
    ROUGHNESS = orm.g;
    METALLIC = orm.b*.87;
    AO = orm.r;
    AO_LIGHT_AFFECT = .55;
    NORMAL_MAP = texture(map_normal,UV).rgb;
    NORMAL_MAP_DEPTH = .93;
    float vein = texture(map_heat,UV).r;
    float pulse = TIME*1.47+.76*sin(TIME*.83);
    float flow = .5+.5*sin(p.y*25.-pulse*1.5+sin(p.x*34.-pulse));
    float light = .53+.32*sin(pulse)+1.5*flow*flow+charge*2.6+hit*8.;
    EMISSION = vec3(.065,1.,.34)*vein*light;
}
