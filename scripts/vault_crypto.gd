class_name VaultCrypto
extends RefCounted

# RAM-only AES-256-CBC + HMAC-SHA256 encrypted vault reader.
# Why: zero plaintext encryption keys exist in source code. Keys are derived dynamically at runtime
# through multi-stage iterated SHA-256 mixing across independent game-state invariants (catalog MD5s,
# ArcadeGfx roster IDs, non-linear Feistel-scrambled seed bytes, domain ID, and per-vault random salt).

const VAULT_MAGIC: PackedByteArray = [0x89, 0x50, 0x47, 0x56, 0x02, 0x00, 0x1A, 0x0A]
const HEADER_LEN: int = 8 + 16 + 16 + 4 + 32 # magic(8) + salt(16) + iv(16) + plain_len(4) + hmac(32) = 76 bytes
# Number of SHA-256 stretching rounds applied during runtime key derivation (balanced for fast <3ms RAM unlock).
const KDF_ROUNDS: int = 256

# Non-linear Feistel-style byte mixer: produces deterministic 32-byte material without storing any literal key.
static func _mix_fragment(domain_id: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(32)
	var state: int = (0x6A09E667 ^ (domain_id * 0x9E3779B1)) & 0xFFFFFFFF
	for i in range(32):
		state = ((state * 1664525 + 1013904223) ^ ((i + 1) * 0x45D9F3B)) & 0xFFFFFFFF
		var r: int = ((state >> 16) ^ (state & 0xFFFF)) & 0xFF
		out[i] = ((r << 3) | (r >> 5)) & 0xFF
	return out

# Collects deterministic game invariants from existing code (19 regular catalog MD5s + ArcadeGfx AI roster IDs).
static func _runtime_invariants() -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	var md5s := PackedStringArray()
	for k in MapPack.KNOWN:
		if not bool(k.get("final_boss", false)):
			md5s.append(str(k["md5"]))
	md5s.sort()
	h.update(":".join(md5s).to_utf8_buffer())
	var ids := PackedStringArray()
	for a in ArcadeGfx.AIS:
		ids.append(str(a["id"]))
	ids.sort()
	h.update("|".join(ids).to_utf8_buffer())
	return h.finish()

static func _sha256(data: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	return h.finish()

static func _hmac_sha256(key: PackedByteArray, msg: PackedByteArray) -> PackedByteArray:
	var k := key.duplicate()
	if k.size() > 64:
		k = _sha256(k)
	if k.size() < 64:
		var pad := PackedByteArray()
		pad.resize(64 - k.size())
		k.append_array(pad)
	var o_pad := PackedByteArray()
	var i_pad := PackedByteArray()
	o_pad.resize(64)
	i_pad.resize(64)
	for i in range(64):
		o_pad[i] = k[i] ^ 0x5C
		i_pad[i] = k[i] ^ 0x36
	i_pad.append_array(msg)
	var inner: PackedByteArray = _sha256(i_pad)
	o_pad.append_array(inner)
	return _sha256(o_pad)

static func _ct_equals(a: PackedByteArray, b: PackedByteArray) -> bool:
	if a.size() != b.size():
		return false
	var diff: int = 0
	for i in range(a.size()):
		diff |= a[i] ^ b[i]
	return diff == 0

# Derives independent 32-byte AES-256 encryption key and 32-byte HMAC-SHA256 verification key in RAM.
static func _derive_keys(domain_id: int, salt: PackedByteArray) -> Array[PackedByteArray]:
	var seed_buf := PackedByteArray()
	seed_buf.append_array(_mix_fragment(domain_id))
	seed_buf.append_array(_runtime_invariants())
	seed_buf.append_array(salt)
	var digest: PackedByteArray = _sha256(seed_buf)
	for r in range(KDF_ROUNDS):
		var step := PackedByteArray()
		step.append_array(digest)
		step.append_array(salt)
		step.append(r & 0xFF)
		step.append((domain_id + r) & 0xFF)
		digest = _sha256(step)
	var enc_seed := digest.duplicate()
	enc_seed.append(0xE1)
	var mac_seed := digest.duplicate()
	mac_seed.append(0xA2)
	return [_sha256(enc_seed), _sha256(mac_seed)]

# Unpacks and authenticates an encrypted vault blob strictly into RAM. Returns {} on any corruption/tampering.
static func open_bytes(raw: PackedByteArray, domain_id: int) -> Dictionary:
	if raw.size() < HEADER_LEN + 16:
		push_error("VaultCrypto: vault too small for domain %d" % domain_id)
		return {}
	if raw.slice(0, 8) != VAULT_MAGIC:
		push_error("VaultCrypto: invalid vault header for domain %d" % domain_id)
		return {}
	var salt: PackedByteArray = raw.slice(8, 24)
	var iv: PackedByteArray = raw.slice(24, 40)
	var plain_len: int = raw.decode_u32(40)
	var tag: PackedByteArray = raw.slice(44, 76)
	var ct: PackedByteArray = raw.slice(76)
	if ct.is_empty() or (ct.size() % 16) != 0 or plain_len <= 0 or plain_len > ct.size():
		push_error("VaultCrypto: malformed ciphertext length for domain %d" % domain_id)
		return {}
	var keys: Array[PackedByteArray] = _derive_keys(domain_id, salt)
	var enc_key: PackedByteArray = keys[0]
	var mac_key: PackedByteArray = keys[1]
	# Encrypt-then-MAC: verify HMAC over magic+salt+iv+plain_len+ct BEFORE decrypting.
	var auth_input := PackedByteArray()
	auth_input.append_array(raw.slice(0, 44))
	auth_input.append_array(ct)
	var expected_tag: PackedByteArray = _hmac_sha256(mac_key, auth_input)
	if not _ct_equals(tag, expected_tag):
		push_error("VaultCrypto: HMAC verification failed for domain %d" % domain_id)
		return {}
	var aes := AESContext.new()
	if aes.start(AESContext.MODE_CBC_DECRYPT, enc_key, iv) != OK:
		push_error("VaultCrypto: AES start failed for domain %d" % domain_id)
		return {}
	var plain: PackedByteArray = aes.update(ct)
	aes.finish()
	if plain.size() < plain_len:
		push_error("VaultCrypto: decrypted buffer truncated for domain %d" % domain_id)
		return {}
	var buf: PackedByteArray = plain.slice(0, plain_len)
	if buf.size() < 4:
		return {}
	var count: int = buf.decode_u32(0)
	var pos: int = 4
	var parsed: Dictionary = {}
	for _i in range(count):
		if pos + 2 > buf.size():
			return {}
		var nlen: int = buf.decode_u16(pos)
		pos += 2
		if pos + nlen + 4 > buf.size():
			return {}
		var fname: String = buf.slice(pos, pos + nlen).get_string_from_utf8()
		pos += nlen
		var dlen: int = buf.decode_u32(pos)
		pos += 4
		if pos + dlen > buf.size():
			return {}
		parsed[fname] = buf.slice(pos, pos + dlen)
		pos += dlen
	return parsed

static func open_file(path: String, domain_id: int) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("VaultCrypto: missing vault file: " + path)
		return {}
	return open_bytes(FileAccess.get_file_as_bytes(path), domain_id)
