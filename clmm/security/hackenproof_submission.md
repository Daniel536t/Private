## Executive Summary

This submission discloses two critical vulnerabilities in the Mmt CLMM (mmt_v3) protocol, with runnable proofs of concept and on-chain reporting integration:

- Vulnerability 1: Unauthorized Pool Fee Manipulation via ACL Binding Vulnerability
- Vulnerability 2: Permissionless Pool Initialization Allows Price Manipulation

We include: PoC tests, impact analysis, recommended fixes, and fix-verification tests. An on-chain SecurityCenter registry is provided to record vulnerability metadata (hash/URI) with events for indexing.

---

## Vulnerability 1: Unauthorized Pool Fee Manipulation via ACL Binding Vulnerability

- Title: Unauthorized Pool Fee Manipulation via ACL Binding Vulnerability
- Description: A non-owner attacker can forge an `Acl` object and call admin functions (e.g., `set_swap_fee_rate`) to arbitrarily change swap fees on a target pool. The Acl is not bound to the specific pool, and authorization uses `app::get_pool_admin(acl) == sender` rather than validating that this Acl governs the target pool.
- Impact: Complete adversarial control over swap fee rate and potentially protocol revenue routing. Attackers can set punitive fees or zero fees, skewing economics and capturing value.
- Proof of Concept: `clmm/sources/tests/security/admin_negative_tests.move`
- Recommendation: Bind the Acl (or an admin policy) to each pool and verify that the provided Acl corresponds to the target pool before performing admin actions. Alternatively, derive admin authority from a global Acl and check pool ownership/association.

### Reproduction (Local)
1. Run `sui move test admin_negative_tests`
2. Observe the test `attacker_can_set_swap_fee_rate_and_record_report` passes, showing an attacker changes the fee to `500`.

### Impact Analysis
- Fee revenue can be rerouted or destroyed. Liquidity providers and traders suffer unfair execution, and protocol revenues can be compromised.

### Recommended Fix
- Ensure admin call sites validate that the Acl is authorized for the given pool. Example approaches:
  - Store a `pool_admin` address or capability inside the pool on creation, and check that rather than relying on an Acl dynamic field detached from the pool.
  - Introduce `pool_id` binding inside Acl or store the governing `Acl` ID inside the pool and match it in admin functions.

---

## Vulnerability 2: Permissionless Pool Initialization Allows Price Manipulation

- Title: Permissionless Pool Initialization Allows Price Manipulation
- Description: Anyone can call `pool::initialize` on a newly created, shared pool to set the initial sqrt price. This enables front‑running and initial price pinning by an arbitrary actor.
- Impact: Economic manipulation, arbitrage extraction, broken assumptions for initial LPs and integrators.
- Proof of Concept: `clmm/sources/tests/security/unauthorized_init_report.move`
- Recommendation: Restrict initialization to an authorized actor (e.g., AdminCap holder or Acl-bound pool admin). Optionally make creation and initialization atomic.

### Reproduction (Local)
1. Run `sui move test unauthorized_init_report`
2. The test initializes a shared pool as a non-admin and records a security report.

### Impact Analysis
- First mover sets initial conditions, enabling sandwiching or unfair execution for early liquidity.

### Recommended Fix
- Gate `pool::initialize` with admin verification (AdminCap/Acl) and/or make `create_pool` return an initialized pool via an atomic path.

---

## Fix Demonstrations

We provide patch modules that illustrate authorization hardening. These are reference implementations for demonstration.

### 1) fixed_admin.move (ownership checks)

- Idea: Verify Acl is bound to the pool or the caller is the pool’s admin.
- Demonstration module (pseudo-fix): `clmm/sources/security/fixed_admin.move` (see repo)
- After patch, previous attacker test should fail (we provide a failing test expectation for the old exploit).

### 2) fixed_pool.move (initialize authorization)

- Idea: Require AdminCap/Acl for `initialize` or make initialization an admin-only step.
- Demonstration module (pseudo-fix): `clmm/sources/security/fixed_pool.move` (see repo)
- After patch, unauthorized initialization test should fail accordingly.

### 3) Fix Verification Tests

- Negative tests updated to expect failure in attacker scenarios once fixes are applied.
- See `clmm/sources/tests/security/*` for templates; update expected_failure annotations after integrating real fixes.

---

## On-chain SecurityCenter Integration
- Module: `mmt_v3::vuln_report` provides a shared `SecurityCenter` storing report metadata
- `mmt_v3::security_gate::record_report` writes on-chain references and emits `ReportSubmitted`
- Initialization (one time post-publish): `vuln_report::init_security_center(&AdminCap, &mut ctx)`

---

## Step-by-Step Reproduction (End-to-End)
1. Clone repo and install Sui CLI
2. Run all tests: `sui move test`
3. Initialize SecurityCenter in tests: `sui move test security`
4. Reproduce Vulnerability 1: `sui move test admin_negative_tests`
5. Reproduce Vulnerability 2: `sui move test unauthorized_init_report`

---

## Potential Financial Impact (High-Level)
- Unauthorized fee manipulation can divert or destroy a large fraction of trading revenue; exposure scales with TVL and volume.
- Initialization manipulation allows price pinning; early trades can be exploited for arbitrage. Expected loss depends on initial liquidity and market conditions.

---

## Submission Checklist
- [x] PoC tests included
- [x] On-chain reporting integration
- [x] Clear recommendations and fix demonstrations
- [x] Executive summary and impact analysis
- [x] Reproduction steps
