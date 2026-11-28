---
name: workiq-vscode-setup
description: Set up or troubleshoot the local Microsoft WorkIQ MCP server in VS Code Copilot Chat, including global configuration, Microsoft 365 sign-in and tenant consent, Windows PATH issues, and Scoop Node.js shims. Use when WorkIQ tools are missing, the server cannot start, or the user requests WorkIQ installation.
---

# WorkIQ Setup in VS Code

## Scope

Configure and verify the local, CLI-backed Microsoft WorkIQ MCP integration for
VS Code Copilot Chat. WorkIQ provides access to Microsoft 365 data subject to
the user's licensing, authentication, tenant consent, and organizational policy.

Distinguish two integrations:

- **Local CLI-backed MCP server:** starts with
  `npx -y @microsoft/workiq@latest mcp`; requires a supported Node.js runtime.
  This is the integration covered by the original setup guide.
- **Hosted WorkIQ plugin:** connects to a hosted endpoint and does not require
  local Node.js for the connection. Installing a local MCP server does not
  install the plugin's skills or grant hosted retrieval capabilities.

Check for an existing working integration before adding another server. Do not
replace a working hosted connection with the local server merely because Node.js
is available. If the user requests hosted/plugin setup, follow the current
official plugin guidance instead.

## Safety and success criteria

- Review the publisher, launch command, configuration scope, and requested access
  before installing or starting an MCP server.
- Preserve unrelated MCP servers, inputs, credentials, and settings.
- Never place passwords, tokens, or other secrets in chat or configuration.
- Let the user complete interactive Microsoft sign-in and consent. Do not accept
  legal agreements or organization-wide permissions on the user's behalf
  without explicit authorization.
- Do not bypass tenant restrictions, trust prompts, or authorization failures.
- Use a low-impact, read-only verification task; do not send messages or change
  Microsoft 365 entities to test setup.
- Success requires a real WorkIQ tool call and a relevant result, not merely
  valid JSON, a running process, or a plausible answer.
- Setup does not grant access to data or tools unavailable in the tenant.

## 1. Inspect the existing environment

Confirm VS Code has Copilot access and the intended session target supports MCP.
Inspect its MCP server list and look for an existing WorkIQ connection.

For the local integration, check the launch tools in the environment where
the MCP server will actually run:

```powershell
Get-Command node, npm, npx -ErrorAction Stop |
    Select-Object Name, Source
node --version
if ($LASTEXITCODE -ne 0) { throw 'Node.js failed to start.' }
npm --version
if ($LASTEXITCODE -ne 0) { throw 'npm failed to start.' }
npx --version
if ($LASTEXITCODE -ne 0) { throw 'npx failed to start.' }
```

The official standalone CLI guidance lists Node.js 18 or newer. Prefer a
currently supported LTS release compatible with the current package, and consult
its requirements if installation reports an engine mismatch.

Install or repair a runtime only if needed; do not upgrade a working environment
as a troubleshooting shortcut. After changing Node.js or PATH, restart VS Code
so its server process inherits the updated environment.

For remote workspaces or containers, diagnose the runtime on the actual server
host rather than assuming the local Windows PATH applies.

## 2. Register WorkIQ in the appropriate scope

Prefer the current VS Code guided flow:

1. Select **Copilot** as the session target.
2. Open **Chat: Open Customizations** > **MCP Servers** > **Add Server**, or run
   **MCP: Add Server** from the Command Palette.
3. Choose **Command (stdio)** and enter:

   ```text
   npx -y @microsoft/workiq@latest mcp
   ```

4. Use a distinct server ID, normally `workiq`.
5. For personal use across workspaces, select **Global** > **Copilot Global**
   when available. Respect a request for workspace-only configuration instead.
6. Review and handle the server trust request.

UI labels and supported destinations vary by VS Code version and harness.
Use the configuration editor and reference for the user's actual environment.
Copilot Global does not synchronize configuration or authentication across
different machines.

### Existing editor-managed Local harness configurations

The original guide used VS Code's user-level `mcp.json` schema. For an existing
configuration that uses a top-level `servers` object, merge this entry into that
object; do not overwrite the entire file:

```json
{
  "servers": {
    "workiq": {
      "type": "stdio",
      "command": "npx",
      "args": ["-y", "@microsoft/workiq@latest", "mcp"]
    }
  },
  "inputs": []
}
```

Keep any existing `inputs`. Do not copy this schema into a Copilot Global
configuration that uses a different schema. Prefer the guided flow when the
destination or schema is uncertain.

## 3. Start, authenticate, and verify

1. Start the configured server through VS Code.
2. Inspect its output and confirm MCP initialization and tool discovery succeed.
   Tool names and counts can change; do not require a fixed count such as ten.
3. Enable the WorkIQ tools for the session if they are disabled.
4. Ask a narrowly scoped, read-only question, for example:
   "Use WorkIQ to find my upcoming meetings today. Do not make changes."
