extends RefCounted
## Original fixed QR Code Model 2, Version 2-L encoder for Marble Race MR1/MR2.
## Symbol layout/data/ECC/masks follow ISO/IEC 18004. No URLs or I/O.
## 25x25 symbol only: the UI must draw a four-module light quiet zone.
const SIDE := 25
const DATA_CODEWORDS := 34
const ECC_CODEWORDS := 10
const MAX_ALPHANUMERIC := 47 # Version 2-L: 272 data bits
const CHALLENGE = preload("res://scripts/race_challenge.gd")
const ALPHANUMERIC := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:"

static func encode(payload: String) -> PackedByteArray:
    if payload.length() > MAX_ALPHANUMERIC or payload != payload.to_upper() or (
            payload != payload.strip_edges()):
        return PackedByteArray()
    if CHALLENGE.parse(payload).is_empty():
        return PackedByteArray()
    var data := _payload(payload)
    if data.is_empty():
        return PackedByteArray()
    var words := data.duplicate()
    words.append_array(_ecc(data))

    var functions := PackedByteArray()
    var modules := PackedByteArray()
    functions.resize(SIDE*SIDE)
    modules.resize(SIDE*SIDE)
    _layout(modules,functions)
    _write_codewords(modules,functions,words)

    var result := PackedByteArray()
    var best := 1000000
    for mask in range(8):
        var candidate := modules.duplicate()
        for row in range(SIDE):
            for col in range(SIDE):
                var pos := row*SIDE+col
                if functions[pos] == 0 and _mask_bit(mask,col,row):
                    candidate[pos] ^= 1
        _format(candidate,functions,mask)
        var score := _penalty(candidate)
        if score < best:
            best = score
            result = candidate
    return result

static func _payload(payload: String) -> PackedByteArray:
    var stream := PackedByteArray()
    _bits(stream,2,4) # Mode 0010: alphanumeric.
    _bits(stream,payload.length(),9)
    var position := 0
    while position+1 < payload.length():
        var a := ALPHANUMERIC.find(payload[position])
        var b := ALPHANUMERIC.find(payload[position+1])
        if a < 0 or b < 0:
            return PackedByteArray()
        _bits(stream,a*45+b,11)
        position += 2
    if position < payload.length():
        var last := ALPHANUMERIC.find(payload[position])
        if last < 0:
            return PackedByteArray()
        _bits(stream,last,6)

    if stream.size() > DATA_CODEWORDS*8:
        return PackedByteArray()
    _bits(stream,0,mini(4,DATA_CODEWORDS*8-stream.size()))
    _bits(stream,0,(8-stream.size()%8)%8)
    var out := PackedByteArray()
    for start in range(0,stream.size(),8):
        var codeword := 0
        for offset in range(8):
            codeword = (codeword<<1)|stream[start+offset]
        out.append(codeword)
    var pad := 0
    while out.size() < DATA_CODEWORDS:
        out.append(0xEC if pad%2 == 0 else 0x11)
        pad += 1
    return out

static func _bits(stream: PackedByteArray, value: int, count: int) -> void:
    for bit in range(count-1,-1,-1):
        stream.append((value>>bit)&1)

static func _gf(a: int, b: int) -> int:
    var x := a
    var y := b
    var out := 0
    while y > 0:
        if y&1:
            out ^= x
        y >>= 1
        x <<= 1
        if x&256:
            x ^= 0x11D
    return out

static func _ecc(data: PackedByteArray) -> PackedByteArray:
    # Construct the degree-10 generator in GF(256), then divide the padded
    # message by it. Version 2-L uses exactly one block, no interleaving.
    var generator := PackedByteArray([1])
    var alpha := 1
    for _degree in range(ECC_CODEWORDS):
        var next := PackedByteArray()
        next.resize(generator.size()+1)
        for i in range(generator.size()):
            next[i] ^= generator[i]
            next[i+1] ^= _gf(generator[i],alpha)
        generator = next
        alpha = _gf(alpha,2)
    var message := data.duplicate()
    message.resize(data.size()+ECC_CODEWORDS)
    for i in range(data.size()):
        var leading := message[i]
        if leading != 0:
            for j in range(generator.size()):
                message[i+j] ^= _gf(generator[j],leading)
    return message.slice(data.size())

