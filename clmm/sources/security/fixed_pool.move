module mmt_v3::fixed_pool;

use mmt_v3::app::{Self, AdminCap};
use mmt_v3::pool::{Self as pool, Pool};
use mmt_v3::version::{Self as version, Version};
use sui::clock::Clock;

/// Demonstration wrapper that requires AdminCap + version to initialize a pool.
/// In production, integrate this guard into pool::initialize or create an admin-only initializer.
public fun initialize_with_auth<X, Y>(_: &AdminCap, p: &mut Pool<X, Y>, sqrt_price: u128, clock: &Clock, v: &Version) {
    version::assert_supported_version(v);
    pool::initialize<X, Y>(p, sqrt_price, clock);
}
