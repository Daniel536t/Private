module mmt_v3::vuln_report;

use sui::event;
use sui::table::{Self, Table};
use sui::tx_context::{Self as tx_context, TxContext};
use mmt_v3::app; // for AdminCap

public struct SecurityCenter has key, store {
    id: UID,
    next_report_id: u64,
    reports: Table<u64, Report>,
}

public struct Report has copy, drop, store {
    id: u64,
    reporter: address,
    package: address,
    severity: u8,
    category: vector<u8>,
    summary: vector<u8>,
    report_hash: vector<u8>,
    uri: vector<u8>,
    timestamp_ms: u64,
}

public struct ReportSubmitted has copy, drop, store {
    id: u64,
    package: address,
    severity: u8,
}

fun init_center(ctx: &mut TxContext) {
    let center = SecurityCenter {
        id: object::new(ctx),
        next_report_id: 0,
        reports: table::new<u64, Report>(ctx),
    };
    transfer::share_object(center);
}

/// Admin-gated initializer to create and share the on-chain SecurityCenter.
/// This is intended to be called once after publish by the holder of AdminCap.
public entry fun init_security_center(_: &app::AdminCap, ctx: &mut TxContext) { init_center(ctx) }

public fun submit(
    center: &mut SecurityCenter,
    package: address,
    severity: u8,
    category: vector<u8>,
    summary: vector<u8>,
    report_hash: vector<u8>,
    uri: vector<u8>,
    ctx: &TxContext,
) {
    let id = center.next_report_id;
    center.next_report_id = id + 1;

    let report = Report {
        id,
        reporter: tx_context::sender(ctx),
        package,
        severity,
        category,
        summary,
        report_hash,
        uri,
        timestamp_ms: tx_context::epoch_timestamp_ms(ctx),
    };
    table::add<u64, Report>(&mut center.reports, id, report);

    event::emit(ReportSubmitted { id, package, severity });
}

public fun len(center: &SecurityCenter): u64 {
    table::length<u64, Report>(&center.reports)
}

public fun get(center: &SecurityCenter, id: u64): &Report {
    table::borrow<u64, Report>(&center.reports, id)
}

// ===== Test helpers =====
#[test_only]
public fun init_for_test(ctx: &mut TxContext): SecurityCenter {
    SecurityCenter {
        id: object::new(ctx),
        next_report_id: 0,
        reports: table::new<u64, Report>(ctx),
    }
}

// Intentionally no destroy helper: tables cannot be trivially dropped in tests.
