/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-3.0-or-later

    Renders the Veil wallpaper: sheer cloth, folded and twisted, lit from above.
    Every thread of the cloth is projected onto the picture. Where the cloth folds over itself
    more threads meet and it gets brighter, the way chiffon does.

    Build: g++ -O3 -march=native -fopenmp veil.cpp -o veil
    Run:   ./veil WIDTH HEIGHT veil.scene out.ppm
*/
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>
#include <omp.h>

using std::max, std::min, std::vector;
constexpr float Tau = 6.2831853f;
constexpr float Wide = 16.f / 9.f;     // the composition is drawn for 16:9, wider screens stretch it

struct Vec {
    float x, y, z;
};
Vec operator+(Vec a, Vec b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
Vec operator-(Vec a, Vec b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
Vec operator*(Vec a, float k) { return {a.x * k, a.y * k, a.z * k}; }
float dot(Vec a, Vec b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
Vec cross(Vec a, Vec b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
Vec normal(Vec a) { return a * (1 / (std::sqrt(dot(a, a)) + 1e-9f)); }
Vec mix(Vec a, Vec b, float t) { return a * (1 - t) + b * t; }
float smooth(float a, float b, float x)
{
    const float t = min(1.f, max(0.f, (x - a) / (b - a)));
    return t * t * (3 - 2 * t);
}

// #rrggbb to linear light
Vec colour(const std::string &hex)
{
    const unsigned v = std::stoul(hex, nullptr, 16);
    auto linear = [](unsigned c) {
        const float s = c / 255.f;
        return s <= .04045f ? s / 12.92f : std::pow((s + .055f) / 1.055f, 2.4f);
    };
    return {linear(v >> 16 & 255), linear(v >> 8 & 255), linear(v & 255)};
}

// Smooth curve along evenly spaced points (cubic B-spline, so the light has no seams). k goes from 0 to 1.
float curve(const vector<float> &p, float k)
{
    const int n = int(p.size()) - 1;
    float f = min(max(k, 0.f), 1.f) * n;
    const int i = min(int(f), n - 1);
    f -= i;
    auto at = [&](int j) { return j < 0 ? 2 * p[0] - p[1] : j > n ? 2 * p[n] - p[n - 1] : p[j]; };
    const float g = 1 - f;
    return (g * g * g * at(i - 1) + (3 * f * f * f - 6 * f * f + 4) * at(i) + (3 * g * g * g - 6 * g * g + 4) * at(i + 1) + f * f * f * at(i + 2)) / 6;
}

struct Fold {
    float count, start, drift, depth;
};
struct Cloth {
    vector<float> centre, half, twist, open;       // along the cloth, from left to right
    vector<Fold> folds;                            // across the cloth
    float round = .4f, light = .5f, absorb = .3f, blur = 0, hem = 0, fade = .15f;
    Vec deep, bright, tint;
};

// Scene file: one "key values..." per line, "cloth" starts a new sheet, # is a comment
vector<Cloth> read(const char *path)
{
    vector<Cloth> scene;
    std::ifstream file(path);
    for (std::string line; std::getline(file, line);) {
        std::istringstream in(line.substr(0, line.find('#')));
        std::string key;
        if (!(in >> key)) continue;
        if (key == "cloth") { scene.emplace_back(); continue; }
        Cloth &c = scene.back();
        if (key == "colours") {
            std::string a, b, t;
            in >> a >> b >> t;
            c.deep = colour(a), c.bright = colour(b), c.tint = colour(t);
            continue;
        }
        vector<float> v;
        for (float x; in >> x;) v.push_back(x);
        if (key == "centre") c.centre = v;
        else if (key == "half") c.half = v;
        else if (key == "twist") c.twist = v;
        else if (key == "open") c.open = v;
        else if (key == "fold") c.folds.push_back({v[0], v[1], v[2], v[3]});
        else if (key == "round") c.round = v[0];
        else if (key == "light") c.light = v[0];
        else if (key == "absorb") c.absorb = v[0];
        else if (key == "blur") c.blur = v[0];
        else if (key == "hem") c.hem = v[0];
        else if (key == "fade") c.fade = v[0];
    }
    return scene;
}

// Gaussian-like blur of an image with N channels: three box blurs, so the radius costs nothing
template<int N>
void soften(vector<float> &image, int W, int H, float sigma)
{
    const int r = max(1, int(std::lround(sigma * .97f)));
    vector<float> other(image.size());
    auto pass = [&](const vector<float> &from, vector<float> &to, int lines, int length, size_t line, size_t step) {
#pragma omp parallel for schedule(static)
        for (int l = 0; l < lines; l++) {
            double sum[N] = {};
            auto at = [&](int i) { return &from[(l * line + min(length - 1, max(0, i)) * step) * N]; };
            for (int i = -r; i <= r; i++) for (int c = 0; c < N; c++) sum[c] += at(i)[c];
            for (int i = 0; i < length; i++) {
                float *out = &to[(l * line + i * step) * N];
                const float *add = at(i + r + 1), *sub = at(i - r);
                for (int c = 0; c < N; c++) { out[c] = float(sum[c] / (2 * r + 1)); sum[c] += double(add[c]) - sub[c]; }
            }
        }
    };
    for (int k = 0; k < 3; k++) {
        pass(image, other, H, W, W, 1);
        pass(other, image, W, H, 1, W);
    }
}

int main(int argc, char **argv)
{
    if (argc < 5) { std::cerr << "usage: veil WIDTH HEIGHT scene out.ppm\n"; return 1; }
    const int W = std::atoi(argv[1]), H = std::atoi(argv[2]);
    const size_t pixels = size_t(W) * H;
    const float aspect = float(W) / H, stretch = max(1.f, aspect / Wide);
    vector<float> image(pixels * 3);

    // night sky blue, a little lighter towards the bottom
    const Vec top = colour("06090e"), middle = colour("0d131c"), low = colour("1d2b3f"), glow = colour("35506f");
#pragma omp parallel for
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
        const float v = (y + .5f) / H, u = ((x + .5f) / W - .5f) * aspect / (Wide * stretch) + .5f;
        const float dx = (u - .52f) / .62f, dy = (v - 1.06f) / .46f;
        const Vec c = (v < .5f ? mix(top, middle, smooth(0, .5f, v)) : mix(middle, low, smooth(.5f, 1.05f, v))) + glow * (.55f * std::exp(-(dx * dx + dy * dy) * 1.7f));
        float *p = &image[(y * size_t(W) + x) * 3];
        p[0] = c.x, p[1] = c.y, p[2] = c.z;
    }

    const Vec lamp = normal({-.35f, -.75f, .56f}), shine = normal(lamp + Vec{0, 0, 1});
    for (const Cloth &cloth : read(argv[3])) {
        // exactly two columns of threads per pixel: any other spacing would show up as a faint pattern
        const int along = int(std::lround(2 * 1.24f * Wide * stretch / aspect * W)), across = H * 6;
        vector<vector<float>> parts(omp_get_max_threads());
        vector<float> sheet(pixels * 4);
#pragma omp parallel
        {
            vector<float> &mine = parts[omp_get_thread_num()];
            mine.assign(pixels * 4, 0.f);
            struct Row { float x, y, half, cosine, sine, nx, ny, open, u; };
            auto row = [&](float u) {
                const float k = (u + .12f) / 1.24f, th = Tau * curve(cloth.twist, k);
                const float slope = (curve(cloth.centre, k + .004f) - curve(cloth.centre, k - .004f)) / (.008f * 1.24f * Wide * stretch), l = std::sqrt(1 + slope * slope);
                return Row{(u - .5f) * Wide * stretch, curve(cloth.centre, k), curve(cloth.half, k), std::cos(th), std::sin(th), -slope / l, 1 / l, curve(cloth.open, k), u};
            };
            auto place = [&](float t, const Row &r) {
                const float q = 2 * t - 1;
                float y = q, z = cloth.round * (.4f - q * q);
                for (const Fold &f : cloth.folds) {
                    const float phase = Tau * (f.count * t + f.start + f.drift * r.u);
                    y += f.depth * r.open * std::sin(phase);
                    z += f.depth * r.open * std::cos(phase) * 1.6f;
                }
                const float yy = r.half * (y * r.cosine - z * r.sine), zz = r.half * (y * r.sine + z * r.cosine);
                return Vec{r.x + r.nx * yy, r.y + r.ny * yy, zz};
            };
#pragma omp for schedule(dynamic, 16)
            for (int i = 0; i < along; i++) {
                const float shift = float(std::fmod(i * .61803399, 1.));
                const float u = -.12f + 1.24f * (i + .5f) / along, e = 2e-3f;
                const Row a = row(u), b = row(u + e);
                const float weight = a.half * 2 * H / across * (W / aspect * Wide * stretch * 1.24f / along);
                for (int j = 0; j < across; j++) {
                    const float t = (j + shift) / across;
                    const Vec p = place(t, a);
                    const float px = (p.x / aspect + .5f) * W - .5f, py = p.y * H - .5f;
                    const int ix = int(std::floor(px)), iy = int(std::floor(py));
                    if (ix < -1 || iy < -1 || ix >= W || iy >= H) continue;
                    const Vec n = normal(cross((place(t, b) - p) * (1 / e), (place(t + 1.5e-3f, a) - p) * (1 / 1.5e-3f)));
                    const float facing = std::fabs(dot(n, lamp)), gloss = std::pow(std::fabs(dot(n, shine)), 30.f);
                    const float edge = smooth(0, cloth.fade, t) * smooth(0, cloth.fade, 1 - t) + cloth.hem * (std::exp(-t * t * 2.5e5f) + std::exp(-(1 - t) * (1 - t) * 2.5e5f));
                    const float w = edge * weight, lit = .10f + .70f * facing * facing + 1.3f * gloss;
                    const Vec silk = mix(cloth.bright, cloth.tint, .5f + .5f * std::sin(Tau * (t * 1.3f + u * .9f)));
                    const Vec c = mix(cloth.deep, silk, min(1.f, .08f + .72f * facing * facing * facing + .9f * gloss)) * (lit * w);
                    const float fx = px - ix, fy = py - iy, share[4] = {(1 - fx) * (1 - fy), fx * (1 - fy), (1 - fx) * fy, fx * fy};
                    for (int m = 0; m < 4; m++) {
                        if (ix + m % 2 < 0 || ix + m % 2 >= W || iy + m / 2 < 0 || iy + m / 2 >= H) continue;
                        float *out = &mine[((iy + m / 2) * size_t(W) + ix + m % 2) * 4];
                        out[0] += c.x * share[m], out[1] += c.y * share[m], out[2] += c.z * share[m], out[3] += w * share[m];
                    }
                }
            }
#pragma omp for
            for (size_t i = 0; i < sheet.size(); i++) {
                float sum = 0;
                for (const auto &part : parts) if (!part.empty()) sum += part[i];
                sheet[i] = sum;
            }
        }
        if (cloth.blur > 0) soften<4>(sheet, W, H, cloth.blur * H);
#pragma omp parallel for
        for (size_t i = 0; i < pixels; i++) {
            const float through = std::exp(-cloth.absorb * sheet[i * 4 + 3]);
            for (int c = 0; c < 3; c++) image[i * 3 + c] = image[i * 3 + c] * through + sheet[i * 4 + c] * cloth.light;
        }
    }

    // a little light spills over, then the tone curve and dithering against banding
    vector<float> spill = image;
    soften<3>(spill, W, H, .018f * H);
    vector<uint8_t> bytes(pixels * 3);
#pragma omp parallel for
    for (int y = 0; y < H; y++) {
        uint32_t seed = y * 2654435761u + 12345u;
        auto random = [&] { seed = seed * 1664525u + 1013904223u; return (seed >> 8) / 16777216.f; };
        for (size_t i = y * size_t(W) * 3; i < (y + 1) * size_t(W) * 3; i++) {
            float v = 1 - std::exp(-1.25f * (image[i] * .86f + spill[i] * .14f));
            v = v <= .0031308f ? 12.92f * v : 1.055f * std::pow(v, 1 / 2.4f) - .055f;
            bytes[i] = uint8_t(min(255.f, max(0.f, v * 255 + .5f + (random() + random() - 1) * .75f)));
        }
    }
    FILE *out = std::fopen(argv[4], "wb");
    if (!out) { std::perror(argv[4]); return 1; }
    std::fprintf(out, "P6\n%d %d\n255\n", W, H);
    std::fwrite(bytes.data(), 1, bytes.size(), out);
    return std::fclose(out);
}
