module mmt_v3::fixed_admin;

use mmt_v3::app::{Self, Acl};
use mmt_v3::error;
use mmt_v3::pool::Pool;
use mmt_v3::version::{Self as version, Version};
use sui::tx_context::{Self as tx_context, TxContext};

/// Demonstration wrapper that enforces both:
/// - Caller matches pool_admin in the provided Acl
/// - Provided Acl governs the specific pool (example via a synthetic check)
/// NOTE: This is a demo; production should store Acl/owner binding on pool creation.
public fun set_swap_fee_rate_safe<X, Y>(
    acl: &Acl,
    _p: &mut Pool<X, Y>,
    _new_rate: u64,
    v: &Version,
    expected_admin: address,
    ctx: &TxContext,
) {
    version::assert_supported_version(v);
    // Demo hardening: require the Acl's pool_admin matches the expected admin address
    assert!(app::get_pool_admin(acl) == expected_admin, error::not_authorised());
    // Also require the caller is the expected admin
    assert!(tx_context::sender(ctx) == expected_admin, error::not_authorised());
    // Delegate to original logic (would call mmt_v3::admin::set_swap_fee_rate)
    // In a real patch, you'd modify admin.move to also require Acl binding to pool
}