5. Let the user complete sign-in with the intended organizational account.
6. Inspect the actual tool call and result to confirm WorkIQ was used.
   A legitimate empty result can still validate the connection; do not invent
   meetings or data to make the test appear successful.

If consent requires administrator approval, stop at that boundary and provide
the official Tenant Administrator Enablement Guide. Ordinary users may not be
allowed to grant the required permissions.

For optional CLI diagnostics, use:

```powershell
npx -y @microsoft/workiq@latest version
if ($LASTEXITCODE -ne 0) { throw 'WorkIQ version check failed.' }
```

This command can download the package; use it only as an authorized installation
or missing-package diagnostic, not as a read-only prerequisite check.

A manually launched `workiq mcp` process is a stdio server, not an HTTP endpoint.
No output while waiting for protocol input is not sufficient evidence of failure
or success. Prefer host-managed initialization and a real tool call. Stop any
temporary diagnostic process by its exact process ID after the check; do not
kill other WorkIQ or Node.js processes.

## 4. Windows and Scoop troubleshooting

### Broken Scoop Node.js shims

If Node.js is already installed through Scoop and diagnostics establish that
its shims are broken, repair the installed package. The original verified setup
used `nodejs-lts`:

```powershell
scoop reset nodejs-lts
if ($LASTEXITCODE -ne 0) { throw 'Scoop Node.js shim repair failed.' }
node --version
if ($LASTEXITCODE -ne 0) { throw 'Node.js still fails after shim repair.' }
npm --version
if ($LASTEXITCODE -ne 0) { throw 'npm still fails after shim repair.' }
npx --version
if ($LASTEXITCODE -ne 0) { throw 'npx still fails after shim repair.' }
```

Use the actual installed Scoop package name if it differs. Restart VS Code after
repairing the shims; a running editor may retain the old PATH.

### PATH-independent launch

If VS Code still cannot locate `npx`, diagnose its inherited environment first.
As an authorized alternative, a global installation of `@microsoft/workiq` can
be launched directly with an absolute Node.js executable and CLI entry point.

Resolve the real executable and package paths rather than hardcoding a username:

- Locate the actual Node.js executable, not a broken shim.
- Locate the installed global npm package using `npm root --global`.
- Inspect the package's `package.json` `bin` mapping to find the current WorkIQ
  entry point; do not assume its internal layout remains unchanged.
- Verify both files exist before updating the MCP configuration.

For the legacy editor-managed schema, the resulting entry has this shape:

```json
{
  "servers": {
    "workiq": {
      "type": "stdio",
      "command": "C:\\REPLACE_WITH_ACTUAL_NODE_DIRECTORY\\node.exe",
      "args": [
        "C:\\REPLACE_WITH_ACTUAL_WORKIQ_PACKAGE\\bin\\workiq.js",
        "mcp"
      ]
    }
  }
}
```

Replace both example paths with verified paths, including the actual `bin`
entry point. Use the equivalent fields in the destination's real schema.
Do not deploy placeholder paths or add a second server for the same connection.

## 5. Diagnose the specific failure

| Symptom | Next check |
|---|---|
| `node`, `npm`, or `npx` is not found | Runtime installation, shims, actual server host, and VS Code's inherited PATH. |
| WorkIQ is absent from the server/tool list | Configuration scope, selected harness, server enablement, trust, and organization policy. |
| The server cannot initialize | Inspect server output, launch command, package/runtime compatibility, and network access. |
| Sign-in or consent fails | Intended organizational account, tenant permissions, licensing, and administrator enablement. |
| The server runs but no WorkIQ tool is called | Tool enablement and an explicit low-impact WorkIQ verification request. |
| Results appear missing | Account/tenant, time range, requested data scope, and the real tool result; absence is not automatically a connection failure. |
| Standalone `workiq ask` reports a JSON error | Diagnose that CLI failure separately; validate MCP through the configured host before assuming both integrations are broken. |

After a repair, repeat the same low-impact request and inspect the actual tool
result. Report unresolved errors explicitly. Do not silently switch accounts,
replace configurations, or claim an unrelated fallback proves WorkIQ works.

## Completion report

State:

- Which integration and configuration scope were used.
- What settings or runtime repairs changed.
- Whether MCP initialization, tool invocation, and authentication were verified.
- Any blocked consent, policy, or data-access requirement.

Distinguish **configured**, **server initialized**, and **tool call verified**.
Claim only the states supported by observed evidence.

## References

- [Microsoft WorkIQ repository and standalone CLI guidance](https://github.com/microsoft/work-iq)
- [Stable hosted WorkIQ plugin guide](https://github.com/microsoft/work-iq/blob/main/plugins/workiq/README.md)
- [VS Code MCP setup](https://code.visualstudio.com/docs/agent-customization/mcp-servers)
- [VS Code MCP configuration reference](https://code.visualstudio.com/docs/agents/reference/mcp-configuration)
- [Tenant Administrator Enablement Guide](https://github.com/microsoft/work-iq/blob/main/ADMIN-INSTRUCTIONS.md)
