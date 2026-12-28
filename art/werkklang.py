"""Die sechzehn Bausteine der Wunderwerkstatt. Aufruf: python art/werkklang.py
Kurze Impulse aus Resonatoren und gefiltertem Rauschen. Keine Samples.
"""
from pathlib import Path
import wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

BANK = Path(__file__).resolve().parents[1] / "game/assets/sfx"
RATE = 22050
TIME = np.arange(round(.795 * RATE)) / RATE
NOTES = "heal bless rain douse plant stock mend cheer belief calm warm grove strike ignite blast storm".split()


def play(name):
    rng = np.random.default_rng(1282 + NOTES.index(name))
    track = np.zeros_like(TIME)

    def air(start, level, band, decay, attack=.002):
        x = np.maximum(0., TIME - start)
        raw = sosfilt(butter(3, band, fs=RATE, btype="bandpass", output="sos"), rng.normal(size=len(x)))
        track[:] += raw * (level / raw.std()) * np.exp(-x / decay) * (-np.expm1(-x / attack))

    def hit(start, hz, level=1., decay=.14, harm=(1., .32, .13), attack=.003, slide=0.):
        x = np.maximum(0., TIME - start)
        phase = 2*np.pi*hz*(x - slide * .034 * np.expm1(-x / .034))
        env = level * (-np.expm1(-x / attack))
        for i, weight in enumerate(harm):
            track[:] += weight * env * np.sin((i+1 + .0021*i*i) * phase) * np.exp(-x*(1+.47*i)/decay)

    def glass(start, hz, level=1.):
        hit(start, hz, level, .24, (1., .13), .009)
        hit(start, hz*2.731, level*.19, .092, (1.,), .004)
        hit(start, hz*1.004, level*.24, .182, (1.,), .032)

    if name == "heal":
        air(0., .14, (760, 4000), .144, .044)
        for i, note in enumerate((392, 587, 784)):
            hit(i*.093, note, .84, .17, (1., .21, .03), .035, -.04)
    elif name == "bless":
        glass(0., 659)
        glass(.079, 988, .59)
        glass(.145, 1318, .36)
    elif name == "rain":
        air(0., .18, (1300, 7030), .26, .054)
        for i in range(19):
            hit(i*.023, rng.uniform(680, 2300), rng.uniform(.14, .7), .026, (1., .12), .001, -.47)
    elif name == "douse":
        hit(.03, 140, .9, .092, slide=1.7)
        air(.023, .34, (2600, 8910), .14, .007)
        air(.01, .66, (280, 1120), .18, .018)
        hit(.148, 482, .45, .061, slide=-.6)
    elif name == "plant":
        for i, note in enumerate((247, 370, 494, 740)):
            hit(.011 + .056*i, note, .87, .078, (1., .12, .48), slide=-.17)
            air(.056*i, .116, (1470, 3500), .051)
    elif name == "stock":
        for start, f in ((.0, 196), (.146, 294)):
            hit(start, f, .86, .112, (1., .37, .1, .31), slide=.047)
            air(start, .24, (345, 920), .042)
        glass(.18, 1175, .24)
    elif name == "mend":
        for start, f in ((.0, 490), (.156, 657)):
            hit(start, 172, .98, .052, slide=.58)
            air(start, .37, (1140, 4860), .025)
            glass(start, f, .58)
            hit(start, f*1.49, .19, .135)
    elif name == "cheer":
        for i, note in enumerate((784, 988, 1175, 1568)):
            hit(i*.077, note, .85, .061, (1., .21), .008, -.091)
        hit(.18, 392, .73, .14, attack=.027)
    elif name == "belief":
        for f, vol in ((196, .76), (197, .42), (294, .59), (392, .21)):
            hit(.0, f, vol, .19, (1., .72, .19, .06, .12), .044)
        glass(.128, 784, .34)
    elif name == "calm":
        hit(0., 440, .74, .19, (1., .04), .038)
        hit(.139, 330, .68, .18, (1., .08), .049)
        air(0., .09, (612, 1800), .17, .086)
    elif name == "warm":
        air(0., .13, (190, 700), .26, .06)
        for i, f in enumerate((147, 220, 294, 370)):
            hit(.036*i, f, .68-i*.06, .16, (1., .56, .26, .13), .04, -.11)
    elif name == "grove":
        air(0., .25, (1000, 5830), .23, .046)
        hit(.01, 247, .64, .16, attack=.025)
        for i, note in enumerate((1245, 1864, 1568)):
            hit(.074+i*.091, note, .48, .044, (1., .088), .011, -.22)
    elif name == "strike":
        for start in (0., .024, .106):
            air(start, .69, (790, 7600), .031, .0005)
            hit(start, 85, .84, .115, slide=4.2)
        air(.07, .55, (63, 225), .164)
    elif name == "ignite":
        air(0., .73, (141, 680), .157, .025)
        for i in range(26):
            air(rng.uniform(.012, .41), rng.uniform(.09, .43), (1680, 5820), .009, .0007)
        hit(.04, 114, .57, .091, slide=-.61)
    elif name == "blast":
        air(0., .48, (68, 2100), .079)
        hit(0., 64, 1.1, .135, (1., .36, .34), slide=2.86)
        for i in range(11):
            air(rng.uniform(.071, .36), .216, (560, 1900), .024)
    elif name == "storm":
        air(0., .62, (55, 187), .285, .012)
        for i in range(3):
            air(.104*i, .36, (300+i*190, 740+i*214), .16, .055)
            hit(.104*i, 123-i*19, .44, .122, slide=.44)

    # Kurze gemeinsame Raumantwort, sanfter Ausklang vor dem nächsten Zeichen.
    ir = rng.normal(size=len(TIME)) * np.exp(-TIME / .066) * (TIME > .022)
    track += fftconvolve(track, ir / np.linalg.norm(ir))[:len(track)] * .218
    track *= np.clip((.79 - TIME) * 7., 0., 1.) ** 2
    track = np.tanh(.16 * track / track.std())
    return np.int16(track * min(26000., 27100. / abs(track).max()))


if __name__ == "__main__":
    for key in NOTES:
        with wave.open(str(BANK / ("sigil_" + key + ".wav")), "wb") as file:
            file.setparams((1, 2, RATE, 0, "NONE", ""))
            file.writeframes(play(key).astype("<i2").tobytes())