static func _function(modules: PackedByteArray, functions: PackedByteArray,
        x: int, y: int, value: int) -> void:
    if x < 0 or x >= SIDE or y < 0 or y >= SIDE:
        return
    var at := y*SIDE+x
    modules[at] = value
    functions[at] = 1

static func _layout(modules: PackedByteArray, functions: PackedByteArray) -> void:
    for t in range(8,SIDE-8):
        _function(modules,functions,t,6,1-(t&1))
        _function(modules,functions,6,t,1-(t&1))
    for eye in [Vector2i(3,3),Vector2i(21,3),Vector2i(3,21)]:
        for dy in range(-4,5):
            for dx in range(-4,5):
                var d := maxi(absi(dx),absi(dy))
                _function(modules,functions,eye.x+dx,eye.y+dy,int(d == 3 or d <= 1))
    for y in range(-2,3):
        for x in range(-2,3):
            _function(modules,functions,18+x,18+y,int(maxi(absi(x),absi(y)) != 1))
    # Reserve both copies of format info and the required fixed dark module.
    _format(modules,functions,0)

static func _format(modules: PackedByteArray, functions: PackedByteArray, mask: int) -> void:
    var field := 8|mask # Error-correction grade L: format bits 01.
    var remainder := field<<10
    for top in range(14,9,-1):
        if (remainder>>top)&1:
            remainder ^= 0x537<<(top-10)
    var word := ((field<<10)|remainder)^0x5412
    for bit in range(6):
        _function(modules,functions,8,bit,(word>>bit)&1)
    _function(modules,functions,8,7,(word>>6)&1)
    _function(modules,functions,8,8,(word>>7)&1)
    _function(modules,functions,7,8,(word>>8)&1)
    for bit in range(9,15):
        _function(modules,functions,14-bit,8,(word>>bit)&1)
    for bit in range(8):
        _function(modules,functions,SIDE-1-bit,8,(word>>bit)&1)
    for bit in range(8,15):
        _function(modules,functions,8,SIDE-15+bit,(word>>bit)&1)
    _function(modules,functions,8,SIDE-8,1)

static func _write_codewords(modules: PackedByteArray, functions: PackedByteArray,
        words: PackedByteArray) -> void:
    var bit := 0
    var right := SIDE-1
    var upwards := true
    while right > 0:
        if right == 6:
            right -= 1
        for step in range(SIDE):
            var y := SIDE-1-step if upwards else step
            for col in range(2):
                var at := y*SIDE+right-col
                if functions[at] != 0:
                    continue
                # Excess seven unassigned modules are version-2 remainder bits.
                if bit < words.size()*8:
                    modules[at] = (words[bit>>3]>>(7-bit%8))&1
                bit += 1
        upwards = not upwards
        right -= 2

@warning_ignore("integer_division")
static func _mask_bit(mask: int, x: int, y: int) -> bool:
    match mask:
        0: return (x+y)%2 == 0
        1: return y%2 == 0
        2: return x%3 == 0
        3: return (x+y)%3 == 0
        4: return (y/2+x/3)%2 == 0
        5: return (x*y)%2+(x*y)%3 == 0
        6: return ((x*y)%2+(x*y)%3)%2 == 0
        _: return ((x+y)%2+(x*y)%3)%2 == 0

static func _penalty(modules: PackedByteArray) -> int:
    var penalty := 0
    var black := 0
    for y in range(SIDE):
        for x in range(SIDE):
            var i := y*SIDE+x
            var value := modules[i]
            black += value
            if x+1 < SIDE and y+1 < SIDE and value == modules[i+1] and value == modules[i+SIDE] and value == modules[i+SIDE+1]:
                penalty += 3
    for orientation in [0,1]:
        for lane in range(SIDE):
            var run_length := 0
            var previous := -1
            var window := 0
            # Quiet-zone light modules can border a finder-like sequence.
            for step in range(-4,SIDE+4):
                var value := 0
                if step >= 0 and step < SIDE:
                    var at := lane*SIDE+step if orientation == 0 else step*SIDE+lane
                    value = modules[at]
                    if previous != value:
                        if run_length >= 5:
                            penalty += run_length-2
                        run_length = 1
                        previous = value
                    else:
                        run_length += 1
                window = ((window<<1)|value)&2047
                if step >= 6 and (window == 93 or window == 1488):
                    penalty += 40
            if run_length >= 5:
                penalty += run_length-2
    penalty += 10*floori(float(absi(2*black-SIDE*SIDE))*10.0/float(SIDE*SIDE))
    return penalty
