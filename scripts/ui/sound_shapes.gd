extends RefCounted
## The raw shapes Spiritwright's sounds and music are mixed from, as float
## buffers at Synth.RATE: pitch sweeps, plucked notes, filtered noise and
## soft pads, each written into a buffer at an offset so cues and songs can
## layer them. Nothing here is random except through the rng passed in, so
## every sound is the same each time it is made.

const Synth = preload("res://addons/hatchery/audio/synth.gd")
const RATE: int = Synth.RATE
## A note stops being computed once its envelope has died below this.
const SILENT: float = 0.0008


static func buffer(seconds: float) -> PackedFloat32Array:
	var values := PackedFloat32Array()
	values.resize(maxi(int(seconds * RATE), 1))
	return values


## A sine (with `partials` [[ratio, weight], ...] over it) gliding from
## `from_hz` to `to_hz`, mixed with a share of `noise`, decaying at `decay`
## per second. Written into `into` from `at` seconds; with `wrap` the tail
## folds back to the start, so a loop stays seamless.
static func sweep(into: PackedFloat32Array, at: float, from_hz: float, to_hz: float, seconds: float, decay: float,
		gain: float = 1.0, noise: float = 0.0, rng: RandomNumberGenerator = null, partials: Array = [], wrap: bool = false) -> void:
	var start: int = int(at * RATE)
	var count: int = int(seconds * RATE)
	var phase: float = 0.0
	var smooth: float = 0.0
	for i in range(count):
		var t: float = float(i) / RATE
		var envelope: float = exp(-t * decay) * minf(t * 600.0, 1.0)
		if envelope < SILENT and t > 0.02:
			break
		var hz: float = lerpf(from_hz, to_hz, minf(t / seconds, 1.0))
		phase += TAU * hz / RATE
		var value: float = sin(phase)
		for partial in partials:
			value += sin(phase * float(partial[0])) * float(partial[1])
		if noise > 0.0 and rng != null:
			# Noise is softened a little so it thumps rather than hisses.
			smooth = lerpf(smooth, rng.randf_range(-1.0, 1.0), 0.35)
			value = value * (1.0 - noise) + smooth * noise * 2.0
		_put(into, start + i, value * envelope * gain, wrap)


## Noise through a one-pole filter: `smooth` near 0 is a low rumble, near 1 a
## bright hiss. `attack` seconds of fade-in, then `decay` per second.
static func noise(into: PackedFloat32Array, at: float, rng: RandomNumberGenerator, seconds: float, smooth: float,
		decay: float, gain: float = 1.0, attack: float = 0.002, wrap: bool = false) -> void:
	var start: int = int(at * RATE)
	var count: int = int(seconds * RATE)
	var value: float = 0.0
	var previous: float = 0.0
	for i in range(count):
		var t: float = float(i) / RATE
		var envelope: float = exp(-t * decay) * minf(t / maxf(attack, 0.0005), 1.0)
		if envelope < SILENT and t > attack + 0.02:
			break
		value = lerpf(value, rng.randf_range(-1.0, 1.0), smooth)
		# A bright hiss keeps only what changed since the last sample.
		var sample: float = value - previous * 0.6 if smooth > 0.6 else value
		previous = value
		_put(into, start + i, sample * envelope * gain * (1.0 if smooth > 0.6 else 1.8), wrap)


## A plucked string: fundamental with quickly fading second and third
## harmonics, as Synth.pluck, but mixed into a buffer.
static func pluck(into: PackedFloat32Array, at: float, hz: float, seconds: float, decay: float, gain: float = 1.0,
		wrap: bool = false) -> void:
	var start: int = int(at * RATE)
	var count: int = int(seconds * RATE)
	var step: float = TAU * hz / RATE
	for i in range(count):
		var t: float = float(i) / RATE
		var envelope: float = exp(-t * decay) * minf(t * 900.0, 1.0)
		if envelope < SILENT:
			break
		var p: float = step * i
		var value: float = sin(p) * 0.6 + sin(p * 2.0) * 0.25 * exp(-t * 3.0) + sin(p * 3.0) * 0.12 * exp(-t * 6.0)
		_put(into, start + i, value * envelope * gain, wrap)


## A soft held note: slow attack, held, slow release, with a gentle fifth.
## `first` and `last` (samples into the note) render only part of it, so a
## long note can be made over several frames.
static func pad(into: PackedFloat32Array, at: float, hz: float, seconds: float, gain: float = 1.0,
		wrap: bool = false, first: int = 0, last: int = -1) -> void:
	var start: int = int(at * RATE)
	var count: int = int(seconds * RATE)
	var step: float = TAU * hz / RATE
	var ramp: float = minf(0.4, seconds * 0.3)
	for i in range(first, count if last < 0 else mini(last, count)):
		var t: float = float(i) / RATE
		var envelope: float = minf(t / ramp, 1.0) * minf((seconds - t) / ramp, 1.0)
		var p: float = step * i
		var value: float = sin(p) * 0.7 + sin(p * 1.5) * 0.18 + sin(p * 2.0) * 0.12
		_put(into, start + i, value * envelope * gain, wrap)


## A finished buffer as 16-bit PCM, normalised so its loudest sample reaches
## `peak`; `loop` makes it repeat over its whole length.
static func to_stream(values: PackedFloat32Array, peak: float, loop: bool = false) -> AudioStreamWAV:
	var loudest: float = 0.0001
	for value in values:
		loudest = maxf(loudest, absf(value))
	var data := PackedByteArray()
	data.resize(values.size() * 2)
	var scale: float = clampf(peak, 0.0, 1.0) / loudest
	for i in range(values.size()):
		data.encode_s16(i * 2, int(clampf(values[i] * scale, -1.0, 1.0) * 32767.0))
	return Synth.stream(data, loop)


static func _put(into: PackedFloat32Array, index: int, value: float, wrap: bool) -> void:
	if index >= into.size():
		if not wrap:
			return
		index = index % into.size()
	into[index] += value
