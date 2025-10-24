#[test_only]
module mmt_v3::unauthorized_init_report;

use mmt_v3::pool;
use mmt_v3::tick_math;
use mmt_v3::version;
use mmt_v3::test_helper::{Self as th, USDC, create_pool_};
use mmt_v3::vuln_report as reports;
use mmt_v3::security_gate;
use mmt_v3::app;
use sui::clock;
use sui::sui::SUI;
use sui::test_scenario;

#[test]
public fun report_unauthorized_pool_initialization() {
    let deployer = @0xA1;
    let reporter = @0xB2;
    let mut scenario = test_scenario::begin(deployer);
    let ver = th::take_version(test_scenario::ctx(&mut scenario));

    // Create shared pool without initializing it
    create_pool_<SUI, USDC>(100, 0, false, &ver, &mut scenario);

    // Reporter initializes the pool (publicly allowed today)
    test_scenario::next_tx(&mut scenario, reporter);
    let mut p = th::take_pool<SUI, USDC>(&mut scenario);
    assert!(pool::sqrt_price(&p) == 0);
    let clk = clock::create_for_testing(test_scenario::ctx(&mut scenario));
    let init_price = tick_math::get_sqrt_price_at_tick(mmt_v3::i32::from(20));
    pool::initialize<SUI, USDC>(&mut p, init_price, &clk);
    assert!(pool::sqrt_price(&p) == init_price);

    // Owner initializes SecurityCenter and record this as a finding
    clock::destroy_for_testing(clk);
    th::return_pool<SUI, USDC>(p);

    test_scenario::next_tx(&mut scenario, deployer);
    let admin_cap = app::create_for_testing(test_scenario::ctx(&mut scenario));
    reports::init_security_center(&admin_cap, test_scenario::ctx(&mut scenario));
    app::destroy_for_testing(admin_cap);

    test_scenario::next_tx(&mut scenario, reporter);
    let mut center = test_scenario::take_shared<reports::SecurityCenter>(&mut scenario);
    security_gate::record_report(
        &mut center,
        @0x0,
        4,
        b"sha256:unauthorized-init",
        b"ipfs://report/pool-initialize-permissionless",
        test_scenario::ctx(&mut scenario),
    );
    assert!(reports::len(&center) >= 1);
    test_scenario::return_shared<reports::SecurityCenter>(center);

    version::destroy_version_for_testing(ver);
    test_scenario::end(scenario);
}
