// layout-hint: shows the keyboard layout next to the text cursor
// when a text field gets focus.
//
// Registers as a Wayland input method, only to learn when a text field gets
// focus. The compositor places the popup surface at the text cursor.
// The keyboard is never grabbed, so typing is not affected.
#define _GNU_SOURCE
#include <ctype.h>
#include <math.h>
#include <pango/pangocairo.h>
#include <poll.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/socket.h>
#include <sys/timerfd.h>
#include <sys/un.h>
#include <unistd.h>
#include <wayland-client.h>

#include "input-method.h"

#define WIDTH 46
#define HEIGHT 30
#define SHOW_MS 1500

static struct wl_compositor *compositor;
static struct wl_shm *shm;
static struct wl_seat *seat;
static struct zwp_input_method_manager_v2 *manager;
static struct wl_surface *surface;
static bool active, pending_active;
static char layout[8] = "EN";
static int timer_fd;

// ---------- Drawing ----------

// "#rrggbb" for a key of Quickshell's colors.json
static void theme_color(const char *json, const char *key, double rgb[3]) {
    char needle[64];
    unsigned r, g, b;
    snprintf(needle, sizeof needle, "\"%s\"", key);
    const char *p = strstr(json, needle);
    if (p && (p = strchr(p + strlen(needle), '#')) && sscanf(p, "#%2x%2x%2x", &r, &g, &b) == 3) {
        rgb[0] = r / 255.0;
        rgb[1] = g / 255.0;
        rgb[2] = b / 255.0;
    }
}

static void draw(cairo_t *cr) {
    double bg[3] = {0.10, 0.07, 0.07}, fg[3] = {0.94, 0.87, 0.87}, accent[3] = {1.0, 0.70, 0.73};
    char path[512], json[8192] = "";
    snprintf(path, sizeof path, "%s/.config/quickshell/colors.json", getenv("HOME"));
    FILE *f = fopen(path, "r");
    if (f) {
        json[fread(json, 1, sizeof json - 1, f)] = 0;
        fclose(f);
    }
    theme_color(json, "surface", bg);
    theme_color(json, "onSurface", fg);
    theme_color(json, "primary", accent);

    // Rounded box, inner radius 10 like everywhere else
    double r = 10, x = 0.5, y = 0.5, w = WIDTH - 1, h = HEIGHT - 1;
    cairo_new_sub_path(cr);
    cairo_arc(cr, x + w - r, y + r, r, -M_PI / 2, 0);
    cairo_arc(cr, x + w - r, y + h - r, r, 0, M_PI / 2);
    cairo_arc(cr, x + r, y + h - r, r, M_PI / 2, M_PI);
    cairo_arc(cr, x + r, y + r, r, M_PI, 3 * M_PI / 2);
    cairo_close_path(cr);
    cairo_set_source_rgba(cr, bg[0], bg[1], bg[2], 0.90);
    cairo_fill_preserve(cr);
    cairo_set_source_rgba(cr, accent[0], accent[1], accent[2], 0.45);
    cairo_set_line_width(cr, 1);
    cairo_stroke(cr);

    PangoLayout *text = pango_cairo_create_layout(cr);
    PangoFontDescription *font = pango_font_description_from_string("JetBrains Mono Bold");
    pango_font_description_set_absolute_size(font, 13 * PANGO_SCALE);
    pango_layout_set_font_description(text, font);
    pango_layout_set_text(text, layout, -1);
    int tw, th;
    pango_layout_get_pixel_size(text, &tw, &th);
    cairo_set_source_rgb(cr, fg[0], fg[1], fg[2]);
    cairo_move_to(cr, (WIDTH - tw) / 2.0, (HEIGHT - th) / 2.0);
    pango_cairo_show_layout(cr, text);
    pango_font_description_free(font);
    g_object_unref(text);
}

static void buffer_release(void *data, struct wl_buffer *buffer) { wl_buffer_destroy(buffer); }
static const struct wl_buffer_listener buffer_listener = {buffer_release};

static void set_timer(int ms) {
    struct itimerspec t = {.it_value = {ms / 1000, (ms % 1000) * 1000000L}};
    timerfd_settime(timer_fd, 0, &t, NULL);
}

static void hide(void) {
    set_timer(0);
    wl_surface_attach(surface, NULL, 0, 0);
    wl_surface_commit(surface);
}

