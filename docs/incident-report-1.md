# Incident Report 1: Pipeline failed after a wrong SQL password in Key Vault

**Date:** 25 Dec 2026
**Pipeline:** pl_incremental_load
**Impact:** No tables were loaded in that run. No data was lost; the watermarks did not move, so the next successful run picked up all pending rows.

## What happened
A new version of the Key Vault secret `sql-password` was created with a wrong value (simulating a bad password rotation). 

## How it was detected
- Azure Monitor alert email "Failed pipeline runs" arrived about 5 minutes after the run.
- ADF Monitor showed the failed activity and error.
- `etl.run_log` had **no row** for this run.

## Root cause
The SQL linked service reads the latest version of `sql-password`. The new version held a wrong password, so every SQL activity failed to log in.

## Fix
Created a new secret version with the correct password, then re-ran with Trigger now. Run succeeded.

## What I learned / prevention
- Logging gap: run_log covers only the Copy step, so failures before the ForEach (config lookup, connection) leave no row. Next step: add a pipeline-level failure path that logs these failures too.
- After rotating a secret, run Test connection on the linked service before the next scheduled run.
- Key Vault versions make rollback easy: a known-good version can be restored as a new version.
- Watermarks only move after a successful copy, so a failed run never skips data.
