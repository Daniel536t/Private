#[test_only]
module mmt_v3::security_test;

use mmt_v3::app;
use mmt_v3::security_gate;
use mmt_v3::vuln_report::{Self as reports, SecurityCenter};
use sui::test_scenario::{Self, Scenario};
use sui::tx_context;

#[test]
public fun init_security_center_and_record() {
    let admin = @0xA1;
    let reporter = @0xB2;
    let mut scenario = test_scenario::begin(admin);

    // Initialize SecurityCenter using AdminCap
    test_scenario::next_tx(&mut scenario, admin);
    let admin_cap = app::create_for_testing(test_scenario::ctx(&mut scenario));
    reports::init_security_center(&admin_cap, test_scenario::ctx(&mut scenario));

    // Record a simple vulnerability report
    test_scenario::next_tx(&mut scenario, reporter);
    let mut center = test_scenario::take_shared<SecurityCenter>(&mut scenario);
    security_gate::record_report(
        &mut center,
        @0x3,                 // package address (example)
        3,                    // severity (0-5; example)
        b"sha256:deadbeef",  // report hash
        b"https://example.com/reports/1", // URI to off-chain JSON
        test_scenario::ctx(&mut scenario),
    );

    // Verify report is stored
    assert!(reports::len(&center) == 1);

    // Return shared object; cleanup
    test_scenario::return_shared<SecurityCenter>(center);
    app::destroy_for_testing(admin_cap);
    test_scenario::end(scenario);
}
