// The first UV component of the skillet stores a surface ID in eighths.
uniform vec4 uKitchen; // object switch, browning, seed, heat
in vec3 localPosition;

float doughHash(vec3 p) {
    p=fract(p*vec3(.1031,.1030,.0973));
    p+=dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}
float grain(vec3 p) {
    vec3 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    vec3 x=vec3(1.,0.,0.),y=x.zxy,z=x.yzx;
    return mix(mix(mix(doughHash(i),doughHash(i+x),f.x),
                   mix(doughHash(i+y),doughHash(i+x+y),f.x),f.y),
               mix(mix(doughHash(i+z),doughHash(i+x+z),f.x),
                   mix(doughHash(i+y+z),doughHash(i+1.),f.x),f.y),f.z);
}

vec3 bread(vec3 p, vec3 n, vec3 v) {
    vec2 uv=vec2(p.x/.73+.185*p.z,-p.z/.646);
    float seam=p.y-.032*cos(3.*uv.y-1.6*uv.x)-.043*sin(5.*uv.x+3.*uv.y)
                 -.012*sin(12.*uv.y+6.*uv.x)-.029*sin(2.*uv.y+uv.x)-.046*uv.x*uv.y;
    vec3 q=p+uKitchen.z;
    float patches=grain(q*4.8)-.5;
    float skin=grain(q*14.);
    float fine=grain(q*39.);
    float pores=smoothstep(.72,.93,fine);
    float crisp=grain(q*89.);
    float fold=1.-smoothstep(.007,.112,abs(seam+.037*patches+.026*(skin-.5)));
    float cooked=clamp(uKitchen.y,0.,1.);
    float brown=clamp(.79*cooked+(.25+.35*cooked)*patches+.24*(skin-.5)
        +.11*(fine-.5)+.2*pores-.49*fold+.085*abs(p.y),0.,1.);
    vec3 dough=mix(vec3(1.,.921,.719),vec3(1.,.735,.292),smoothstep(.03,.54,brown));
    dough=mix(dough,vec3(.957,.447,.072),smoothstep(.49,.81,brown));
    dough=mix(dough,vec3(.581,.185,.034),smoothstep(.78,1.,brown));
    // Screen-space relief follows the rotated surface without a tangent attribute.
    float bump=skin*.50+fine*.39+crisp*.14-.30*pores;
    vec3 viewRight=normalize(cross(vec3(0.,1.,0.),v)+vec3(.00001,0.,0.));
    vec3 slope=dFdx(bump)*viewRight+dFdy(bump)*cross(v,viewRight);
    n=normalize(n-.75*slope);
    vec3 l=normalize(vec3(-.43,.83,.49));
    vec3 h=normalize(l+v);
    float diffuse=clamp(dot(n,l)*.57+.56,0.,1.);
    vec3 light=mix(vec3(.48,.255,.154),vec3(1.13,1.05,.94),diffuse);
    float edge=pow(1.-clamp(dot(n,v),0.,1.),2.);
    float shine=pow(max(0.,dot(n,h)),26.)*(.46+.87*crisp);
    float back=pow(max(0.,dot(n,normalize(vec3(.9,.6,-.48)))),3.);
    return dough*light*(.945+.12*crisp-.22*pores-.067*fold)
        +vec3(1.,.87,.60)*(.198*shine+.18*edge)+vec3(1.,.56,.19)*(.52*back)
        +vec3(1.,.37,.07)*uKitchen.w*.25*(1.-diffuse);
}

vec3 skillet(float id, vec3 n, vec3 v, float t) {
    vec3 p=localPosition;
    vec3 l=normalize(vec3(-.55,.7,.76));
    float ndl=max(0.,dot(n,l));
    vec3 r=reflect(-v,n);
    float glint=pow(max(0.,dot(r,l)),24.);
    float edge=pow(1.-clamp(dot(n,v),0.,1.),3.);
    if (id==2.) {
        vec2 q=p.xz;
        float ripples=grain(vec3(q*9.,t*.98))+.27*grain(vec3(q*24.,t*1.35));
        float waves=sin(length(q)*23.-t*3.+4.*ripples);
        vec3 oil=mix(vec3(.24,.078,.018),vec3(.78,.36,.065),ripples*.68+waves*.09);
        oil+=vec3(1.,.84,.39)*smoothstep(.79,.99,ripples+.07*waves);
        vec2 cell=q*11.;
        float seed=doughHash(vec3(floor(cell),0.));
        float cycle=fract(seed*29.+t*(.55+seed));
        float bubble=length(fract(cell)-.5-.16*sin(vec2(34.,62.)*seed));
        float ring=abs(bubble-.32*sqrt(cycle));
        oil+=vec3(1.,.84,.55)*step(.65,seed)*(1.-smoothstep(.013,.083,ring))*(1.-cycle*cycle);
        float radius=length(q);
        float caustic=1.-smoothstep(.006,.036,abs(radius-1.351+.025*ripples));
        float window=pow(max(0.,1.-abs(q.x+.52*q.y+.7+.20*waves)),7.);
        return oil*(1.-.7*smoothstep(1.17,1.41,radius))
            +vec3(1.,.76,.31)*(.43*caustic+.28*window);
    }
    if (id==4.) {
        float heart=length(p.zy-vec2(.055,-.05))+.021*sin(6.*p.x);
        float burl=grain(p*vec3(4.,15.,12.));
        float lines=.46+.23*sin(162.*heart+7.*burl)+.44*(grain(p*vec3(4.,68.,55.))-.5);
        return mix(vec3(.245,.063,.022),vec3(.772,.388,.166),lines)*(.52+.59*ndl)+.18*glint+.06*edge;
    }
    float strip=pow(max(0.,1.-abs(r.y-.15)*.79),8.);
    float key=pow(max(0.,1.-abs(r.x+.55*r.y-.5)),7.);
    vec3 spec=vec3(.99,.88,.68)*(.58*glint+.29*edge+.23*key);
    if(id==6.) {
        vec3 enamel=mix(vec3(.008,.127,.164),vec3(.011,.541,.537),.29+.48*ndl+.19*grain(p*36.));
        return enamel+spec*.81+vec3(.13,.41,.42)*strip;
    }
    vec3 steel=id==1.?vec3(.115,.145,.20):id==3.?vec3(.58,.68,.78):vec3(1.,.63,.19);
    float textureGain=id==1.?(.71+.36*grain(p*115.)):1.;
    return steel*(.51+.58*ndl+.9*strip)*textureGain+spec
        +vec3(.5,.12,.02)*max(0.,-n.y)*uKitchen.w;
}
