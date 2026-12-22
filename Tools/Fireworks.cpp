// Offline mono samples. The application pans each shell at playback.
#include <cmath>
#include <vector>
#include <random>
#include <fstream>
#include <algorithm>
#include <string>
#include <iostream>
using namespace std;
constexpr int R=44100;
constexpr double tau=6.283185307179586;
using Track=vector<double>;
mt19937 gen(20270101);
double rnd(double a=0,double b=1){return uniform_real_distribution<double>(a,b)(gen);}
struct Filter {
 double a,b=0;
 Filter(double hz):a(1-exp(-tau*hz/R)){}
 double operator()(double x){return b+=a*(x-b);}
};
template<class F> void layer(Track &y,double start,double length,F f){
 int k=round(start*R);
 for(int i=0;i<length*R && i+k<int(y.size());i++){
  double t=double(i)/R;
  y[k+i]+=f(t)*min(1.,(length-t)*260);
 }
}
void save(string name,Track &y,double drive){
 Filter dc(34);
 double peak=0,en=0;
 for(int i=0;i<int(y.size());i++){
  double x=y[i];x-=dc(x);
  y[i]=.91*tanh(drive*x)*min(1.,double(y.size()-i)/(.052*R));
  peak=max(peak,abs(y[i]));en+=y[i]*y[i];
 }
 cout<<name<<" "<<peak<<" "<<sqrt(en/y.size())<<endl;
 ofstream f("Resources/"+name+".wav",ios::binary);
 auto bytes=[&](int x,int n){while(n--){f.put(x&255);x>>=8;}};
 f<<"RIFF";bytes(36+2*y.size(),4);f<<"WAVEfmt ";bytes(16,4);bytes(1,2);bytes(1,2);
 bytes(R,4);bytes(R*2,4);bytes(2,2);bytes(16,2);f<<"data";bytes(2*y.size(),4);
 for(double x:y)bytes(lround(32767*x),2);
}

// 44.1 kHz mono signed little-endian PCM, cropped and filtered field recordings.
void take(Track &y,string name,double offset,double level,double rate,double attack=.002,double fade=.08){
 ifstream f("Tools/Field/"+name+".pcm",ios::binary);
 if(!f) throw runtime_error(name);
 Track x;int16_t a;
 while(f.read((char*)&a,2))x.push_back(a/32768.);
 double length=min((x.size()-2)/(R*rate),y.size()/double(R)-offset);
 layer(y,offset,length,[&](double t){
  double n=t*R*rate;int i=int(n);
  double v=x[i]+(x[i+1]-x[i])*(n-i);
  return v*level*min(1.,t/attack)*min(1.,(length-t)/fade);
 });
}
int main(){
 // Soft low pulse from an actual mortar launch, with no pitch cue.
 Track tick(int(.41*R));
 take(tick,"thump",0,.63,1.03,.018,.23);
 Filter soften(360);
 for(auto &sample:tick)sample=soften(sample);
 save("tick",tick,1.1);
 for(int i=0;i<6;i++){
  Track y(R);
  take(y,"thump",0,.78,.85+i*.059);
  double rate[]={.87,.92,.96,.91,.89,1.01};
  double whistleLevel[]={.067,.0,.048,.025,.0,.041};
  take(y,"whistle",.046,whistleLevel[i],rate[i],.13,.105);
  take(y,"pops",.035,.038,.88+i*.039,.045,.35);
  take(y,"forest",.02,.052,.98,.08,.38);
  save("rise"+to_string(i),y,1.36);
 }
 const string types[]={"peony","gold","cluster","heart","orbit","rings","cast","ink"};
 for(int k=0;k<8;k++)for(int i=0;i<4;i++){
  Track y(int(R*3.45));
  // Main blast and tail remain recorded sound. Extra layers follow visual cues.
  double speed=rnd(.92,1.08);
  const string mainHit[]={"mortar","crack","boom","snap"};
  take(y,mainHit[i],0,.91,speed);
  if(i==1 || i==3)take(y,"boom",.017,.62,rnd(.80,1.08));
  if(i==2)take(y,"snap",.004,.52,rnd(.85,1.09));
  take(y,"forest",rnd(.034,.126),rnd(.086,.155),rnd(.78,1.05),.037,.51);
  if(k==0){
   if(i!=0)take(y,"mortar",.036,.33,rnd(.78,.98));
  }else if(k==1){
   take(y,"pops",.24,.107,.64,.12,.26);
   take(y,"pops",1.03,.069,.55,.15,.34);
   take(y,"pops",1.61,.046,.74,.18,.27);
  }else if(k==2){
   take(y,"pops",.667,.32,rnd(.86,1.06));
   take(y,"pops",.823,.16,rnd(1.04,1.21));
   for(int j=0;j<4;j++)take(y,"snap",rnd(.68,1.03),.175,rnd(.94,1.12));
  }else if(k==3){
   // Heart: a second, softer low report, no bell or melodic accent.
   take(y,"boom",rnd(.16,.25),.32,rnd(.83,.98));
  }else if(k==4){
   take(y,"pops",rnd(.08,.18),.126,.88,.125,.28);
   take(y,"forest",.21,.116,.81,.17,.64);
  }else if(k==5){
   take(y,"crack",rnd(.12,.17),.34,1.04);
   take(y,"boom",rnd(.30,.39),.35,.93);
  }else if(k==6){
   take(y,"mortar",.026,.21,rnd(.85,1.01));
   take(y,"pops",rnd(.24,.41),.083,.93,.12,.27);
  }else{
   take(y,"pops",.16,.101,rnd(.75,.95),.14,.27);
   take(y,"forest",.32,.113,.92,.18,.58);
  }
  save(types[k]+to_string(i),y,1.28);
 }
}
