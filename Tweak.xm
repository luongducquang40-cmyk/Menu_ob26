#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <substrate.h>
#import <IOKit/hid/IOHIDEvent.h>
#import <IOKit/hid/IOHIDEventSystemClient.h>
#import "Menu.h"
#include <dlfcn.h>
#include <cmath>

static void* (*CurrentLocalPlayer)() = nullptr;
static int (*GetTeamIndex)(void* self) = nullptr;
static void* (*CurrentMatch)() = nullptr;
static void* (*GetPlayerList)(void* self) = nullptr;
static void* (*GetChestPos)(void* self, bool param) = nullptr;
static void* (*GetHeadPosition)(void* self) = nullptr;
static void* (*GetHipPosition)(void* self) = nullptr;
static void* (*GetHeadTF)(void* self) = nullptr;
static void* (*Camera_get_main)() = nullptr;
static void (*get_worldToCameraMatrix)(void* self, void* ret) = nullptr;
static void (*get_projectionMatrix)(void* self, void* ret) = nullptr;

struct Vector3 { float x, y, z; };
struct Matrix4x4 { float m[16]; };

bool WorldToScreen(Vector3 world, Matrix4x4 view, Matrix4x4 proj, float sw, float sh, float *sx, float *sy) {
    float m[16];
    for (int i = 0; i < 4; i++)
        for (int j = 0; j < 4; j++) {
            m[i*4+j] = 0;
            for (int k = 0; k < 4; k++)
                m[i*4+j] += view.m[i*4+k] * proj.m[k*4+j];
        }
    float x = world.x*m[0] + world.y*m[4] + world.z*m[8] + m[12];
    float y = world.x*m[1] + world.y*m[5] + world.z*m[9] + m[13];
    float w = world.x*m[3] + world.y*m[7] + world.z*m[11] + m[15];
    if (w < 0.01f) return false;
    *sx = (sw/2) + (sw/2)*x/w;
    *sy = (sh/2) - (sh/2)*y/w;
    return true;
}

static void sendTouchEvent(CGPoint start, CGPoint end) {
    IOHIDEventRef down = IOHIDEventCreateDigitizerEvent(kCFAllocatorDefault, mach_absolute_time(),
        kIOHIDDigitizerTransducerTypeHand, 0, 0, 0, 0, 0, 0, 0,
        start.x, start.y, 0, 0, 0, 0, 0);
    IOHIDEventSetIntegerValue(down, kIOHIDEventFieldDigitizerIsDisplayIntegrated, true);
    IOHIDEventSetIntegerValue(down, kIOHIDEventFieldDigitizerTouch, 1);
    IOHIDEventDispatch(down, mach_absolute_time());
    CFRelease(down);

    IOHIDEventRef move = IOHIDEventCreateDigitizerEvent(kCFAllocatorDefault, mach_absolute_time(),
        kIOHIDDigitizerTransducerTypeHand, 0, 0, 0, 0, 0, 0, 0,
        end.x, end.y, 0, 0, 0, 0, 0);
    IOHIDEventSetIntegerValue(move, kIOHIDEventFieldDigitizerIsDisplayIntegrated, true);
    IOHIDEventSetIntegerValue(move, kIOHIDEventFieldDigitizerTouch, 1);
    IOHIDEventDispatch(move, mach_absolute_time());
    CFRelease(move);

    IOHIDEventRef up = IOHIDEventCreateDigitizerEvent(kCFAllocatorDefault, mach_absolute_time(),
        kIOHIDDigitizerTransducerTypeHand, 0, 0, 0, 0, 0, 0, 0,
        end.x, end.y, 0, 0, 0, 0, 0);
    IOHIDEventSetIntegerValue(up, kIOHIDEventFieldDigitizerIsDisplayIntegrated, true);
    IOHIDEventSetIntegerValue(up, kIOHIDEventFieldDigitizerTouch, 0);
    IOHIDEventDispatch(up, mach_absolute_time());
    CFRelease(up);
}

static void aimbotTick() {
    GrockFFMenu *menu = [GrockFFMenu shared];
    if (![menu isAimbotOn]) return;
    if (!CurrentMatch || !GetPlayerList || !get_worldToCameraMatrix) return;

    void *match = CurrentMatch();
    if (!match) return;
    void *list = GetPlayerList(match);
    if (!list) return;

    uintptr_t listAddr = (uintptr_t)list;
    void **items = *(void***)(listAddr + 0x10);
    int size = *(int*)(listAddr + 0x18);
    if (!items || size <= 0) return;

    void *camera = Camera_get_main ? Camera_get_main() : nullptr;
    if (!camera) return;

    Matrix4x4 view, proj;
    get_worldToCameraMatrix(camera, &view);
    get_projectionMatrix(camera, &proj);

    CGSize screen = [UIScreen mainScreen].bounds.size;
    float cx = screen.width/2, cy = screen.height/2;
    void *localPlayer = CurrentLocalPlayer ? CurrentLocalPlayer() : nullptr;
    int localTeam = -1;
    if (localPlayer && GetTeamIndex) localTeam = GetTeamIndex(localPlayer);

    int aimPart = [menu getAimPart];
    float fov = [menu getFov];
    float bestDist = fov;
    Vector3 bestTarget = {0,0,0};
    bool found = false;

    for (int i = 0; i < size; i++) {
        void *player = items[i];
        if (!player || player == localPlayer) continue;
        if (GetTeamIndex) {
            int team = GetTeamIndex(player);
            if (team == localTeam) continue;
        }

        Vector3 target = {0,0,0};
        if (aimPart == 0 && GetHeadPosition) {
            Vector3 *p = (Vector3*)GetHeadPosition(player);
            if (p) target = *p;
        } else if (aimPart == 1 && GetChestPos) {
            Vector3 *p = (Vector3*)GetChestPos(player, false);
            if (p) target = *p;
        } else if (aimPart == 2 && GetHipPosition) {
            Vector3 *p = (Vector3*)GetHipPosition(player);
            if (p) target = *p;
        }

        float sx, sy;
        if (!WorldToScreen(target, view, proj, screen.width, screen.height, &sx, &sy)) continue;
        float dx = sx - cx, dy = sy - cy;
        float dist = sqrtf(dx*dx + dy*dy);
        if (dist < bestDist) {
            bestDist = dist;
            bestTarget = target;
            found = true;
        }
    }

    if (found) {
        float sx, sy;
        WorldToScreen(bestTarget, view, proj, screen.width, screen.height, &sx, &sy);
        float dx = sx - cx, dy = sy - cy;
        sendTouchEvent(CGPointMake(cx, cy), CGPointMake(cx + dx, cy + dy));
    }
}

