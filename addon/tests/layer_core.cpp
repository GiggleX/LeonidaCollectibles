// A stand-in vise_core.dll: VISE's own recorder (core/src/external_hud.cpp) and a Luau VM that runs layer_test.luau.
#include <windows.h>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <mutex>
#include <vise/external_hud.hpp>
#include "lua.h"
#include "lualib.h"
#include "luacode.h"
using namespace vise::core;
static lua_State* L; static int hud = 0; static ExternalHudCaptureContext cap; static std::mutex mu; static int keys = 0; static int active = 1;
static float f(lua_State* l, int i) { return (float)luaL_checknumber(l, i); }
static int rect(lua_State* l){cap.record_rect(f(l,1),f(l,2),f(l,3),f(l,4),f(l,5),f(l,6),f(l,7),f(l,8),(float)luaL_optnumber(l,9,0));return 0;}
static int outline(lua_State* l){cap.record_rect_outline(f(l,1),f(l,2),f(l,3),f(l,4),f(l,5),f(l,6),f(l,7),f(l,8),f(l,9),f(l,10));return 0;}
static int grad(lua_State* l){cap.record_rect_gradient(f(l,1),f(l,2),f(l,3),f(l,4),f(l,5),f(l,6),f(l,7),f(l,8),f(l,9),f(l,10),f(l,11),f(l,12),luaL_checkinteger(l,13));return 0;}
static int line(lua_State* l){cap.record_line(f(l,1),f(l,2),f(l,3),f(l,4),f(l,5),f(l,6),f(l,7),f(l,8),f(l,9));return 0;}
static int text(lua_State* l){cap.record_text(f(l,1),f(l,2),luaL_checkstring(l,3),f(l,4),1,luaL_optinteger(l,9,0),f(l,5),f(l,6),f(l,7),f(l,8),luaL_optinteger(l,10,0));return 0;}
static int measure(lua_State* l){float w=0,h=0;size_t n;const char* t=luaL_checklstring(l,1,&n);cap.measure_text_view(t,n,f(l,2),1,luaL_optinteger(l,3,0),&w,&h);lua_pushnumber(l,w);lua_pushnumber(l,h);return 2;}
static int image(lua_State* l){lua_pushboolean(l,0);return 1;}
static int push(lua_State* l){cap.record_push_clip_rect(f(l,1),f(l,2),f(l,3),f(l,4));return 0;}
static int pop(lua_State*){cap.record_pop_clip_rect();return 0;}
static int view(lua_State* l){lua_pushnumber(l,cap.viewport_w());lua_pushnumber(l,cap.viewport_h());return 2;}
static int on_hud(lua_State* l){hud=lua_ref(l,1);return 0;}
static int now(lua_State* l){lua_pushnumber(l,(double)GetTickCount64());return 1;}
static int down(lua_State* l){const char* k=luaL_checkstring(l,1);lua_pushboolean(l,(!strcmp(k,"HOME")&&(keys&1))||(!strcmp(k,"END")&&(keys&2))||(!strcmp(k,"F5")&&(keys&4)));return 1;}
static int lg(lua_State* l){printf("script: %s\n",luaL_checkstring(l,1));return 0;}
extern "C" __declspec(dllexport) void fake_keys(int k){keys=k;}
extern "C" __declspec(dllexport) void fake_active(int a){active=a;external_hud_buffer().set_mode(a?ExternalHudMode::external_active:ExternalHudMode::dx12_active);}
extern "C" __declspec(dllexport) int fake_load(const char* path){
 FILE* fp=fopen(path,"rb"); if(!fp) return 1; std::string s; char b[4096]; size_t n; while((n=fread(b,1,4096,fp))) s.append(b,n); fclose(fp);
 L=luaL_newstate(); luaL_openlibs(L); lua_newtable(L);
 auto group=[&](const char* name, std::initializer_list<luaL_Reg> r){lua_newtable(L);for(auto& e:r){lua_pushcfunction(L,e.func,e.name);lua_setfield(L,-2,e.name);}lua_setfield(L,-2,name);};
 group("ui",{{"draw_rect",rect},{"draw_rect_outline",outline},{"draw_rect_gradient",grad},{"draw_line",line},{"draw_text_px",text},{"measure_text_px",measure},{"draw_image",image},{"push_clip_rect",push},{"pop_clip_rect",pop},{"viewport_size",view},{"on_hud",on_hud}});
 group("perf",{{"now_ms",now}}); group("input",{{"is_down",down}}); lua_pushcfunction(L,lg,"log"); lua_setfield(L,-2,"log"); lua_setglobal(L,"vise");
 size_t z; char* bc=luau_compile(s.data(),s.size(),nullptr,&z); int r=luau_load(L,"t",bc,z,0); free(bc); if(!r) r=lua_pcall(L,0,0,0); if(r) printf("script error: %s\n",lua_tostring(L,-1)); fake_active(1); return r;}
extern "C" __declspec(dllexport) int VISE_CALL vise_core_poll_external_hud_v1(vise_external_hud_poll_v1_t* p){
 std::lock_guard<std::mutex> g(mu); auto& buf=external_hud_buffer(); if(!active||!L) return buf.read_snapshot(p,false);
 cap.reset(p->viewport_width,p->viewport_height,p->measure_text,p->measure_ctx); lua_getref(L,hud); if(lua_pcall(L,0,0,0)){printf("hud error: %s\n",lua_tostring(L,-1));lua_pop(L,1);}
 buf.publish(cap,false); return buf.read_snapshot(p,false);}
