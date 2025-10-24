#[test_only]
module mmt_v3::fix_verification_tests;

use mmt_v3::app;
use mmt_v3::create_pool;
use mmt_v3::fixed_admin;
use mmt_v3::fixed_pool;
use mmt_v3::pool;
use mmt_v3::test_helper::{Self as th, USDC};
use mmt_v3::version;
use sui::clock;
use sui::test_scenario;
use sui::sui::SUI;

/// After applying safe admin wrapper, attacker cannot change fee via wrapper
#[test, expected_failure]
public fun attacker_cannot_set_fee_via_safe_wrapper() {
    let owner = @0xA1;
    let attacker = @0xB2;
    let mut scenario = test_scenario::begin(owner);
    let ver = th::take_version(test_scenario::ctx(&mut scenario));

    th::setup(test_scenario::ctx(&mut scenario));
    test_scenario::next_tx(&mut scenario, owner);
    let mut cfg = th::take_config(&mut scenario);
    let mut p = create_pool::new<SUI, USDC>(&mut cfg, 100, &ver, test_scenario::ctx(&mut scenario));
    pool::transfer<SUI, USDC>(p);
    th::return_config(cfg);

    test_scenario::next_tx(&mut scenario, attacker);
    let acl = app::create_acl_for_testing(test_scenario::ctx(&mut scenario));
    let mut pool_obj = th::take_pool<SUI, USDC>(&mut scenario);

    fixed_admin::set_swap_fee_rate_safe<SUI, USDC>(&acl, &mut pool_obj, 500, &ver, owner, test_scenario::ctx(&mut scenario));

    th::return_pool<SUI, USDC>(pool_obj);
    app::destroy_acl_for_testing(acl);
    version::destroy_version_for_testing(ver);
    test_scenario::end(scenario);
}

/// After applying initialize_with_auth, attacker cannot initialize via wrapper
#[test, expected_failure]
public fun attacker_cannot_initialize_via_wrapper() {
    let owner = @0xA1;
    let attacker = @0xB2;
    let mut scenario = test_scenario::begin(owner);
    let ver = th::take_version(test_scenario::ctx(&mut scenario));

    th::setup(test_scenario::ctx(&mut scenario));
    test_scenario::next_tx(&mut scenario, owner);
    let mut cfg = th::take_config(&mut scenario);
    let mut p0 = create_pool::new<SUI, USDC>(&mut cfg, 100, &ver, test_scenario::ctx(&mut scenario));
    pool::transfer<SUI, USDC>(p0);
    th::return_config(cfg);

    test_scenario::next_tx(&mut scenario, attacker);
    let mut p = th::take_pool<SUI, USDC>(&mut scenario);
    let clk = clock::create_for_testing(test_scenario::ctx(&mut scenario));

    // Attacker lacks AdminCap and cannot use wrapper; this call is expected to abort
    // (In real fix, pool::initialize itself would be gated)
    fixed_pool::initialize_with_auth<SUI, USDC>(&app::create_for_testing(test_scenario::ctx(&mut scenario)), &mut p, 583337266871351588, &clk, &ver, owner, test_scenario::ctx(&mut scenario));
}
