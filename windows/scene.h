#pragma once
#include <algorithm>
#include <cstdint>
#include "art/catalog.h"

namespace catshift {

using Time = std::uint64_t; // Monotonic milliseconds.
enum class Style { rotation, friendly, feisty, nuzzle };
enum class Sound { none, chime, duel, nuzzle, crunch, pet };
struct Frame { int cat; Action action; int index; };
constexpr Clip clip(Action action) { return clips[static_cast<int>(action)]; }
constexpr int sheetId(int cat, Action action) {
    return 100 + cat * static_cast<int>(Action::count) + static_cast<int>(action);
}
inline bool handover(Action a) {
    return a == Action::friendly || a == Action::feisty || a == Action::nuzzle;
}

class Scene {
    int resident = 0;
    unsigned rotation = 0;
    Action action = Action::idle;
    bool nextLeft = true;
    Time start = 0, lastActivity = 0, cueAt = 0;
    Sound pending = Sound::none;

    // Typing can change the animation while an accepted pet sound is still queued.
    void begin(Action a, Time now) {
        action = a;
        start = lastActivity = now;
    }

public:
    int cat() const { return resident; }
    bool busyShifting() const { return handover(action); }

    void advance(Time now) {
        if (action != Action::idle && now - start >= static_cast<Time>(clip(action).durationMs)) {
            if (busyShifting()) resident ^= 1;
            // Base the idle clock on the actual end even if Windows delayed the timer.
            begin(Action::idle, start + clip(action).durationMs);
        }
    }

    void type(Time now) {
        advance(now);
        if (busyShifting() || action == Action::treat) return;
        if ((action == Action::left || action == Action::right) && now - start < 65) return;
        begin(nextLeft ? Action::left : Action::right, now);
        nextLeft = !nextLeft;
    }

    void pet(Time now) {
        advance(now);
        if (busyShifting() || action == Action::treat) return;
        begin(Action::pet, now);
        pending = Sound::pet;
        cueAt = now + 100;
    }

    bool treat(Time now) {
        advance(now);
        if (busyShifting() || action == Action::treat) return false;
        begin(Action::treat, now);
        pending = Sound::crunch;
        cueAt = now + 520;
        return true;
    }

    bool shift(Style style, Time now) {
        advance(now);
        if (busyShifting()) return false;
        constexpr Action actions[] = {Action::friendly, Action::feisty, Action::nuzzle};
        Action chosen;
        if (style == Style::rotation) {
            chosen = actions[rotation];
            rotation = (rotation + 1) % 3;
        } else {
            chosen = actions[static_cast<int>(style) - 1];
        }
        begin(chosen, now);
        if (chosen == Action::friendly) { pending = Sound::chime; cueAt = now + 1600; }
        if (chosen == Action::feisty) { pending = Sound::duel; cueAt = now + 900; }
        if (chosen == Action::nuzzle) { pending = Sound::nuzzle; cueAt = now + 1020; }
        return true;
    }

    void silence() { pending = Sound::none; }

    Sound takeSound(Time now) {
        if (pending == Sound::none || now < cueAt) return Sound::none;
        Sound result = now - cueAt < 200 ? pending : Sound::none;
        silence();
        return result;
    }

    Frame frame(Time now) {
        advance(now);
        Action visible = action;
        Time elapsed = now - start;
        if (action == Action::idle && now - lastActivity >= 20000) {
            visible = Action::sleep;
            elapsed = now - lastActivity - 20000;
        }
        const Clip c = clip(visible);
        if (visible == Action::idle || visible == Action::sleep) elapsed %= c.durationMs;
        return {resident, visible, std::min(c.frames - 1, static_cast<int>(elapsed * c.frames / c.durationMs))};
    }
};
} // namespace catshift
