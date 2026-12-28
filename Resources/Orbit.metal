#include <metal_stdlib>
using namespace metal;
constant float PI = 3.14159265;
struct Frame {
    float4 view; // width, height, time, yaw
    float4 world; // tilt, formation, morph, zoom
    float4 meta; // textures, worlds, scan, review
};
struct Planet {float4 xy;float4 tint;}; // x y r start, rgb count
struct V {float4 p [[position]];float2 xy;};
struct Tile {float4 p [[position]];float2 uv;float4 tint; float2 tex;};
constant float2 corners[] = {float2(-1,-1),float2(1,-1),float2(-1,1),float2(-1,1),float2(1,-1),float2(1,1)};
float h(float s){return fract(sin(s*8.1793f+2.931f)*4758.13f);}
float hash(float2 p){float3 p3=fract(float3(p.xyx)*float3(.1031,.1030,.0973));p3+=dot(p3,p3.yzx+33.33);return fract((p3.x+p3.y)*p3.z);}
float2 turn(float2 p,float a){return float2(p.x*cos(a)-p.y*sin(a),p.x*sin(a)+p.y*cos(a));}
float3 spin(float lon,float lat,float tilt){
    float3 p=float3(cos(lat)*sin(lon),sin(lat),cos(lat)*cos(lon));
    p.yz=turn(p.yz,tilt);return p;
}
float radius(constant Frame &f){return min(f.view.x*0.302,f.view.y*.371)*f.world.w;}
vertex V sky(uint id [[vertex_id]],constant Frame& f [[buffer(0)]]) {
    float2 v=corners[id]; V o; o.p=float4(v,0,1);o.xy=v*f.view.xy*.5;return o;
}
float stars(float2 uv, float k,float seed,float t) {
    float2 p=uv/k+seed, q=floor(p);
    float v=hash(q);
    float d=length((fract(p)-.15-.7*float2(hash(q+2),hash(q-2)))*k);
    return (smoothstep(1.0,0.,d/(.55+1.05*v))+.12*exp(-d*.65))*(.4+.12*sin(2*t+v*50))*pow(v,4.);
}
float3 ball(float2 p,float3 hue,float yaw,float tilt,float scan,bool earth) {
    float r=length(p);
    float edge=abs(r-1.);
    float3 halo=hue*(.48*exp(-edge*22.)+.13*exp(-edge*5.)+.7*exp(-edge*170.));
    if(r>1.) return halo;
    float z=sqrt(max(0.,1.-r*r));
    float3 n=float3(p,z);
    float sun=clamp(dot(float3(-.57,.66,.42),n),0.,1.);
    float3 base=hue*(.068+sun*.26+.17*pow(1.-z,2.))+float3(.002,.016,.045);
    if(earth){
        float2 yz=turn(n.yz,-tilt);
        float2 g=float2(atan2(n.x,yz.y)+yaw,asin(clamp(yz.x,-1.,1.)))*(12./PI);
        float2 dist=abs(fract(g+.5)-.5);
        float grid=1.-smoothstep(.0,.015,min(dist.x*cos(g.y*PI/12.),dist.y));
        base+=hue*grid*.235*z;
        if(scan>.5){float k=p.x-(fract(scan*.23)*2.6-1.3);base+=float3(.45,.86,1.)*(exp(-abs(k)*85.)+.3*exp(-abs(k)*10.));}
    }
    return base+halo+float3(.64,.89,1.)*(.7*exp(-edge*200.)+.14*pow(1.-z,4.));
}
fragment float4 background(V in [[stage_in]],constant Frame& f [[buffer(0)]],constant Planet *worlds [[buffer(1)]]) {
    float2 p=in.xy;float2 u=p/f.view.xy;
    float t=f.view.z, r=radius(f),m=f.world.z;
    float3 blue=float3(.16,.53,1.);
    float3 c=float3(.016,.03,.066)+float3(.018,.048,.125)*exp(-dot(u,u)*7.);
    c+=float3(.66,.82,1.)*(stars(p,21,3.8,t)+stars(p,39,9.3,t)+stars(p,12,2.27,t)*.45);
    float2 g=p/r;
    float formation=smoothstep(.22,.96,f.world.y);
    if(m<1.){
        float2 belt=turn(g,-.29);
        float ellipse=length(belt/float2(1.57,.435));
        float vis=length(g)<1.? (belt.y<0.?.56:0.) : 1.;
        float3 orbit=(.35*exp(-abs(ellipse-1.)*180.)+.055*exp(-abs(ellipse-1.)*30.)+.15*exp(-abs(ellipse-1.08)*220.))*vis*float3(.41,.70,1.);
        c+=formation*(1.-m)*(ball(g,blue,f.view.w,f.world.x,f.meta.z,true)+orbit);
    }
    if(m>0.){
        for(int i=0;i<int(f.meta.y);i++){
            Planet w=worlds[i];
            float2 q=(p-w.xy.xy)/w.xy.z;
            if(length(q)<2.1) {
                float2 orbit=turn(q,-.2-.15*sin(float(i)*5.));
                float a=length(orbit/float2(1.36,.42));
                c+=m*(ball(q,w.tint.rgb,0.,0.,0.,false)+w.tint.rgb*.55*exp(-abs(a-1.)*50.)*((length(q)>1.||orbit.y<0.)?1.:0.));
            }
        }
    }
    c+=(hash(floor(p*2.))-.5)*.009;
    return float4(c,1.);
}
vertex Tile photos(uint id [[vertex_id]],uint index [[instance_id]],constant Frame& f [[buffer(0)]],constant Planet *worlds [[buffer(1)]],constant float2 *land [[buffer(2)]]) {
    float i=float(index),a=h(i+354.),b=h(i+743.),c=h(i+113.),t=f.view.z;
    float2 ll=land[index];
    float3 n=spin(ll.x-f.view.w,ll.y,f.world.x);
    float r=radius(f), m=f.world.z, form=f.world.y;
    float d=smoothstep(.0,1.,clamp((form-.19*a)*1.24,0.,1.));
    float2 cloud=turn(float2((b-.5)*f.view.x*1.65,(c-.5)*f.view.y*1.55),3.7*(1.-d)+t*.11);
    float2 pos=mix(cloud,r*n.xy,d);
    float2 halfsize=r*.0081*float2(.45+.55*n.z,.87)*(.8+.55*b);
    float visible=mix(.73,smoothstep(.0,.15,n.z),d);
    halfsize=mix(float2(1.+6.*pow(a,9.)),halfsize,d);
    float3 sun=normalize(float3(-.72,.58,.54));
    float light=.48+.65*smoothstep(-.4,.95,dot(n,sun));
    float3 tint=mix(float3(.99,1.18,1.34),float3(1.41,1.37,1.29),c)*light;
    float selected=floor(b*f.meta.x);
    if(m>0.) {
        int j=min(int(f.meta.y)-1,int(a*f.meta.y));
        Planet w=worlds[j];
        float3 q=spin(PI*2.*b+t*.21,asin(clamp(2.*c-1.,-1.,1.)),.24);
        float2 end=w.xy.xy+q.xy*w.xy.z*.984;
        pos=mix(pos,end,m)+sin(PI*m)*turn(float2((a-.5)*r*1.3,(c-.5)*r*.9),a*6.+m*4.);
        float shade=.14+1.00*smoothstep(-.38,1.,dot(q,sun));
        halfsize=mix(halfsize,float2(w.xy.z*.046*(.76+.25*q.z)),m);
        visible=mix(visible,smoothstep(.02,.31,q.z)*(.71+.23*shade),m);
        tint=mix(tint,(.58+w.tint.rgb*.77)*shade,m);
        if(m>.12) selected=w.xy.w+floor(h(i+21.)*w.tint.a);
        if(h(i+857.)<f.meta.w && m<.86) {tint=mix(tint,float3(2.,.18,.15),sin(m*PI));pos+=normalize(pos+float2(.01))*sin(m*PI)*r*.4;}
    }
    float2 v=corners[id];
    Tile out;out.p=float4((pos+v*halfsize)*2./f.view.xy,0,1);
    out.uv=v;out.tint=float4(tint,visible);out.tex=float2(selected,0);return out;
}
vertex Tile ring(uint id [[vertex_id]],uint index [[instance_id]],constant Frame& f [[buffer(0)]]) {
    float i=float(index), t=f.view.z, r=radius(f);
    bool card=index<9;
    float a=card ? i*(2.*PI/9.)-.56-t*.064 : h(i+182.)*6.283-t*.085;
    float3 n=float3(cos(a)*1.57,sin(a)*.435,-sin(a));
    if(!card)n.xy+=float2(h(i),h(i+14.))*.075-.037;
    float2 pos=turn(n.xy,.29)*r;
    float v=(n.z<0.?smoothstep(.99,1.09,length(n.xy)):1.);
    float2 q=corners[id];
    float size=card ? clamp(r*.112,15.,36.)*(1.+n.z*.24) : .6+1.8*pow(h(i),6.);
    float2 offset=turn(q*size,(card ? .09*cos(i*7.+t*.4) : .0));
    Tile out;out.p=float4((pos+offset)*2./f.view.xy,0,1);out.uv=q;
    out.tint=float4(1.,1.,1.,v*(1.-f.world.z)*smoothstep(.6,1.,f.world.y)*(card ? .92+.08*n.z:.67));
    out.tex=float2(floor(fract(.11+i*.381966)*f.meta.x),card ? 1.:2.);return out;
}
fragment float4 pixel(Tile in [[stage_in]],texture2d<float> atlas [[texture(0)]]) {
    constexpr sampler samp(address::clamp_to_edge,filter::linear);
    float2 uv=in.uv*float2(1,-1);
    float alpha=in.tint.a;
    if(alpha<.005) discard_fragment();
    float2 coord=float2(fmod(in.tex.x,16.),floor(in.tex.x/16.));
    float3 rgb=atlas.sample(samp,(coord+clamp(.5+.496*uv,.01,.99))/16.).rgb;
    if(in.tex.y>1.5) {rgb=float3(.58,.79,1.);alpha*=1.-smoothstep(.15,1.,length(uv));}
    else if(in.tex.y>.5) {
        float2 d=abs(uv)-.81;
        float box=length(max(d,0.))+min(max(d.x,d.y),0.)-.19;
        alpha*=1.-smoothstep(-.032,0.,box);
        rgb=mix(rgb,float3(.90,.95,1.),smoothstep(-.092,-.058,box));
    } else {rgb=rgb*in.tint.rgb+float3(.063,.081,.11);}
    return float4(rgb,alpha);
}
