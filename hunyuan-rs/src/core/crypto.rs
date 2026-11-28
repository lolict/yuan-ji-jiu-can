// ══════════════════════════════════════════════════════════════════
// crypto.rs — 囡囝共生加密层 (纯 Rust, 无系统 FFI)
// ══════════════════════════════════════════════════════════════════
//
// 原 extern "C" 链接系统 libsodium + libcrypto (OpenSSL 3)。
// 现全部替换为纯 Rust crate：不依赖操作系统，不需要系统授权。
//   X25519       → x25519-dalek
//   安全清零      → zeroize
//   随机数        → rand (OsRng)
//   SHA-256/512  → sha2
//   AES-256-GCM  → aes-gcm
//   HKDF-SHA256  → hkdf
//
// 公共 API 与旧版完全一致，上层代码无需改动。

use zeroize::Zeroize;

// ── 错误码 ─────────────────────────────────────────────
pub const CRYPTO_OK: i32 = 0;
pub const CRYPTO_ERR: i32 = -1;
pub const CRYPTO_NOMEM: i32 = -2;
pub const CRYPTO_AUTH: i32 = -3;
pub const CRYPTO_REPLAY: i32 = -4;

// ── 常量 ─────────────────────────────────────────────────
pub const PUBKEY_LEN: usize = 32;
pub const PRIVKEY_LEN: usize = 32;
pub const SHARED_LEN: usize = 32;
pub const SESSION_LEN: usize = 32;
pub const GCM_NONCE_LEN: usize = 12;
pub const GCM_TAG_LEN: usize = 16;

const NONCE_WINDOW_SEC: u64 = 300;
const NONCE_HIST: usize = 512;

// ═══════════════════════════════════════════════════════════
// X25519 密钥对
// ═══════════════════════════════════════════════════════════
pub struct Keypair {
    pub pub_: [u8; PUBKEY_LEN],
    priv_: [u8; PRIVKEY_LEN],
}

impl Keypair {
    pub fn generate() -> Option<Self> {
        use x25519_dalek::{PublicKey, StaticSecret};
        use rand::rngs::OsRng;
        use rand::RngCore;
        let mut bytes = [0u8; 32];
        OsRng.fill_bytes(&mut bytes);
        let secret = StaticSecret::from(bytes);
        let pub_ = PublicKey::from(&secret);
        Some(Self {
            pub_: *pub_.as_bytes(),
            priv_: bytes,
        })
    }

    pub fn from_seed(seed: &[u8; PRIVKEY_LEN]) -> Option<Self> {
        use x25519_dalek::{PublicKey, StaticSecret};
        let secret = StaticSecret::from(*seed);
        let pub_ = PublicKey::from(&secret);
        Some(Self {
            pub_: *pub_.as_bytes(),
            priv_: *seed,
        })
    }

    pub fn derive_shared(&self, peer_pub: &[u8; PUBKEY_LEN]) -> Option<[u8; SHARED_LEN]> {
    use x25519_dalek::{PublicKey, StaticSecret};
    let secret = StaticSecret::from(self.priv_);
    let peer = PublicKey::from(*peer_pub);
    let shared = secret.diffie_hellman(&peer);
    Some(*shared.as_bytes())
    }
}

impl Drop for Keypair {
    fn drop(&mut self) {
        self.priv_.zeroize();
    }
}

// ── 安全工具 ─────────────────────────────────────────────
pub fn secure_random(buf: &mut [u8]) {
    use rand::rngs::OsRng;
    use rand::RngCore;
    OsRng.fill_bytes(buf);
}

// ═══════════════════════════════════════════════════════════
// SHA-256 / SHA-512 one-shot
// ═══════════════════════════════════════════════════════════
pub fn sha256(data: &[u8]) -> [u8; 32] {
    use sha2::{Digest, Sha256};
    let mut hasher = Sha256::new();
    hasher.update(data);
    hasher.finalize().into()
}

pub fn sha512(data: &[u8]) -> [u8; 64] {
    use sha2::{Digest, Sha512};
    let mut hasher = Sha512::new();
    hasher.update(data);
    hasher.finalize().into()
}

