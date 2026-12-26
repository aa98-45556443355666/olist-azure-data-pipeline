# Incident Report 2: Scheduled run failed because the serverless database was paused

**Date:** 26 Dec 2026
**Pipeline:** pl_incremental_load (trigger tr_daily_incremental, 06:30 IST)
**Impact:** No tables loaded in the 06:30 run. No data lost; watermarks did not move, so the next run picked up all pending rows.

## What happened
`lkp_config` failed with `SqlFailedToConnect`: "Server provided routing information, but timeout already expired."

## How it was detected
Failed run in ADF Monitor and the failure alert email.

## Root cause
Azure SQL Database (serverless, free offer) auto-pauses after a period of inactivity. The first connection starts the resume, which takes about a minute, so the connection timed out before the database was online.

## Fix
Set Retry = 3 and Retry interval = 60 sec on `lkp_config`. The first attempt wakes the database; a retry connects once it is online. Later activities run after `lkp_config`, so they need no retry.

## Trade-off
Auto-pause saves vCore seconds (cost and free-offer limit) but makes the first connection slow. Disabling auto-pause would remove the delay but use the free limit faster. Retries balance both.

## Verification
Waited for the database to pause, ran Trigger now: first attempt failed, retry succeeded, run Succeeded.