static void drawESP() {
    GrockFFMenu *menu = [GrockFFMenu shared];
    [menu clearESP];
    if (![menu isEspOn]) return;
    if (!CurrentMatch || !GetPlayerList || !GetHeadPosition || !get_worldToCameraMatrix) return;

    void *match = CurrentMatch();
    if (!match) return;
    void *list = GetPlayerList(match);
    if (!list) return;

    uintptr_t listAddr = (uintptr_t)list;
    void **items = *(void***)(listAddr + 0x10);
    int size = *(int*)(listAddr + 0x18);
    if (!items || size <= 0) return;

    void *camera = Camera_get_main ? Camera_get_main() : nullptr;
    if (!camera) return;

    Matrix4x4 view, proj;
    get_worldToCameraMatrix(camera, &view);
    get_projectionMatrix(camera, &proj);

    CGSize screen = [UIScreen mainScreen].bounds.size;
    void *localPlayer = CurrentLocalPlayer ? CurrentLocalPlayer() : nullptr;

    for (int i = 0; i < size; i++) {
        void *player = items[i];
        if (!player || player == localPlayer) continue;

        Vector3 head = {0,0,0};
        if (GetHeadPosition) {
            Vector3 *p = (Vector3*)GetHeadPosition(player);
            if (p) head = *p;
        }

        float hx, hy;
        if (WorldToScreen(head, view, proj, screen.width, screen.height, &hx, &hy)) {
            CGRect box = CGRectMake(hx-25, hy-50, 50, 100);
            [menu drawESPBox:box color:[UIColor redColor]];
            [menu drawESPLine:CGPointMake(screen.width/2, screen.height) end:CGPointMake(hx, hy)];
        }
    }
}

static void (*orig_Update)(void*) = nullptr;
static void hook_Update(void* self) {
    orig_Update(self);
    aimbotTick();
    drawESP();
}

__attribute__((constructor))
static void init_tweak() {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        void *handle = dlopen("@executable_path/Frameworks/UnityFramework.framework/UnityFramework", RTLD_NOW);
        if (!handle) handle = dlopen("UnityFramework", RTLD_NOW);
        if (!handle) return;

        CurrentLocalPlayer = (void*(*)())dlsym(handle, "_ZN3COW10GameFacade18CurrentLocalPlayerEv");
        GetTeamIndex = (int(*)(void*))dlsym(handle, "_ZN3COW8GamePlay6Player13get_TeamIndexEv");
        CurrentMatch = (void*(*)())dlsym(handle, "_ZN3COW10GameFacade12CurrentMatchEv");
        GetPlayerList = (void*(*)(void*))dlsym(handle, "_ZN3COW8GamePlay11JMAGGLCNGIG11ILPNGCMEFFIEv");
        GetChestPos = (void*(*)(void*, bool))dlsym(handle, "_ZN3COW8GamePlay6Player11GetChestPosEb");
        GetHeadPosition = (void*(*)(void*))dlsym(handle, "_ZN3COW8GamePlay13NetworkAIPawn15GetHeadPositionEv");
        GetHipPosition = (void*(*)(void*))dlsym(handle, "_ZN3COW8GamePlay13NetworkAIPawn14GetHipPositionEv");
        GetHeadTF = (void*(*)(void*))dlsym(handle, "_ZN3COW8GamePlay6Player9GetHeadTFEv");
        get_worldToCameraMatrix = (void(*)(void*, void*))dlsym(handle, "_ZN11UnityEngine6Camera23get_worldToCameraMatrixEv");
        get_projectionMatrix = (void(*)(void*, void*))dlsym(handle, "_ZN11UnityEngine6Camera20get_projectionMatrixEv");
        Camera_get_main = (void*(*)())dlsym(handle, "_ZN11UnityEngine6Camera9get_mainEv");

        void *updateFunc = dlsym(handle, "_ZN11UnityEngine6Camera6UpdateEv");
        if (!updateFunc) updateFunc = dlsym(handle, "_ZN3COW10GameFacade6UpdateEv");
        if (updateFunc) {
            MSHookFunction(updateFunc, (void*)hook_Update, (void**)&orig_Update);
        }

        [[GrockFFMenu shared] show];
    });
}
