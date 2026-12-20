// Материал сферы для демонстрации горячей перезагрузки.
const vec3 accent = vec3(0.10, 0.94, 0.92);

vec3 compute_lighting(vec3 base, vec3 normal, vec3 view_dir, vec3 light_dir) {
    vec3 n=normalize(normal), v=normalize(view_dir), l=normalize(light_dir);
    float diffuse = max(dot(n,l),0.);
    vec3 sky = mix(vec3(.15,.16,.36),vec3(.86,.95,1.),n.y*.5+.5);
    vec3 r=reflect(-v,n);
    float rim=pow(1.-clamp(dot(n,v),0.,1.),2.6);
    float strip=pow(max(0.,1.-abs(r.y-.5)),19.);
    vec3 color=base*(sky*.64+.7*diffuse)+vec3(.12,.25,.36)*strip;
    color+=vec3(1.,.57,.23)*pow(max(0.,-n.x*.85+n.y*.38),4.)*.83;
    color+=vec3(1.,.91,.73)*pow(max(dot(n,normalize(l+v)),0.),57.)*.87;
    return color+rim*mix(vec3(1.,.49,.17),accent,smoothstep(-.3,.3,n.x));
}
vec3 shader_orb_pattern(vec3 normal, vec3 p, float t) {
    vec3 n=normalize(normal);
    float w=4.*n.y+1.6*n.x+sin(t*.72+n.z*3.+p.x)*.58;
    for(int i=1;i<=4;i++) w+=sin(w*2.+n.x*float(i)*3.-t*.57)*(.58/float(i));
    float band=sin(w*4.);
    vec3 c=mix(vec3(.075,.025,.27),accent,smoothstep(-.77,.84,band));
    return c+vec3(1.,.68,.22)*pow(1.-abs(band),6.);
}
