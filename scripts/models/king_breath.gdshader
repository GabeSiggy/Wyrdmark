shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform float flare;
void fragment(){
    float t = TIME*3.1;
    float y = UV.y;
    float x = UV.x*2.-1.;
    float drift = sin(7.*y-t)*.12+sin(15.*y-t*1.7)*.06;
    x += y*drift;
    float w = .54+.16*flare+.09*sin(t*1.3);
    float flame = 0.;
    for(int i=-1;i<=1;i++){
        float k = float(i);
        float length_y = .81+.13*sin(t*.7+k*4.)-.15*abs(k)+flare*.13;
        float width = w*(1.-smoothstep(.01,length_y,y));
        float d = abs(x-k*.26*sin(y*3.8)-y*.15*sin(k*5.+y*11.-t));
        flame += pow(max(0.,1.-d/max(.001,width)),2.)*width;
    }
    ALBEDO = mix(vec3(.008,.16,1.),vec3(.13,.78,1.),smoothstep(.16,1.,flame))*(1.4+flare);
    ALPHA = smoothstep(.0,.12,y)*min(1.,flame*1.42)*(1.-smoothstep(.68,1.,y));
}
