extends RefCounted
## Four original, short mono cues. Each is rendered once and uses the
## existing SFX pool. Frequencies give the warnings presence on phone speakers.
const SAMPLE_RATE := 22050
static var cues: Array[AudioStreamWAV] = []

static func build() -> Array[AudioStreamWAV]:
    if not cues.is_empty():
        return cues
    # Each voice is a group of [onset, duration, start Hz, end Hz, overtones].
    # Wood: two dry knocks; ice: descending chimes; piston: a rising steel
    # alarm; vent: a single breathy lift. All have short fades and no loops.
    var voices := [
        [[0.0,0.11,880.0,600.0,0.16],[0.105,0.14,1060.0,680.0,0.17]],
        [[0.0,0.16,1230.0,1040.0,0.20],[0.12,0.19,880.0,720.0,0.24]],
        [[0.0,0.14,720.0,850.0,0.31],[0.10,0.21,850.0,1120.0,0.30]],
        [[0.0,0.28,660.0,1080.0,0.25]]
    ]
    var names := ["Wood clack","Ice chimes","Piston alarm","Vent hiss"]
    for index in range(voices.size()):
        cues.append(render(voices[index],0.32,names[index],index == 1,index == 3))
    return cues

static func render(notes: Array, duration: float, label: String, chime := false, airy := false) -> AudioStreamWAV:
    var mix := PackedFloat32Array()
    mix.resize(roundi(SAMPLE_RATE*duration))
    for note in notes:
        var start: int = roundi(note[0]*SAMPLE_RATE)
        var frames: int = roundi(note[1]*SAMPLE_RATE)
        # Voice parameters are constant for the entire note. Keep the
        # original operation order while avoiding Variant lookups per sample.
        var start_hz: float = note[2]
        var sweep_hz: float = float(note[3])-start_hz
        var overtone_gain: float = note[4]
        var overtone_ratio := 2.72 if chime else 2.05
        for frame in range(frames):
            var t := float(frame)/SAMPLE_RATE
            var progress := float(frame)/frames
            var phase: float = TAU*t*(start_hz+sweep_hz*progress*0.5)
            var envelope := minf(1.0,t*500.0)*pow(1.0-progress,1.8)
            var fundamental := sin(phase)
            var overtone: float = sin(phase*overtone_ratio)*overtone_gain
            # Close-spaced upper partials make the vent sound airy.
            var air := sin(phase*3.14)*sin(phase*1.13)*0.29 if airy else 0.0
            mix[start+frame] += 0.63*envelope*(fundamental+overtone+air)
    # Normalize each cue to a safe peak without flat-topping overlaps.
    # This is done once for each short clip, never in the render loop.
    var peak := 0.0
    for sample: float in mix:
        peak = maxf(peak,absf(sample))
    var gain := 0.80/maxf(peak,0.0001)
    var pcm := PackedByteArray()
    pcm.resize(mix.size()*2)
    for frame in range(mix.size()):
        pcm.encode_s16(frame*2,roundi(mix[frame]*gain*32767.0))
    var clip := AudioStreamWAV.new()
    clip.format = AudioStreamWAV.FORMAT_16_BITS
    clip.mix_rate = SAMPLE_RATE
    clip.data = pcm
    clip.resource_name = label
    return clip