// ═══════════════════════════════════════════════════════════
// AES-256-GCM
// ═══════════════════════════════════════════════════════════
pub fn gcm_encrypt(
    key: &[u8; SESSION_LEN],
    nonce: &[u8; GCM_NONCE_LEN],
    aad: Option<&[u8]>,
    pt: &[u8],
    ct: &mut [u8],
    tag: &mut [u8; GCM_TAG_LEN],
) -> i32 {
    if ct.len() < pt.len() {
        return CRYPTO_ERR;
    }
    use aes_gcm::aead::{Aead, Payload};
    use aes_gcm::{Aes256Gcm, KeyInit, Nonce};
    let cipher = match Aes256Gcm::new_from_slice(key) {
        Ok(c) => c,
        Err(_) => return CRYPTO_ERR,
    };
    let nonce_obj = Nonce::from_slice(nonce);
    let aad_bytes = aad.unwrap_or(&[]);
    let payload = Payload { msg: pt, aad: aad_bytes };
    let seal = match cipher.encrypt(nonce_obj, payload) {
        Ok(s) => s,
        Err(_) => return CRYPTO_ERR,
    };
    if seal.len() < pt.len() + GCM_TAG_LEN {
        return CRYPTO_ERR;
    }
    ct[..pt.len()].copy_from_slice(&seal[..pt.len()]);
    tag.copy_from_slice(&seal[pt.len()..]);
    CRYPTO_OK
}

pub fn gcm_decrypt(
    key: &[u8; SESSION_LEN],
    nonce: &[u8; GCM_NONCE_LEN],
    aad: Option<&[u8]>,
    ct: &[u8],
    tag: &[u8; GCM_TAG_LEN],
    pt: &mut [u8],
) -> i32 {
    if pt.len() < ct.len() {
        return CRYPTO_ERR;
    }
    use aes_gcm::aead::{Aead, Payload};
    use aes_gcm::{Aes256Gcm, KeyInit, Nonce};
    let cipher = match Aes256Gcm::new_from_slice(key) {
        Ok(c) => c,
        Err(_) => return CRYPTO_ERR,
    };
    let nonce_obj = Nonce::from_slice(nonce);
    let aad_bytes = aad.unwrap_or(&[]);
    let mut combined = ct.to_vec();
    combined.extend_from_slice(tag);
    let payload = Payload { msg: &combined, aad: aad_bytes };
    match cipher.decrypt(nonce_obj, payload) {
        Ok(plaintext) => {
            pt[..plaintext.len()].copy_from_slice(&plaintext);
            CRYPTO_OK
        }
        Err(_) => CRYPTO_AUTH,
    }
}

// ═══════════════════════════════════════════════════════════
// HKDF-SHA256
// ═══════════════════════════════════════════════════════════
pub fn hkdf_sha256(
    ikm: &[u8],
    salt: Option<&[u8]>,
    info: Option<&[u8]>,
    okm: &mut [u8],
) -> i32 {
    use hkdf::Hkdf;
    use sha2::Sha256;
    let salt_slice = salt.unwrap_or(&[]);
    let info_slice = info.unwrap_or(&[]);
    let hk = Hkdf::<Sha256>::new(Some(salt_slice), ikm);
    match hk.expand(info_slice, okm) {
        Ok(_) => CRYPTO_OK,
        Err(_) => CRYPTO_ERR,
    }
}

// ═══════════════════════════════════════════════════════════
// NonceTracker (纯 Rust, 无 FFI)
// ═══════════════════════════════════════════════════════════
pub struct NonceTracker {
    history: [u64; NONCE_HIST],
    head: usize,
    count: usize,
    _window_us: u64,
}

impl NonceTracker {
    pub fn new() -> Self {
        Self {
            history: [0u64; NONCE_HIST],
            head: 0,
            count: 0,
            _window_us: NONCE_WINDOW_SEC * 1_000_000,
        }
    }

    pub fn check_and_mark(&mut self, nonce: u64, _now_us: u64) -> i32 {
        if self.history[..self.count].contains(&nonce) {
            return CRYPTO_REPLAY;
        }
        let pos = (self.head + self.count) % NONCE_HIST;
        self.history[pos] = nonce;
        if self.count == NONCE_HIST {
            self.head = (self.head + 1) % NONCE_HIST;
        } else {
            self.count += 1;
        }
        CRYPTO_OK
    }
}

