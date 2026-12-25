// Makes Sounds/Cork.ogg: a cork that pops, and three gulps.
//
//   node tools/sound.mjs              (needs VLC, which does the encoding; its path is in VLC when it is elsewhere)

import { execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const folder = join(dirname(fileURLToPath(import.meta.url)), "..", "Sounds");
const vlc = process.env.VLC ?? "C:/Program Files/VideoLAN/VLC/vlc.exe";
const RATE = 44100, PEAK = 0.5, LENGTH = 0.95;

// When each starts, from which pitch to which in Hz, how long it takes, and how loud: a pitch that rises sounds
// like a bubble, a short one like a cork.
const DROPS = [[0, 380, 900, 0.05, 1], [0.22, 170, 420, 0.13, 0.7], [0.42, 160, 390, 0.13, 0.65], [0.62, 180, 460, 0.15, 0.6]];

/** The samples, from -1 to 1. */
function synthesize() {
    const samples = new Float64Array(Math.round(LENGTH * RATE));
    for (const [start, low, high, lasts, loud] of DROPS) {
        let phase = 0;
        for (let i = 0; i < 2 * lasts * RATE; i++) {
            const t = i / RATE / lasts, at = Math.round(start * RATE) + i;
            if (at >= samples.length) break;
            phase += (2 * Math.PI * (low + (high - low) * Math.min(1, t) ** 1.6)) / RATE;
            samples[at] += loud * Math.min(1, t * 20) * Math.exp(-3.2 * t) * (Math.sin(phase) + 0.25 * Math.sin(2 * phase));
        }
    }
    const peak = samples.reduce((most, value) => Math.max(most, Math.abs(value)), 0);
    return samples.map((value) => (PEAK * value) / peak);
}

/** A 16-bit mono WAV. */
function wav(samples) {
    const file = Buffer.alloc(44 + samples.length * 2);
    file.write("RIFF", 0);
    file.writeUInt32LE(36 + samples.length * 2, 4);
    file.write("WAVEfmt ", 8);
    file.writeUInt32LE(16, 16);
    file.writeUInt16LE(1, 20);
    file.writeUInt16LE(1, 22);
    file.writeUInt32LE(RATE, 24);
    file.writeUInt32LE(RATE * 2, 28);
    file.writeUInt16LE(2, 32);
    file.writeUInt16LE(16, 34);
    file.write("data", 36);
    file.writeUInt32LE(samples.length * 2, 40);
    samples.forEach((value, i) => file.writeInt16LE(Math.round(value * 32767), 44 + i * 2));
    return file;
}

function encode(samples, to, codec, mux) {
    const dir = mkdtempSync(join(tmpdir(), "sounds-")), from = join(dir, "sound.wav");
    writeFileSync(from, wav(samples));
    const chain = `#transcode{acodec=${codec},ab=128,channels=1,samplerate=${RATE}}:std{access=file,mux=${mux},dst='${to}'}`;
    execFileSync(vlc, ["-I", "dummy", "--dummy-quiet", "--no-sout-video", from, "--sout", chain, "vlc://quit"], { timeout: 20000 });
    rmSync(dir, { recursive: true });
}

mkdirSync(folder, { recursive: true });
encode(synthesize(), join(folder, "Cork.ogg"), "vorb", "ogg");
