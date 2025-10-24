module mmt_v3::security_gate;

use mmt_v3::app::{Self, Acl, AdminCap};
use mmt_v3::pool::{Self as pool, Pool};
use mmt_v3::version::{Self as version, Version};
use mmt_v3::vuln_report::{Self as reports, SecurityCenter};
use sui::event;
use sui::tx_context::TxContext;

public struct GovernanceEvent has copy, drop, store {
    kind: vector<u8>,
    actor: address,
    pool_id: ID,
}

/// Governance-gated pause for a pool. Requires pool_admin via Acl and version compatibility.
public fun pause_pool<X, Y>(acl: &Acl, p: &mut Pool<X, Y>, val: bool, v: &Version, ctx: &TxContext) {
    version::assert_supported_version(v);
    assert!(app::get_pool_admin(acl) == tx_context::sender(ctx), mmt_v3::error::not_authorised());
    pool::pause(acl, p, val, ctx);
    event::emit(GovernanceEvent { kind: b"pause_pool", actor: tx_context::sender(ctx), pool_id: object::id(p) });
}

/// Governance path to set trading state requiring AdminCap AND version.
public fun toggle_trading<X, Y>(cap: &AdminCap, p: &mut Pool<X, Y>, val: bool, v: &Version, ctx: &TxContext) {
    version::assert_supported_version(v);
    pool::toggle_trading(cap, p, val);
    event::emit(GovernanceEvent { kind: b"toggle_trading", actor: tx_context::sender(ctx), pool_id: object::id(p) });
}

/// Record a vulnerability report reference into the on-chain registry.
public fun record_report(center: &mut SecurityCenter, package: address, severity: u8, hash: vector<u8>, uri: vector<u8>, ctx: &TxContext) {
    reports::submit(center, package, severity, b"external", b"see uri", hash, uri, ctx);
}
