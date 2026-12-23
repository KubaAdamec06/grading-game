class_name SoundSynth
extends RefCounted
## Sound effects made from code where there is no recording (SoundBank has the recordings):
## short tones and filtered noise, turned into 16-bit mono PCM. Also decides which sound goes
## with which action.

enum Sound {
	NONE, PAPER, PEN, DRAWER, PEN_CLICK, COFFEE, UI_CLICK, YEAR_END, PURCHASE, KNOCK, POCKET,
	WHISPER, CAUGHT, FALSE_ALARM, BELL, PHONE_BEEP, RUSTLE, STAMP, MUG, DRAWER_CLOSE, FOOTSTEP, EAT,
	STAMP_BIG, SLAP, SIP, WHOOSH, STREAK,
}

const PCM_MAX: float = 32767.0
const BYTES_PER_SAMPLE: int = 2
## Fade in/out (seconds) so sounds don't start or stop with a click.
const EDGE_FADE_SECONDS: float = 0.005
## Seed for noise, so the same sound comes out every time.
const NOISE_SEED: int = 1234

# Recipes: [seconds, volume, smoothing (0 = harsh hiss, close to 1 = dull rumble)].
const PAPER_NOISE: Array[float] = [0.18, 0.5, 0.35]
const PEN_NOISE: Array[float] = [0.09, 0.35, 0.1]
const DRAWER_NOISE: Array[float] = [0.28, 0.55, 0.85]
const COFFEE_NOISE: Array[float] = [0.9, 0.35, 0.7]
# Tones: [frequency Hz, seconds, volume].
const PEN_CLICK_TONE: Array[float] = [1800.0, 0.03, 0.4]
const UI_CLICK_TONE: Array[float] = [880.0, 0.06, 0.3]
## End-of-year chime: a rising C major arpeggio.
const YEAR_END_NOTES: Array[float] = [523.25, 659.25, 783.99, 1046.5]
const YEAR_END_NOTE_SECONDS: float = 0.22
const YEAR_END_VOLUME: float = 0.35
## Purchase: a quick two-note "ka-ching".
const PURCHASE_NOTES: Array[float] = [1318.5, 1760.0]
const PURCHASE_NOTE_SECONDS: float = 0.08
const PURCHASE_VOLUME: float = 0.3
## Knock: two dull thumps on the door.
const KNOCK_NOISE: Array[float] = [0.09, 0.8, 0.93]
## A rubber stamp thumped on the paper (seconds, volume, smoothing: see _noise_recipe).
const STAMP_NOISE: Array[float] = [0.07, 0.7, 0.9]
## A filed paper landing on the pile: a short, papery slap.
const SLAP_NOISE: Array[float] = [0.05, 0.6, 0.45]
const KNOCK_GAP_SECONDS: float = 0.12
const KNOCK_COUNT: int = 2
## Pocketing a bribe: a short high clink.
const POCKET_TONE: Array[float] = [2093.0, 0.07, 0.3]
## Eating a bribe: a few crunchy bites [seconds, volume, smoothing], a gap between each.
const BITE_NOISE: Array[float] = [0.08, 0.45, 0.6]
const BITE_COUNT: int = 3
const BITE_GAP_SECONDS: float = 0.1
## A sip of hot coffee: a slurp, hiss chopped SIP_FLUTTER times a second [seconds, volume, smoothing].
const SIP_NOISE: Array[float] = [0.5, 0.3, 0.55]
const SIP_FLUTTER: float = 24.0
## A paper plane thrown: a soft whoosh.
const WHOOSH_NOISE: Array[float] = [0.4, 0.22, 0.75]
## A perfect streak celebrated: a quick rising fanfare.
const STREAK_NOTES: Array[float] = [659.25, 783.99, 1046.5, 1318.5]
const STREAK_NOTE_SECONDS: float = 0.09
const STREAK_VOLUME: float = 0.28
## A mug set down (if its recording is missing): a lower clink.
const MUG_TONE: Array[float] = [1046.5, 0.07, 0.3]
## Passing a note: very quiet whispering, hissy syllables nobody can make out.
const WHISPER_SECONDS: float = 1.4
const WHISPER_VOLUME: float = 0.06
const WHISPER_SMOOTHING: float = 0.3
## Syllable and pause lengths (seconds, random in each range).
const WHISPER_SYLLABLE: Array[float] = [0.07, 0.2]
const WHISPER_PAUSE: Array[float] = [0.02, 0.12]
## The quietest a syllable gets (share of WHISPER_VOLUME).
const WHISPER_MIN_SHARE: float = 0.5
## A phone under the desk: one short beep [frequency Hz, seconds, volume].
const PHONE_BEEP_TONE: Array[float] = [2400.0, 0.1, 0.14]
## Peeking at a neighbour's paper: a few crisp crackles of paper.
const RUSTLE_GRAINS: int = 5
const RUSTLE_GRAIN: Array[float] = [0.03, 0.09]
const RUSTLE_GAP: Array[float] = [0.01, 0.06]
const RUSTLE_VOLUME: float = 0.16
const RUSTLE_SMOOTHING: float = 0.05
## The quietest a rustle grain gets (share of RUSTLE_VOLUME).
const RUSTLE_MIN_SHARE: float = 0.4
## A cheater caught: a quick rising "gotcha"; a false alarm: a falling one.
const CAUGHT_NOTES: Array[float] = [659.25, 987.77]
const FALSE_ALARM_NOTES: Array[float] = [392.0, 293.66]
const ACCUSE_NOTE_SECONDS: float = 0.1
const ACCUSE_VOLUME: float = 0.3
## The school bell: an electric bell, its hammer striking a metal gong BELL_STRIKES_PER_SECOND
## times a second for BELL_SECONDS. Each strike rings the gong's partials (multiples of
## BELL_PITCH, like a real bell's: not whole numbers) and dies away over BELL_RING_SECONDS.
const BELL_SECONDS: float = 2.6
const BELL_PITCH: float = 1180.0
const BELL_PARTIALS: Array[float] = [1.0, 2.76, 5.40, 8.93]
const BELL_PARTIAL_VOLUMES: Array[float] = [1.0, 0.55, 0.3, 0.15]
const BELL_STRIKES_PER_SECOND: float = 21.0
const BELL_RING_SECONDS: float = 0.03
## The gong keeps humming under the strikes, and after the last one.
const BELL_HUM: float = 0.35
const BELL_TAIL_SECONDS: float = 0.5
## How fast the hum dies after the last strike (seconds to fall to about a third).
const BELL_TAIL_DECAY_SECONDS: float = 0.15
const BELL_VOLUME: float = 0.32