// ═══════════════════════════════════════════════════════════
// 会话握手 (唤魂/招魂)
// ═══════════════════════════════════════════════════════════
pub struct Session {
    pub local_kp: Keypair,
    pub session_key: [u8; SESSION_LEN],
    pub peer_pub: [u8; PUBKEY_LEN],
    pub nonce_ctr: u64,
    pub has_peer: bool,
}

impl Session {
    pub fn huanhun() -> Option<Self> {
        let local_kp = Keypair::generate()?;
        Some(Self {
            local_kp,
            session_key: [0u8; SESSION_LEN],
            peer_pub: [0u8; PUBKEY_LEN],
            nonce_ctr: 1,
            has_peer: false,
        })
    }

    pub fn zhaohun(&mut self, peer_pub: &[u8; PUBKEY_LEN]) -> i32 {
        self.peer_pub = *peer_pub;
        self.has_peer = true;

        let shared = match self.local_kp.derive_shared(peer_pub) {
            Some(s) => s,
            None => return CRYPTO_ERR,
        };

        let info = b"mqf-session-v1\0";
        let rc = hkdf_sha256(&shared, None, Some(info), &mut self.session_key);
        let mut s = shared;
        s.zeroize();
        rc
    }

    pub fn encrypt_mccp(&mut self, mccp: &[u32], frame: &mut Vec<u8>) -> i32 {
        if !self.has_peer {
            return CRYPTO_ERR;
        }
        let pt_len = mccp.len() * 4;
        let total = GCM_NONCE_LEN + pt_len + GCM_TAG_LEN;
        frame.clear();
        frame.resize(total, 0);

        let mut nonce = [0u8; GCM_NONCE_LEN];
        secure_random(&mut nonce);
        nonce[0] = (self.nonce_ctr >> 24) as u8;
        nonce[1] = (self.nonce_ctr >> 16) as u8;
        nonce[2] = (self.nonce_ctr >> 8) as u8;
        nonce[3] = self.nonce_ctr as u8;

        frame[..GCM_NONCE_LEN].copy_from_slice(&nonce);

        let pt_bytes = unsafe {
            std::slice::from_raw_parts(mccp.as_ptr() as *const u8, pt_len)
        };
        let mut tag = [0u8; GCM_TAG_LEN];
        let ct_off = GCM_NONCE_LEN;
        let rc = gcm_encrypt(
            &self.session_key,
            &nonce,
            None,
            pt_bytes,
            &mut frame[ct_off..ct_off + pt_len],
            &mut tag,
        );
        if rc != CRYPTO_OK {
            return rc;
        }
        let tag_off = ct_off + pt_len;
        frame[tag_off..].copy_from_slice(&tag);
        self.nonce_ctr += 1;
        CRYPTO_OK
    }

    pub fn decrypt_mccp(&self, frame: &[u8], mccp_out: &mut Vec<u32>) -> i32 {
        if frame.len() < GCM_NONCE_LEN + GCM_TAG_LEN {
            return CRYPTO_AUTH;
        }
        let pt_len = frame.len() - GCM_NONCE_LEN - GCM_TAG_LEN;
        if pt_len % 4 != 0 {
            return CRYPTO_AUTH;
        }

        let nonce = &frame[..GCM_NONCE_LEN];
        let ct = &frame[GCM_NONCE_LEN..GCM_NONCE_LEN + pt_len];
        let tag_arr: &[u8; GCM_TAG_LEN] = &frame[frame.len() - GCM_TAG_LEN..]
            .try_into().unwrap();

        let mut nonce_arr = [0u8; GCM_NONCE_LEN];
        nonce_arr.copy_from_slice(nonce);

        let mut pt = vec![0u8; pt_len];
        let rc = gcm_decrypt(&self.session_key, &nonce_arr, None, ct, tag_arr, &mut pt);
        if rc != CRYPTO_OK {
            return rc;
        }

        mccp_out.clear();
        mccp_out.extend(
            pt.chunks_exact(4)
                .map(|c| u32::from_ne_bytes([c[0], c[1], c[2], c[3]]))
        );
        CRYPTO_OK
    }
}

