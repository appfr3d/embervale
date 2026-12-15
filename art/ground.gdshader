shader_type canvas_item;
render_mode unshaded;
uniform sampler2D grain : repeat_enable,filter_linear;
uniform sampler2D sight : repeat_disable,filter_linear;
uniform float phase;
uniform float water_time;
uniform sampler2D meadow : repeat_enable,filter_linear;

// Both rivers have fixed corridors. Skip sand, paths and wave math in the
// meadow, and skip the whole terrain calculation under unexplored fog.
vec3 terrain(vec2 uv,vec2 pix,vec2 q,vec3 n){
	vec2 lawn=floor(uv*vec2(3840.,2160.));
	vec3 blades=texture(meadow,fract(lawn/384.)).rgb;
	float light=.5+.22*sin(q.x*.52+sin(q.y))+.16*cos(q.y*.9-q.x*.3)+.12*n.r;
	vec3 grass=blades*vec3(.73,.84,.79)+vec3(.028,.016,.069);
	grass=mix(grass,vec3(.45,.64,.245),.25);
	grass*=.83+light*.31;
	vec2 b=q-18.;
	float bank=q.y>28.?33.:11.;
	bool riverside=abs(q.y-bank)<3.5;
	bool roadside=abs(b.x-1.5)<2. || abs(b.y-1.)<2. || dot(b,b)<6.25;
	if(!riverside && !roadside) return grass;
	float t=texture(grain,fract(pix/47.)).r;
	float fine=n.b-.5;
	float h=floor((n.r*.31+n.g*.18+fine*.13+t*.16+.18)*12.)/12.;
	vec3 sand=mix(vec3(.60,.433,.232),vec3(1.,.865,.545),h);
	float rough=(n.g-.5)*.51+fine*.23;
	vec3 col=grass;
	if(roadside){
		float path=min(abs(b.x-1.5-sin(b.y*.73)*.58),abs(b.y-1.-sin(b.x*.66)*.53));
		path=min(path,length(b)-1.28);
		col=mix(grass,sand,1.-smoothstep(.28,.8,path+rough));
	}
	if(!riverside) return col;
	float river=abs(q.y-bank-sin(q.x*.44+phase)*1.25);
	float dist=max(river,2.75-min(abs(q.x-(q.y>28.?43.:13.)),abs(q.x-27.)))+rough*.47;
	col=mix(col,sand*1.06,1.-smoothstep(1.46,1.97,dist));
	if(dist<1.32){
		float waves=texture(grain,fract(pix*vec2(.006,.058)+vec2(water_time*.035,water_time*.014))).g;
		col=mix(vec3(.087,.386,.54),vec3(.23,.762,.737),dist*.59+waves*.31);
		col+=step(.82,waves)*.24+smoothstep(1.13,1.32,dist)*.31;
	}
	return col;
}

void fragment(){
	vec2 pix=floor(UV*vec2(1920.,960.));
	vec2 d=pix/vec2(32.,16.);
	vec2 g=vec2(d.y+d.x-30.,d.y-d.x+30.);
	vec3 n=texture(grain,fract(pix/256.)).rgb;
	float edge=min(min(g.x,g.y),min(60.-g.x,60.-g.y));
	float f=texture(sight,(g+(n.rg-.5)*.68)/60.).r*smoothstep(0.,1.,edge);
	vec3 fog=vec3(.046,.089,.133);
	vec3 col=fog;
	if(f>0.) col=mix(fog,terrain(UV,pix,g-.5,n),smoothstep(.0,.99,f));
	COLOR=vec4(col,1.);
}