## The sound a student makes cheating (or just fidgeting) in `kind`'s way: a note is
## whispered about, a phone beeps, a peek rustles paper.
static func sound_for_cheat(kind: ClassWatch.Cheat) -> Sound:
	match kind:
		ClassWatch.Cheat.NOTE:
			return Sound.WHISPER
		ClassWatch.Cheat.PHONE:
			return Sound.PHONE_BEEP
		ClassWatch.Cheat.PEEK:
			return Sound.RUSTLE
	return Sound.NONE


## The sound for something that happened at the desk, or NONE.
static func sound_for_action(action: DeskState.Action) -> Sound:
	match action:
		DeskState.Action.PICK_UP, DeskState.Action.PUT_DOWN, DeskState.Action.TAKE_KEY, \
				DeskState.Action.RETURN_KEY, DeskState.Action.PUT_DOWN_KEY, DeskState.Action.BURY_KEY, \
				DeskState.Action.DIG_KEY, \
				DeskState.Action.PICK_UP_ADVANCED, DeskState.Action.PICK_UP_STACKS, \
				DeskState.Action.PUT_DOWN_STACKS, DeskState.Action.OPEN_SHOP:
			return Sound.PAPER
		DeskState.Action.OPEN_DRAWER:
			return Sound.DRAWER
		DeskState.Action.CLOSE_DRAWER:
			return Sound.DRAWER_CLOSE
		DeskState.Action.NEW_PEN:
			return Sound.PEN_CLICK
		DeskState.Action.REFILL_COFFEE, DeskState.Action.FILL_MUG:
			return Sound.COFFEE  # (Pouring.)
		DeskState.Action.CATCH_PLANE:
			return Sound.PAPER
		DeskState.Action.DRINK:
			return Sound.MUG
		DeskState.Action.TAKE_BRIBE, DeskState.Action.PUT_DOWN_BRIBE:
			return Sound.RUSTLE
		DeskState.Action.STASH_BRIBE:
			return Sound.POCKET
		DeskState.Action.EAT_BRIBE:
			return Sound.EAT
	return Sound.NONE


