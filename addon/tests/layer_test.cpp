#include <windows.h>
#include <cstdio>
#include <cstring>
#include <vise.hpp>
#include <vise/core_runtime.h>
// Loads the add-on like VISE does, next to a stand-in vise_core.dll, and shows the layer in every state. layer_run.sh takes the pictures.
static vise_tick_fn tick; static vise_event_fn hello; static HMODULE core; static const char* build="1.0.2.1"; static int clicks;
static void VISE_CALL lg(void*, vise_log_level_t, vise_str_view_t s){printf("log %.*s\n",(int)s.len,s.data);fflush(stdout);}
static vise_status_t VISE_CALL rt(void*, vise_tick_fn f, void*, vise_handle_t*h){tick=f;h->id=9;return VISE_OK;}
static vise_status_t VISE_CALL capq(void*, vise_str_view_t,int32_t*o){*o=1;return VISE_OK;}
static vise_status_t VISE_CALL ti(void*, vise_target_image_info_v1*o){o->build={build,(uint32_t)strlen(build)};return VISE_OK;}
static vise_status_t VISE_CALL sub(void*, vise_str_view_t n, vise_event_fn f, void*, vise_handle_t*h){if(n.len>5&&!strncmp(n.data+n.len-5,"hello",5))hello=f;h->id=1;return VISE_OK;}
static vise_status_t VISE_CALL emit(void*, vise_str_view_t n, vise_str_view_t p, uint32_t){printf("event %.*s %.*s\n",(int)n.len,n.data,(int)p.len,p.data);return VISE_OK;}
static LRESULT CALLBACK wp(HWND h,UINT m,WPARAM w,LPARAM l){if(m==WM_LBUTTONDOWN)clicks++;if(m==WM_PAINT){PAINTSTRUCT p;HDC d=BeginPaint(h,&p);HBRUSH b=CreateSolidBrush(RGB(40,110,60));RECT r;GetClientRect(h,&r);FillRect(d,&r,b);DeleteObject(b);EndPaint(h,&p);return 0;}return DefWindowProcW(h,m,w,l);}
static void pump(int ms){DWORD e=GetTickCount()+ms;MSG m;while(GetTickCount()<e){while(PeekMessageW(&m,0,0,0,PM_REMOVE))DispatchMessageW(&m);if(tick)tick(0,.016);Sleep(8);}}
static void mark(const char* s,int hold=3000){pump(2500);HWND o=FindWindowW(L"LeonidaCollectiblesLayer",0);RECT r{};if(o)GetWindowRect(o,&r);printf("overlay: %s %ld,%ld %ldx%ld\n",!o?"none":IsWindowVisible(o)?"visible":"hidden",r.left,r.top,r.right-r.left,r.bottom-r.top);printf("MARK %s\n",s);fflush(stdout);pump(hold);}
int main(int c,char**v){ // <asi> <core or -> <script> [build]
 if(c>4)build=v[4]; setvbuf(stdout,0,_IONBF,0); void(*keys)(int)=nullptr,(*act)(int)=nullptr; int(*poll)(void*)=nullptr;
 if(*v[2]!='-'){core=LoadLibraryA(v[2]); keys=(void(*)(int))GetProcAddress(core,"fake_keys"); act=(void(*)(int))GetProcAddress(core,"fake_active"); poll=(int(*)(void*))GetProcAddress(core,"vise_core_poll_external_hud_v1");
 printf("script %d\n",((int(*)(const char*))GetProcAddress(core,"fake_load"))(v[3]));}
 vise_host_api_v1 h{}; h.size=sizeof h; h.abi_major=VISE_ABI_MAJOR; h.abi_minor=VISE_ABI_MINOR; h.ctx=&h; h.log=lg; h.register_tick=rt; h.query_capability=capq; h.target_image=ti; h.subscribe_event=sub; h.emit_event=emit;
 HMODULE d=LoadLibraryA(v[1]); if(!d){printf("load failed %lu\n",GetLastError());return 1;}
 vise_plugin_info_v1 i{}; i.size=sizeof i; printf("init %d\n",(int)((vise_status_t(*)(const vise_host_api_v1*,vise_plugin_info_v1*))GetProcAddress(d,"vise_plugin_init"))(&h,&i));
 SetProcessDPIAware(); WNDCLASSW k{}; k.lpfnWndProc=wp;k.lpszClassName=L"t";RegisterClassW(&k);HWND w=CreateWindowW(L"t",L"t",WS_POPUP|WS_VISIBLE,0,0,1280,720,0,0,0,0);SetForegroundWindow(w);
 pump(500); printf("window before hello: %s\n",FindWindowW(L"LeonidaCollectiblesLayer",0)?"yes":"no"); if(hello)hello(0,{},{});
 pump(c>4||!core?1500:4500); printf("front %d\n",GetForegroundWindow()==w); if(c>4||!core)return 0;
 mark("first"); SetCursorPos(100,100); mouse_event(MOUSEEVENTF_LEFTDOWN,0,0,0,0);mouse_event(MOUSEEVENTF_LEFTUP,0,0,0,0);pump(300);printf("click through the card: %d\n",clicks);
 keys(2);mark("moving",6000);
 // VISE Menu asks as well, with its own way to measure
 {vise_external_hud_poll_v1_t p; static vise_external_hud_cmd_v1_t q[8192]; static char t[262144]; int ours=0; for(int n=0;n<200;n++){memset(&p,0,sizeof p);p.size=sizeof p;p.viewport_width=1280;p.viewport_height=720;p.out_cmds=q;p.cmd_capacity=8192;p.out_text=t;p.text_capacity=sizeof t;poll(&p);t[p.out_text_bytes<sizeof t?p.out_text_bytes:sizeof t-1]=0;ours+=p.out_cmd_count>2;pump(8);} printf("second asker got our drawing %d times of 200\n",ours);}
 keys(4);mark("large"); keys(0);mark("small_again",1500);
 SetWindowPos(w,0,100,50,1000,600,SWP_NOZORDER);pump(500);mark("moved");
 keys(1);mark("nothing"); keys(0);mark("back");
 act(0);mark("layer_on"); act(1);mark("layer_off");
 STARTUPINFOA si{sizeof si}; PROCESS_INFORMATION pi{}; char cmd[]="notepad.exe"; if(CreateProcessA(0,cmd,0,0,0,0,0,0,&si,&pi)){pump(2500);HWND o=FindWindowW(L"Notepad",0);SetForegroundWindow(o);pump(300);printf("front %d\n",GetForegroundWindow()==w);mark("other_program");TerminateProcess(pi.hProcess,0);SetForegroundWindow(w);mark("front_again");}
 DWORD t=GetTickCount();((void(*)(const vise_host_api_v1*))GetProcAddress(d,"vise_plugin_shutdown"))(&h);printf("shutdown %lu ms\n",GetTickCount()-t);mark("after",1500);}
