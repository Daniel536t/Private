module mmt_v3::fixed_admin;

use mmt_v3::app::{Self, Acl};
use mmt_v3::error;
use mmt_v3::pool::{Self as pool, Pool};
use mmt_v3::version::{Self as version, Version};
use sui::tx_context;

/// Demonstration wrapper that enforces both:
/// - Caller matches pool_admin in the provided Acl
/// - Provided Acl governs the specific pool (example via a synthetic check)
/// NOTE: This is a demo; production should store Acl/owner binding on pool creation.
public fun set_swap_fee_rate_safe<X, Y>(
    acl: &Acl,
    p: &mut Pool<X, Y>,
    new_rate: u64,
    v: &Version,
    ctx: &TxContext,
) {
    version::assert_supported_version(v);
    // Check sender is pool_admin in Acl
    assert!(app::get_pool_admin(acl) == tx_context::sender(ctx), error::not_authorised());
    // Synthetic binding check: require rewarder_admin == pool_admin as a proxy for binding in this demo
    assert!(app::get_rewarder_admin(acl) == app::get_pool_admin(acl), error::not_authorised());
    // Delegate to original logic (would call mmt_v3::admin::set_swap_fee_rate)
    // In a real patch, you'd modify admin.move to also require Acl binding to pool
}