// ═══════════════════════════════════════════════════════════
// 测试 (与原版同场景)
// ═══════════════════════════════════════════════════════════
#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn x25519_keygen_nonzero() {
        let kp = Keypair::generate().expect("keygen");
        assert!(kp.pub_.iter().any(|&b| b != 0));
        assert!(kp.priv_.iter().any(|&b| b != 0));
    }

    #[test]
    fn ecdh_agreement() {
        let a = Keypair::generate().unwrap();
        let b = Keypair::generate().unwrap();
        let sa = a.derive_shared(&b.pub_).unwrap();
        let sb = b.derive_shared(&a.pub_).unwrap();
        assert_eq!(sa, sb);
    }

    #[test]
    fn aes_gcm_roundtrip() {
        let key = [0x42u8; SESSION_LEN];
        let nonce = [0xABu8; GCM_NONCE_LEN];
        let pt = "hello mqf 囡囝共生".as_bytes();
        let mut ct = vec![0u8; pt.len()];
        let mut tag = [0u8; GCM_TAG_LEN];
        assert_eq!(gcm_encrypt(&key, &nonce, None, pt, &mut ct, &mut tag), CRYPTO_OK);

        let mut pt2 = vec![0u8; pt.len()];
        assert_eq!(gcm_decrypt(&key, &nonce, None, &ct, &tag, &mut pt2), CRYPTO_OK);
        assert_eq!(pt2, pt);
    }

    #[test]
    fn aes_gcm_tamper_ct() {
        let key = [0x42u8; SESSION_LEN];
        let nonce = [0xABu8; GCM_NONCE_LEN];
        let pt = b"hello mqf";
        let mut ct = vec![0u8; pt.len()];
        let mut tag = [0u8; GCM_TAG_LEN];
        gcm_encrypt(&key, &nonce, None, pt, &mut ct, &mut tag);

        ct[0] ^= 0xFF;
        let mut pt2 = vec![0u8; pt.len()];
        assert_eq!(gcm_decrypt(&key, &nonce, None, &ct, &tag, &mut pt2), CRYPTO_AUTH);
        ct[0] ^= 0xFF;
    }

    #[test]
    fn aes_gcm_tamper_tag() {
        let key = [0x42u8; SESSION_LEN];
        let nonce = [0xABu8; GCM_NONCE_LEN];
        let pt = b"hello mqf";
        let mut ct = vec![0u8; pt.len()];
        let mut tag = [0u8; GCM_TAG_LEN];
        gcm_encrypt(&key, &nonce, None, pt, &mut ct, &mut tag);

        tag[0] ^= 0xFF;
        let mut pt2 = vec![0u8; pt.len()];
        assert_eq!(gcm_decrypt(&key, &nonce, None, &ct, &tag, &mut pt2), CRYPTO_AUTH);
    }

    #[test]
    fn nonce_tracker_replay() {
        let mut nt = NonceTracker::new();
        assert_eq!(nt.check_and_mark(100, 0), CRYPTO_OK);
        assert_eq!(nt.check_and_mark(100, 0), CRYPTO_REPLAY);
        assert_eq!(nt.check_and_mark(200, 0), CRYPTO_OK);
    }

    #[test]
    fn hkdf_deterministic() {
        let ikm = b"ikm-secret";
        let info = b"mqf-test";
        let mut okm1 = [0u8; 32];
        let mut okm2 = [0u8; 32];
        hkdf_sha256(ikm, None, Some(info), &mut okm1);
        hkdf_sha256(ikm, None, Some(info), &mut okm2);
        assert_eq!(okm1, okm2);
    }

    #[test]
    fn session_handshake() {
        let mut s = Session::huanhun().unwrap();
        let peer = Session::huanhun().unwrap();
        let rc = s.zhaohun(&peer.local_kp.pub_);
        assert_eq!(rc, CRYPTO_OK);
        assert!(s.has_peer);
        assert!(s.session_key.iter().any(|&b| b != 0));
    }

    #[test]
    fn session_encrypt_decrypt_mccp() {
        let mut sa = Session::huanhun().unwrap();
        let mut sb = Session::huanhun().unwrap();
        sa.zhaohun(&sb.local_kp.pub_);
        sb.zhaohun(&sa.local_kp.pub_);

        let msg: Vec<u32> = vec![0x0ABC_1234, 0x7001_0001, 0xF000_0000, 0, 0x0ABC_1234];
        let mut frame = Vec::new();
        assert_eq!(sa.encrypt_mccp(&msg, &mut frame), CRYPTO_OK);

        let mut out = Vec::new();
        assert_eq!(sb.decrypt_mccp(&frame, &mut out), CRYPTO_OK);
        assert_eq!(out, msg);
    }
}