static void show(void) {
    int stride = WIDTH * 4, size = stride * HEIGHT;
    int fd = memfd_create("layout-hint", MFD_CLOEXEC);
    if (fd < 0 || ftruncate(fd, size) < 0) return;
    void *pixels = mmap(NULL, size, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (pixels == MAP_FAILED) {
        close(fd);
        return;
    }
    cairo_surface_t *image = cairo_image_surface_create_for_data(pixels, CAIRO_FORMAT_ARGB32, WIDTH, HEIGHT, stride);
    cairo_t *cr = cairo_create(image);
    draw(cr);
    cairo_destroy(cr);
    cairo_surface_destroy(image);
    munmap(pixels, size);

    struct wl_shm_pool *pool = wl_shm_create_pool(shm, fd, size);
    struct wl_buffer *buffer = wl_shm_pool_create_buffer(pool, 0, WIDTH, HEIGHT, stride, WL_SHM_FORMAT_ARGB8888);
    wl_buffer_add_listener(buffer, &buffer_listener, NULL);
    wl_shm_pool_destroy(pool);
    close(fd);

    wl_surface_attach(surface, buffer, 0, 0);
    wl_surface_damage(surface, 0, 0, WIDTH, HEIGHT);
    wl_surface_commit(surface);
    set_timer(SHOW_MS);
}

// ---------- Input method events ----------

static void on_activate(void *d, struct zwp_input_method_v2 *im) { pending_active = true; }
static void on_deactivate(void *d, struct zwp_input_method_v2 *im) { pending_active = false; }
static void on_surrounding(void *d, struct zwp_input_method_v2 *im, const char *t, uint32_t c, uint32_t a) {}
static void on_cause(void *d, struct zwp_input_method_v2 *im, uint32_t cause) {}
static void on_content(void *d, struct zwp_input_method_v2 *im, uint32_t hint, uint32_t purpose) {}

// Apps send "done" on every keystroke; react only when focus actually changes
static void on_done(void *d, struct zwp_input_method_v2 *im) {
    if (pending_active == active) return;
    active = pending_active;
    fprintf(stderr, "text field %s\n", active ? "focused" : "left");
    if (active) show();
    else hide();
}

static void on_unavailable(void *d, struct zwp_input_method_v2 *im) {
    fprintf(stderr, "another input method is already running\n");
    exit(1);
}

static const struct zwp_input_method_v2_listener im_listener = {
    on_activate, on_deactivate, on_surrounding, on_cause, on_content, on_done, on_unavailable,
};

static void on_global(void *d, struct wl_registry *reg, uint32_t name, const char *iface, uint32_t version) {
    if (!strcmp(iface, wl_compositor_interface.name))
        compositor = wl_registry_bind(reg, name, &wl_compositor_interface, 4);
    else if (!strcmp(iface, wl_shm_interface.name))
        shm = wl_registry_bind(reg, name, &wl_shm_interface, 1);
    else if (!strcmp(iface, wl_seat_interface.name))
        seat = wl_registry_bind(reg, name, &wl_seat_interface, 1);
    else if (!strcmp(iface, zwp_input_method_manager_v2_interface.name))
        manager = wl_registry_bind(reg, name, &zwp_input_method_manager_v2_interface, 1);
}
static void on_global_remove(void *d, struct wl_registry *reg, uint32_t name) {}
static const struct wl_registry_listener registry_listener = {on_global, on_global_remove};

// ---------- Layout from Hyprland ----------

// "English (US)" -> EN, "Russian" -> RU
static void set_layout(const char *name) {
    if (!strncmp(name, "English", 7)) strcpy(layout, "EN");
    else if (!strncmp(name, "Russian", 7)) strcpy(layout, "RU");
    else snprintf(layout, sizeof layout, "%c%c", toupper(name[0]), name[0] ? toupper(name[1]) : 0);
}

static void read_initial_layout(void) {
    FILE *p = popen("hyprctl devices -j | jq -r '.keyboards[] | select(.main) | .active_keymap'", "r");
    char line[128];
    if (!p) return;
    if (fgets(line, sizeof line, p)) set_layout(line);
    pclose(p);
}

static int hypr_events(void) {
    const char *run = getenv("XDG_RUNTIME_DIR"), *sig = getenv("HYPRLAND_INSTANCE_SIGNATURE");
    if (!run || !sig) return -1;
    struct sockaddr_un addr = {.sun_family = AF_UNIX};
    snprintf(addr.sun_path, sizeof addr.sun_path, "%s/hypr/%s/.socket2.sock", run, sig);
    int fd = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (connect(fd, (struct sockaddr *)&addr, sizeof addr) < 0) return -1;
    return fd;
}

// Events arrive as "activelayout>>keyboard,English (US)\n", possibly split
static bool read_events(int fd) {
    static char buf[4096];
    static size_t len;
    ssize_t n = read(fd, buf + len, sizeof buf - len - 1);
    if (n <= 0) return false;
    len += n;
    buf[len] = 0;
    char *line = buf, *end;
    while ((end = strchr(line, '\n'))) {
        *end = 0;
        char *comma;
        if (!strncmp(line, "activelayout>>", 14) && (comma = strrchr(line, ','))) {
            char old[sizeof layout];
            strcpy(old, layout);
            set_layout(comma + 1);
            // Quickshell's OSD announces the switch; just drop a stale hint
            if (active && strcmp(old, layout)) hide();
        }
        line = end + 1;
    }
    len = strlen(line);
    memmove(buf, line, len);
    if (len >= sizeof buf - 1) len = 0;
    return true;
}

int main(void) {
    struct wl_display *display = wl_display_connect(NULL);
    if (!display) return 1;
    struct wl_registry *registry = wl_display_get_registry(display);
    wl_registry_add_listener(registry, &registry_listener, NULL);
    wl_display_roundtrip(display);
    if (!compositor || !shm || !seat || !manager) {
        fprintf(stderr, "compositor lacks input-method-v2\n");
        return 1;
    }

    timer_fd = timerfd_create(CLOCK_MONOTONIC, TFD_CLOEXEC);
    surface = wl_compositor_create_surface(compositor);
    // Clicks pass through the popup
    struct wl_region *empty = wl_compositor_create_region(compositor);
    wl_surface_set_input_region(surface, empty);
    wl_region_destroy(empty);

    read_initial_layout();
    struct zwp_input_method_v2 *im = zwp_input_method_manager_v2_get_input_method(manager, seat);
    zwp_input_method_v2_add_listener(im, &im_listener, NULL);
    zwp_input_method_v2_get_input_popup_surface(im, surface);

    struct pollfd fds[] = {
        {wl_display_get_fd(display), POLLIN, 0},
        {hypr_events(), POLLIN, 0},
        {timer_fd, POLLIN, 0},
    };
    for (;;) {
        wl_display_dispatch_pending(display);
        if (wl_display_flush(display) < 0 || poll(fds, 3, -1) < 0) break;
        if (fds[0].revents && wl_display_dispatch(display) < 0) break;
        if (fds[1].revents && !read_events(fds[1].fd)) break;
        if (fds[2].revents) hide();
    }
    return 0;
}