## The samples (-1.0 to 1.0) for `sound` at `mix_rate`. Empty for NONE.
static func samples_for(sound: Sound, mix_rate: int) -> PackedFloat32Array:
	match sound:
		Sound.PAPER:
			return _noise_recipe(PAPER_NOISE, mix_rate)
		Sound.PEN:
			return _noise_recipe(PEN_NOISE, mix_rate)
		Sound.DRAWER, Sound.DRAWER_CLOSE:
			return _noise_recipe(DRAWER_NOISE, mix_rate)
		Sound.MUG:
			return tone(MUG_TONE[0], MUG_TONE[1], MUG_TONE[2], mix_rate)
		Sound.FOOTSTEP:
			return _noise_recipe(KNOCK_NOISE, mix_rate)
		Sound.COFFEE:
			return _noise_recipe(COFFEE_NOISE, mix_rate)
		Sound.PEN_CLICK:
			return tone(PEN_CLICK_TONE[0], PEN_CLICK_TONE[1], PEN_CLICK_TONE[2], mix_rate)
		Sound.UI_CLICK:
			return tone(UI_CLICK_TONE[0], UI_CLICK_TONE[1], UI_CLICK_TONE[2], mix_rate)
		Sound.BELL:
			return school_bell(mix_rate)
		Sound.WHISPER:
			return _whisper(mix_rate)
		Sound.PHONE_BEEP:
			return tone(PHONE_BEEP_TONE[0], PHONE_BEEP_TONE[1], PHONE_BEEP_TONE[2], mix_rate)
		Sound.RUSTLE:
			return _rustle(mix_rate)
		Sound.CAUGHT:
			return _notes(CAUGHT_NOTES, ACCUSE_NOTE_SECONDS, ACCUSE_VOLUME, mix_rate)
		Sound.FALSE_ALARM:
			return _notes(FALSE_ALARM_NOTES, ACCUSE_NOTE_SECONDS, ACCUSE_VOLUME, mix_rate)
		Sound.POCKET:
			return tone(POCKET_TONE[0], POCKET_TONE[1], POCKET_TONE[2], mix_rate)
		Sound.YEAR_END:
			return _notes(YEAR_END_NOTES, YEAR_END_NOTE_SECONDS, YEAR_END_VOLUME, mix_rate)
		Sound.PURCHASE:
			return _notes(PURCHASE_NOTES, PURCHASE_NOTE_SECONDS, PURCHASE_VOLUME, mix_rate)
		Sound.STAMP, Sound.STAMP_BIG:
			return _noise_recipe(STAMP_NOISE, mix_rate)
		Sound.SLAP:
			return _noise_recipe(SLAP_NOISE, mix_rate)
		Sound.SIP:
			return _sip(mix_rate)
		Sound.WHOOSH:
			return _noise_recipe(WHOOSH_NOISE, mix_rate)
		Sound.STREAK:
			return _notes(STREAK_NOTES, STREAK_NOTE_SECONDS, STREAK_VOLUME, mix_rate)
		Sound.EAT:
			return _bites(mix_rate)
		Sound.KNOCK:
			var knock := PackedFloat32Array()
			var gap := PackedFloat32Array()
			gap.resize(_sample_count(KNOCK_GAP_SECONDS, mix_rate))
			for i in KNOCK_COUNT:
				knock.append_array(_noise_recipe(KNOCK_NOISE, mix_rate))
				knock.append_array(gap)
			return knock
	return PackedFloat32Array()


