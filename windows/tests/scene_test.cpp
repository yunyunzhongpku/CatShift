#include "../scene.h"
#include <cassert>

using namespace catshift;

int main() {
    Scene scene;
    assert(scene.frame(0).cat == 0);
    assert(scene.frame(19999).action == Action::idle);
    assert(scene.frame(20000).action == Action::sleep);
    scene.type(20001);
    assert(scene.frame(20001).action == Action::left);
    scene.type(20030);
    assert(scene.frame(20030).action == Action::left);
    scene.type(20066);
    assert(scene.frame(20066).action == Action::right);
    scene.pet(20400);
    assert(scene.frame(20400).action == Action::pet);
    assert(scene.treat(21000));
    scene.type(21010);
    scene.pet(21030);
    assert(scene.frame(21030).action == Action::treat);
    assert(!scene.treat(21050));
    assert(scene.takeSound(21519) == Sound::none);
    assert(scene.takeSound(21520) == Sound::crunch);
    assert(scene.takeSound(21521) == Sound::none);

    constexpr Action order[] = {Action::friendly, Action::feisty, Action::nuzzle, Action::friendly};
    Time now = 23000;
    int cat = 0;
    for (Action action : order) {
        assert(scene.shift(Style::rotation, now));
        assert(scene.frame(now).action == action);
        assert(scene.frame(now).index == 0);
        assert(!scene.shift(Style::feisty, now + 10));
        scene.type(now + 11);
        scene.pet(now + 12);
        assert(!scene.treat(now + 20));
        now += clip(action).durationMs;
        Frame end = scene.frame(now - 1);
        assert(end.cat == cat && end.action == action && end.index == clip(action).frames - 1);
        cat ^= 1;
        Frame next = scene.frame(now);
        assert(next.cat == cat && next.action == Action::idle);
    }
    // Sleeping or hiding across several timers must not replay old sounds.
    assert(scene.shift(Style::feisty, now));
    assert(scene.takeSound(now + 1200) == Sound::none);
    now += 30000;
    assert(scene.frame(now).action == Action::sleep);
    assert(scene.shift(Style::nuzzle, now));
    scene.silence();
    assert(scene.takeSound(now + 1020) == Sound::none);

    // The purr cues 100ms after an accepted pet, once; a treat replaces it, a stale cue drops.
    Scene petScene;
    petScene.pet(1000);
    assert(petScene.takeSound(1099) == Sound::none);
    assert(petScene.takeSound(1100) == Sound::pet);
    assert(petScene.takeSound(1140) == Sound::none);
    petScene.pet(2000);
    assert(petScene.treat(2050));
    assert(petScene.takeSound(2100) == Sound::none);
    assert(petScene.takeSound(2570) == Sound::crunch);
    petScene.pet(4000);
    assert(petScene.takeSound(4400) == Sound::none);

    Scene typingDuringPet;
    typingDuringPet.pet(1000);
    typingDuringPet.type(1070);
    assert(typingDuringPet.frame(1070).action == Action::left);
    assert(typingDuringPet.takeSound(1099) == Sound::none);
    assert(typingDuringPet.takeSound(1100) == Sound::pet);
    assert(typingDuringPet.takeSound(1101) == Sound::none);
}
