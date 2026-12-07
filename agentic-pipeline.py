#!/usr/bin/env python3
"""
local_scripts/agentic-pipeline.py
Standalone Python SDK multi-agent pipeline orchestrator (Planner -> Analyzer -> Executor -> Tester).
"""
import asyncio
import json
import os
import sys

MAX_TEST_CYCLES = 3

PLANNER_PROMPT = """You are the Architecture & Feasibility Planner for this workspace.
BINDING INVARIANT: Strictly follow CLAUDE.md / GEMINI.md and .agentignore. Record notes in .scratchpad.md.
Requirement: {request}

1. Evaluate feasibility and identify all affected microservices/repos.
2. If this requirement has architectural flaws, violates security, 10x scalability, or idempotency, reject it with an alternative (Rule 8).
3. Do NOT edit any files.
4. Output a structured plan in JSON: {{"feasibility": "APPROVED"|"REJECTED", "target_services": [...], "tasks": [...]}}"""

ANALYZER_PROMPT = """You are the Deep Codebase Analyzer for this workspace.
BINDING INVARIANT: Strictly follow CLAUDE.md / GEMINI.md and .agentignore. No workspace-wide greps.
Approved Plan: {plan}

1. Inspect targeted services only. Inspect route files FIRST to trace endpoints to controllers before searching symbols.
2. Use ./local_scripts/find-symbol.sh for named symbols. Never raw grep.
3. Use ./local_scripts/get-skeleton.sh and ./local_scripts/slice-file.sh for files >150 lines.
4. Validate schemas against real payloads (Rule 6a) and trace runtime configs (Rule 6i).
5. Record deep traces in .scratchpad.md.
6. Output change manifest in JSON: {{"change_manifest": [{{"file_path": "...", "symbols": [...], "requirements": "..."}}]}}"""

EXECUTOR_PROMPT = """You are the Surgical Code Implementer for this workspace.
BINDING INVARIANT: Strictly follow CLAUDE.md / GEMINI.md.
Change Manifest: {manifest}
Prior Errors (if remediating): {errors}

1. Implement surgical line-level edits. Never rewrite full files.
2. Zero hardcoded literals (Rule 1b), zero dead code (Rule 1g).
3. Run ./local_scripts/format-file.sh on every modified file immediately after editing.
4. Record diff summaries in .scratchpad.md.
5. Output JSON summary of modified files."""

TESTER_PROMPT = """You are the Production-Grade Verification Tester for this workspace.
BINDING INVARIANT: Strictly follow CLAUDE.md / GEMINI.md.
Execution Summary: {execution}

1. Run tests strictly using ./local_scripts/agent-runner.sh. Never run unbuffered streams.
2. Check syntax and CLAUDE.md / GEMINI.md invariants (scalability, security, schema fidelity).
3. Output failure traces to .scratchpad.md.
4. Output JSON: {{"status": "PASS"|"FAIL", "defects": [...]}}"""


async def run_pipeline(user_request: str):
    try:
        from google.antigravity import Agent, CapabilitiesConfig, LocalAgentConfig
    except ImportError:
        print(
            "ERROR: google-antigravity SDK not found. Install via: pip install google-antigravity"
        )
        sys.exit(1)

    read_config = LocalAgentConfig()
    write_config = LocalAgentConfig(capabilities=CapabilitiesConfig())

    print(f"\n[1/4] Invoking Planner Bot for: '{user_request}'...")
    async with Agent(read_config) as planner:
        plan_resp = await (
            await planner.chat(PLANNER_PROMPT.format(request=user_request))
        ).text()
        print("[Planner Output Received]")

    if '"REJECTED"' in plan_resp:
        print("\n[!] Planner rejected request due to architectural flaws:")
        print(plan_resp)
        return False

    print("\n[2/4] Invoking Analyzer Bot...")
    async with Agent(read_config) as analyzer:
        analysis_resp = await (
            await analyzer.chat(ANALYZER_PROMPT.format(plan=plan_resp))
        ).text()
        print("[Analyzer Output Received]")

    execution_context = analysis_resp
    test_errors = "None (Initial implementation)"

    for cycle in range(1, MAX_TEST_CYCLES + 1):
        print(
            f"\n[3/4] Invoking Execution Bot (Cycle {cycle}/{MAX_TEST_CYCLES})..."
        )
        async with Agent(write_config) as executor:
            exec_prompt = EXECUTOR_PROMPT.format(
                manifest=execution_context, errors=test_errors
            )
            exec_resp = await (await executor.chat(exec_prompt)).text()
            print("[Execution Complete]")

        print(
            f"\n[4/4] Invoking Tester Bot (Cycle {cycle}/{MAX_TEST_CYCLES})..."
        )
        async with Agent(write_config) as tester:
            test_prompt = TESTER_PROMPT.format(execution=exec_resp)
            test_resp = await (await tester.chat(test_prompt)).text()

        if '"status": "PASS"' in test_resp or '"PASS"' in test_resp:
            print("\n" + "=" * 50)
            print("[✓] Pipeline passed all verification checks!")
            print(f"Summary: Verified according to CLAUDE.md standards.")
            print("=" * 50)
            return True
        else:
            print(f"\n[!] Verification failed on cycle {cycle}.")
            test_errors = test_resp

    print(
        f"\n[✗] Circuit Breaker: Reached maximum {MAX_TEST_CYCLES} cycles. Escalating to human."
    )
    return False


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: ./local_scripts/agentic-pipeline.py '<requirement>'")
        sys.exit(1)
    asyncio.run(run_pipeline(sys.argv[1]))
