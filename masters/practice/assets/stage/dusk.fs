#version 330
// Height at the waterline is zero. Reflection samples the same landscape.
uniform vec4 phase; // time, light, horizon, moon x
out vec4 finalColor;
float hash(vec2 p) {
    vec3 a = fract(p.xyx * vec3(.1031,.1030,.0973));
    a += dot(a,a.yzx + 33.33);
    return fract((a.x + a.y)*a.z);
}
float noise(vec2 p) {
    vec2 i=floor(p), f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
               mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float ridge(float x,float seed) {
    vec2 p=vec2(x,seed);
    return noise(p)*.76 + noise(p*2.7)*.30 + noise(p*7.1)*.12 +
           noise(p*18.)*.047 + noise(p*47.)*.022 + noise(p*126.)*.011;
}
float star(vec2 p,float t) {
    vec2 i=floor(p);
    float h=hash(i);
    vec2 f=fract(p)-.2-.6*vec2(hash(i+1.),hash(i+2.));
    float l=length(f)*29.;
    return step(.73,h)*(.65+.35*sin(t*2.+70.*h))*
        (exp(-l*l)+.18*exp(-.55*l));
}
float ellipse(vec2 p,float a,float b,float tilt) {
    p=mat2(cos(tilt),sin(tilt),-sin(tilt),cos(tilt))*p;
    return abs(length(p/vec2(a,b))-1.)*b;
}
void main() {
    float t=phase.x;
    vec2 uv=gl_FragCoord.xy/vec2(1600,900);
    vec2 p=vec2((uv.x-phase.w)*1.77778,uv.y-phase.z);
    float depth=max(0.,-p.y);
    float chop=noise(vec2(p.x*26.+t*.37,p.y*450.+t*1.7))-.5;
    float swell=noise(vec2(p.x*9.-t*.21,p.y*93.+t))-.5;
    p.y=abs(p.y);
    p+=vec2(chop*.19,(chop+swell)*.11)*smoothstep(0.,.20,depth);
    vec2 q=p-vec2(0.,.255);
    float d=length(q);
    float day=phase.y;
    vec3 gold=vec3(1.,.62,.24), rose=vec3(.98,.27,.25);
    vec3 sky=mix(vec3(.10,.19,.32),vec3(.013,.029,.093),smoothstep(.0,.68,p.y));
    sky+=vec3(.07,.10,.20)*exp(-abs(p.y-.38+.19*p.x)*4.);
    float clouds=noise(vec2(p.x*3.+t*.024,p.y*21.))*.65+
                 noise(vec2(p.x*6.-t*.016,p.y*60.))*.25+noise(p*vec2(25,160))*.10;
    sky+=day*(.52*rose+vec3(.11,.16,.24))*exp(-p.y*4.5);
    sky+=day*(.64*gold+.35*rose)*exp(-p.y*11.);
    sky+=day*smoothstep(.43,.92,clouds)*vec3(.57,.20,.14)*exp(-abs(p.y-.21)*6.);
    sky+=vec3(.62,.85,1.)*(star(p*18.,t)+.42*star(p*35.,t))*smoothstep(.11,.49,p.y);
    // Total eclipse with a hot, uneven corona and a grazing light.
    float a=atan(q.y,q.x);
    float rays=noise(vec2(a*46.,t*.38))*.4+noise(vec2(a*12.,t*.2))*.6;
    float rim=abs(d-.188);
    sky+=day*(gold*.5*exp(-rim*10.)+vec3(1.,.83,.56)*exp(-rim*44.)*(.55+rays));
    vec3 moon=mix(vec3(.027,.036,.105),vec3(.35,.114,.19),(1.-smoothstep(-.25,.19,q.y)));
    sky=mix(sky,moon,day*(1.-smoothstep(.185,.189,d)));
    sky+=day*vec3(1.,.86,.52)*(1.-smoothstep(.0008,.0035,rim));
    float flare=length(q-vec2(.127,.139));
    sky+=day*gold*(exp(-flare*26.)+.65*exp(-abs(q.y-.139)*950.-abs(q.x-.127)*9.));
    float lines=min(ellipse(q,.46,.115,-.28),ellipse(q,.49,.135,-.28));
    sky+=day*vec3(.78,.59,.39)*(1.-smoothstep(.00025,.0013,lines))*
         (.28+.44*sin(9.*q.x+t*.28)*sin(9.*q.x+t*.28))*smoothstep(.185,.21,d);
    sky+=day*vec3(.65,.39,.23)*(1.-smoothstep(.0002,.0014,abs(d-.235)));
    for(int i=0;i<4;i++) {
        float k=float(i);
        float x=p.x+.002*t*(k+1.);
        float h=.022+(.055+.31*min(.92,abs(p.x)))*ridge(3.*x+9.*k,34.+k);
        h*=1.24-k*.235;
        vec3 rock=mix(vec3(.136,.129,.247),vec3(.017,.036,.085),k/3.);
        rock+=day*vec3(.55,.18,.105)*exp(-k*.84-abs(p.x)*1.7);
        rock+=vec3(.07,.05,.10)*exp(-max(0.,h-p.y)*26.);
        sky=mix(sky,rock,smoothstep(-.001,.001,h-p.y));
    }
    if(depth>0.) {
        float path=exp(-abs(p.x)*8.);
        sky*=vec3(.62,.68,.82)*(1.-depth);
        sky+=day*path*vec3(1.,.49,.18)*(.42+chop+.5*swell)*exp(-depth*4.);
        sky+=day*path*vec3(1.,.78,.44)*smoothstep(.27,.55,chop+swell*.52);
        sky+=vec3(.05,.13,.20)*max(0.,chop);
    }
    sky*=mix(.45,1.,day)*(1.-.7*dot(uv-.5,uv-.5));
    sky+=(hash(gl_FragCoord.xy)-.5)*.021;
    finalColor=vec4(sky,1.);
}