## A sine tone that fades out over its length.
static func tone(frequency: float, seconds: float, volume: float, mix_rate: int) -> PackedFloat32Array:
	var count: int = _sample_count(seconds, mix_rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var fade_out: float = 1.0 - float(i) / float(count)
		samples[i] = sin(TAU * frequency * float(i) / float(mix_rate)) * volume * fade_out
	return _fade_edges(samples, mix_rate)


## Low-passed white noise: `smoothing` near 0 hisses, near 1 rumbles. Fades out.
static func noise(seconds: float, volume: float, smoothing: float, mix_rate: int,
		noise_seed: int = NOISE_SEED) -> PackedFloat32Array:
	var count: int = _sample_count(seconds, mix_rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = noise_seed
	var keep: float = clampf(smoothing, 0.0, 0.99)
	var filtered: float = 0.0
	for i in count:
		filtered = filtered * keep + rng.randf_range(-1.0, 1.0) * (1.0 - keep)
		var fade_out: float = 1.0 - float(i) / float(count)
		samples[i] = filtered * volume * fade_out
	# Smoothing makes noise quieter; scale back up so the recipe volume means the same thing.
	return _fade_edges(_normalize(samples, volume), mix_rate)


## 16-bit signed little-endian PCM, clamped to the valid range.
static func to_pcm16(samples: PackedFloat32Array) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * BYTES_PER_SAMPLE)
	for i in samples.size():
		bytes.encode_s16(i * BYTES_PER_SAMPLE, roundi(clampf(samples[i], -1.0, 1.0) * PCM_MAX))
	return bytes


## Hiss shaped into syllables with little pauses: whispering without words.
static func _whisper(mix_rate: int) -> PackedFloat32Array:
	var samples: PackedFloat32Array = noise(WHISPER_SECONDS, 1.0, WHISPER_SMOOTHING, mix_rate)
	var rng := RandomNumberGenerator.new()
	rng.seed = NOISE_SEED + 1  # (Syllables apart from the hiss.)
	var i: int = 0
	while i < samples.size():
		var syllable: int = maxi(_sample_count(
			rng.randf_range(WHISPER_SYLLABLE[0], WHISPER_SYLLABLE[1]), mix_rate), 1)
		var pause: int = _sample_count(rng.randf_range(WHISPER_PAUSE[0], WHISPER_PAUSE[1]), mix_rate)
		var loudness: float = rng.randf_range(WHISPER_MIN_SHARE, 1.0)
		for k in (syllable + pause):
			if i >= samples.size():
				break
			var shape: float = sin(PI * float(k) / float(syllable)) if k < syllable else 0.0
			samples[i] *= shape * loudness * WHISPER_VOLUME
			i += 1
	return _fade_edges(samples, mix_rate)


## A fluttering hiss that swells and stops: a slurp.
static func _sip(mix_rate: int) -> PackedFloat32Array:
	var samples: PackedFloat32Array = noise(SIP_NOISE[0], SIP_NOISE[1], SIP_NOISE[2], mix_rate)
	for i in samples.size():
		var t: float = float(i) / mix_rate
		var flutter: float = 0.6 + 0.4 * sin(TAU * SIP_FLUTTER * t)
		samples[i] *= flutter * sin(PI * float(i) / samples.size())
	return samples


## A few bites with short gaps.
static func _bites(mix_rate: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var bite: PackedFloat32Array = _noise_recipe(BITE_NOISE, mix_rate)
	var gap := PackedFloat32Array()
	gap.resize(_sample_count(BITE_GAP_SECONDS, mix_rate))
	for i in BITE_COUNT:
		if i > 0:
			out.append_array(gap)
		out.append_array(bite)
	return out


## A few short crackles of hiss with gaps: paper being handled.
static func _rustle(mix_rate: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = NOISE_SEED
	var samples := PackedFloat32Array()
	for grain in RUSTLE_GRAINS:
		var loudness: float = RUSTLE_VOLUME * rng.randf_range(RUSTLE_MIN_SHARE, 1.0)
		# Each crackle its own noise.
		samples.append_array(noise(rng.randf_range(RUSTLE_GRAIN[0], RUSTLE_GRAIN[1]), loudness,
			RUSTLE_SMOOTHING, mix_rate, NOISE_SEED + grain + 1))
		var gap := PackedFloat32Array()
		gap.resize(_sample_count(rng.randf_range(RUSTLE_GAP[0], RUSTLE_GAP[1]), mix_rate))
		samples.append_array(gap)
	return samples


## An electric school bell (see BELL_SECONDS).
static func school_bell(mix_rate: int) -> PackedFloat32Array:
	var ringing: int = _sample_count(BELL_SECONDS, mix_rate)
	var count: int = ringing + _sample_count(BELL_TAIL_SECONDS, mix_rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var strike_every: float = 1.0 / BELL_STRIKES_PER_SECOND
	for i in count:
		var t: float = float(i) / mix_rate
		var ring: float = BELL_HUM
		if i < ringing:
			ring += exp(-fmod(t, strike_every) / BELL_RING_SECONDS)
		else:
			ring *= exp(-(t - BELL_SECONDS) / BELL_TAIL_DECAY_SECONDS)
		var sound: float = 0.0
		for k in BELL_PARTIALS.size():
			sound += sin(TAU * BELL_PITCH * BELL_PARTIALS[k] * t) * BELL_PARTIAL_VOLUMES[k]
		samples[i] = sound * ring
	samples = _normalize(samples, BELL_VOLUME)
	return _fade_edges(samples, mix_rate)


## Tones played one after another.
static func _notes(frequencies: Array[float], seconds: float, volume: float,
		mix_rate: int) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	for frequency in frequencies:
		samples.append_array(tone(frequency, seconds, volume, mix_rate))
	return samples


static func _noise_recipe(recipe: Array[float], mix_rate: int) -> PackedFloat32Array:
	return noise(recipe[0], recipe[1], recipe[2], mix_rate)


static func _sample_count(seconds: float, mix_rate: int) -> int:
	return maxi(roundi(seconds * float(mix_rate)), 0)


static func _normalize(samples: PackedFloat32Array, peak: float) -> PackedFloat32Array:
	var loudest: float = 0.0
	for sample in samples:
		loudest = maxf(loudest, absf(sample))
	if loudest <= 0.0:
		return samples
	var scale: float = peak / loudest
	for i in samples.size():
		samples[i] *= scale
	return samples


static func _fade_edges(samples: PackedFloat32Array, mix_rate: int) -> PackedFloat32Array:
	var fade: int = mini(_sample_count(EDGE_FADE_SECONDS, mix_rate), samples.size() / 2)
	for i in fade:
		var gain: float = float(i) / float(fade)
		samples[i] *= gain
		samples[samples.size() - 1 - i] *= gain
	return samples
