//! WebAssembly build of `ricemath-pressure`: named exports, no `wasm-bindgen`.
//!
//! The module exports every call of the C library (`rm_pressure_<name>`: the plain, `_with`, `_u`
//! and `_budget` calls, the batch calls and the settings calls). They are the exports of
//! `ricemath-pressure-capi`; the status codes, the settings block and the text protocol (config
//! text in, written text out, with `needed`) are the same. A pointer is an `i32` offset into the
//! exported `memory`; a `size_t` is an `i32`; a `double` is an `f64`.
//!
//! Memory of the caller: `rm_pressure_wasm_alloc` gives a block of `len` bytes (8-byte aligned,
//! zeroed) and `rm_pressure_wasm_free` takes it back. A wrong pointer or a wrong length gives a
//! status and not a trap.

use std::sync::Mutex;

pub use ricemath_pressure_capi::calls::*;
pub use ricemath_pressure_capi::calls_batch::*;
pub use ricemath_pressure_capi::calls_other::*;
pub use ricemath_pressure_capi::calls_u::*;
pub use ricemath_pressure_capi::*;

/// Success of `rm_pressure_wasm_free`.
pub const RM_PRESSURE_WASM_OK: i32 = 0;
/// `rm_pressure_wasm_free`: the pointer is not a live block of `rm_pressure_wasm_alloc`.
pub const RM_PRESSURE_WASM_ERR_BAD_POINTER: i32 = 103;
/// `rm_pressure_wasm_free`: the length is not the length of the block.
pub const RM_PRESSURE_WASM_ERR_BAD_LENGTH: i32 = 104;

/// The largest block that `rm_pressure_wasm_alloc` gives (256 MiB).
pub const RM_PRESSURE_WASM_MAX_BLOCK: usize = 1 << 28;

/// A live block: the address, the length in bytes and the owned words.
type Block = (usize, usize, Box<[u64]>);

/// Live blocks.
static BLOCKS: Mutex<Vec<Block>> = Mutex::new(Vec::new());

/// Gives a zeroed block of `len` bytes, 8-byte aligned. Returns 0 when `len` is 0 or more than
/// `RM_PRESSURE_WASM_MAX_BLOCK`, or when no memory is left.
#[unsafe(no_mangle)]
pub extern "C" fn rm_pressure_wasm_alloc(len: usize) -> *mut u8 {
    if len == 0 || len > RM_PRESSURE_WASM_MAX_BLOCK {
        return core::ptr::null_mut();
    }
    let words = len.div_ceil(8);
    let mut v: Vec<u64> = Vec::new();
    if v.try_reserve_exact(words).is_err() {
        return core::ptr::null_mut();
    }
    v.resize(words, 0);
    let mut block = v.into_boxed_slice();
    let ptr = block.as_mut_ptr().cast::<u8>();
    let Ok(mut list) = BLOCKS.lock() else {
        return core::ptr::null_mut();
    };
    list.push((ptr as usize, len, block));
    ptr
}

/// Takes a block back. `len` must be the length that was given to `rm_pressure_wasm_alloc`.
/// Returns 0, `RM_PRESSURE_WASM_ERR_BAD_POINTER` or `RM_PRESSURE_WASM_ERR_BAD_LENGTH`; a bad call
/// changes nothing.
#[unsafe(no_mangle)]
pub extern "C" fn rm_pressure_wasm_free(ptr: *mut u8, len: usize) -> i32 {
    let Ok(mut list) = BLOCKS.lock() else {
        return RM_PRESSURE_ERR_INTERNAL;
    };
    let Some(i) = list.iter().position(|b| b.0 == ptr as usize) else {
        return RM_PRESSURE_WASM_ERR_BAD_POINTER;
    };
    if list.get(i).map(|b| b.1) != Some(len) {
        return RM_PRESSURE_WASM_ERR_BAD_LENGTH;
    }
    list.swap_remove(i);
    RM_PRESSURE_WASM_OK
}

/// The number of live blocks (for tests of the caller).
#[unsafe(no_mangle)]
pub extern "C" fn rm_pressure_wasm_live_blocks() -> usize {
    BLOCKS.lock().map_or(0, |l| l.len())
}
