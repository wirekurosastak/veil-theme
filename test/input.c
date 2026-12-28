// Moves a fake mouse and presses keys in the test session. Actions, in any order:
//   at X Y (jump)  move X Y (glide)  click  right  middle  down  up  scroll STEPS  key CODE  keydown CODE  keyup CODE  wait MS
// KWin accepts it only because the lab sets KWIN_WAYLAND_NO_PERMISSION_CHECKS=1.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <wayland-client.h>
#include "fake-input.h"

static struct org_kde_kwin_fake_input *input;
static struct wl_display *display;

static void added(void *data, struct wl_registry *registry, uint32_t name, const char *interface, uint32_t version)
{
    if (!strcmp(interface, "org_kde_kwin_fake_input"))
        input = wl_registry_bind(registry, name, &org_kde_kwin_fake_input_interface, version < 4 ? version : 4);
}
static void removed(void *data, struct wl_registry *registry, uint32_t name) {}
static const struct wl_registry_listener listener = {added, removed};

static void settle(int ms)
{
    wl_display_roundtrip(display);
    usleep(ms * 1000);
}
static void point(double x, double y)
{
    org_kde_kwin_fake_input_pointer_motion_absolute(input, wl_fixed_from_double(x), wl_fixed_from_double(y));
    settle(9);
}
static void button(int code, int pressed)
{
    org_kde_kwin_fake_input_button(input, code, pressed);
    settle(60);
}
static void key(int code, int pressed)
{
    org_kde_kwin_fake_input_keyboard_key(input, code, pressed);
    settle(40);
}

int main(int argc, char **argv)
{
    display = wl_display_connect(NULL);
    if (!display) { fputs("no display\n", stderr); return 1; }
    struct wl_registry *registry = wl_display_get_registry(display);
    wl_registry_add_listener(registry, &listener, NULL);
    wl_display_roundtrip(display);
    if (!input) { fputs("KWin offers no fake input\n", stderr); return 2; }
    org_kde_kwin_fake_input_authenticate(input, "veil", "test");
    settle(0);
    double x = 960, y = 540;
    for (int i = 1; i < argc; i++) {
        const char *a = argv[i];
        const double n1 = i + 1 < argc ? atof(argv[i + 1]) : 0, n2 = i + 2 < argc ? atof(argv[i + 2]) : 0;
        if (!strcmp(a, "at")) { point(x = n1, y = n2); i += 2; }
        else if (!strcmp(a, "move")) { for (int s = 1; s <= 12; s++) point(x + (n1 - x) * s / 12, y + (n2 - y) * s / 12); x = n1; y = n2; i += 2; }
        else if (!strcmp(a, "click")) { button(272, 1); button(272, 0); }
        else if (!strcmp(a, "right")) { button(273, 1); button(273, 0); }
        else if (!strcmp(a, "middle")) { button(274, 1); button(274, 0); }
        else if (!strcmp(a, "down")) button(272, 1);
        else if (!strcmp(a, "up")) button(272, 0);
        else if (!strcmp(a, "scroll")) { org_kde_kwin_fake_input_axis(input, 0, wl_fixed_from_double(n1 * 15)); settle(60); i++; }
        else if (!strcmp(a, "key")) { key(n1, 1); key(n1, 0); i++; }
        else if (!strcmp(a, "keydown")) { key(n1, 1); i++; }
        else if (!strcmp(a, "keyup")) { key(n1, 0); i++; }
        else if (!strcmp(a, "wait")) { settle(n1); i++; }
        else { fprintf(stderr, "unknown action: %s\n", a); return 3; }
    }
    settle(100);
    return 0;
}
