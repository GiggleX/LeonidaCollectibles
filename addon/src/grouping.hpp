// A place, a view of the open map, and a group of places that share a marker.
#pragma once
#include <cmath>

namespace addon::pins {

struct Place {
    float x = 0, y = 0, z = 0;
};

// What the open map shows: 4 columns of 4, the plane of the map, and its size in pixels.
struct View {
    float m[16]{}, z = 0, w = 0, h = 0;
    // 0 to 1 across the picture. False: behind the camera.
    bool project(float x, float y, float& u, float& v) const noexcept
    {
        const float d = m[3] * x + m[7] * y + m[11] * z + m[15];
        if (!(d > 0.0001f))
            return false;
        u = (m[0] * x + m[4] * y + m[8] * z + m[12]) / d / w;
        v = (m[1] * x + m[5] * y + m[9] * z + m[13]) / d / h;
        return true;
    }
};

constexpr float kNear = 0.02f; // how much around the picture counts as in view

struct Group {
    int place;        // where its marker is
    int first, count; // its places: this part of zoom::Tree::order
};

} // namespace addon::pins
